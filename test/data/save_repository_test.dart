import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/data/datasources/save_file_ds.dart';
import 'package:idle_office_tycoon/data/repositories/save_repository.dart';

void main() {
  late Directory tempDir;
  late SaveFileDataSource dataSource;
  late SaveRepository repository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('save_test_');
    dataSource = SaveFileDataSource(baseDirectory: tempDir);
    repository = SaveRepository(
      dataSource: dataSource,
      currentSchemaVersion: 2,
    );
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('SaveFileDataSource - Atomic Dual-Slot Rotation', () {
    test('writes active save and computes valid SHA-256 checksum', () async {
      final sampleData = {'cash': '1.0e3', 'level': 5};
      final envelope = SaveFileEnvelope.create(
        schemaVersion: 1,
        sequenceNumber: 1,
        data: sampleData,
      );

      await dataSource.writeSaveEnvelope(envelope);

      final activeFile = File('${tempDir.path}/save_active.dat');
      expect(await activeFile.exists(), isTrue);

      final loaded = await dataSource.readSaveEnvelope();
      expect(loaded, isNotNull);
      expect(loaded!.sequenceNumber, equals(1));
      expect(loaded.data['cash'], equals('1.0e3'));
    });

    test('creates backup on second save rotation', () async {
      // First save
      await dataSource.writeSaveEnvelope(SaveFileEnvelope.create(
        schemaVersion: 1,
        sequenceNumber: 1,
        data: {'save': 'first'},
      ));

      // Second save
      await dataSource.writeSaveEnvelope(SaveFileEnvelope.create(
        schemaVersion: 1,
        sequenceNumber: 2,
        data: {'save': 'second'},
      ));

      final activeFile = File('${tempDir.path}/save_active.dat');
      final backupFile = File('${tempDir.path}/save_backup.dat');

      expect(await activeFile.exists(), isTrue);
      expect(await backupFile.exists(), isTrue);

      final active = await dataSource.readSaveEnvelope();
      expect(active!.sequenceNumber, equals(2));
      expect(active.data['save'], equals('second'));
    });

    test('recovers from backup slot when active save is corrupted', () async {
      // Save 1 (will become backup)
      await dataSource.writeSaveEnvelope(SaveFileEnvelope.create(
        schemaVersion: 1,
        sequenceNumber: 1,
        data: {'state': 'healthy_backup'},
      ));

      // Save 2 (becomes active)
      await dataSource.writeSaveEnvelope(SaveFileEnvelope.create(
        schemaVersion: 1,
        sequenceNumber: 2,
        data: {'state': 'active'},
      ));

      // Deliberately corrupt active file with invalid content / bad checksum
      final activeFile = File('${tempDir.path}/save_active.dat');
      await activeFile.writeAsString('CORRUPTED_GARBAGE_DATA_123');

      // Attempt read - must transparently fall back to healthy backup
      final recovered = await dataSource.readSaveEnvelope();
      expect(recovered, isNotNull);
      expect(recovered!.sequenceNumber, equals(1));
      expect(recovered.data['state'], equals('healthy_backup'));
    });
  });

  group('SaveRepository - Schema Migrations', () {
    test('migrates schema version 1 to version 2 automatically', () async {
      // Register V1 -> V2 migration: adds 'gems' field if missing
      repository.registerMigration(1, (data) {
        data['gems'] = 50; // Starter gift in V2
        return data;
      });

      // Write V1 save
      await dataSource.writeSaveEnvelope(SaveFileEnvelope.create(
        schemaVersion: 1,
        sequenceNumber: 1,
        data: {'cash': '5.0e2'},
      ));

      // Load via repository
      final result = await repository.loadSave();
      expect(result.status, equals(SaveLoadStatus.success));
      expect(result.data['cash'], equals('5.0e2'));
      expect(result.data['gems'], equals(50));
      expect(result.schemaVersion, equals(2));
    });
  });
}
