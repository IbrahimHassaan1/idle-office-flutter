import 'package:idle_office_tycoon/data/datasources/save_file_ds.dart';

enum SaveLoadStatus {
  success,
  freshNewGame,
  corruptedAllSlots,
}

class SaveLoadResult {
  final SaveLoadStatus status;
  final Map<String, dynamic> data;
  final int schemaVersion;
  final int sequenceNumber;
  final String? errorMessage;

  const SaveLoadResult({
    required this.status,
    required this.data,
    required this.schemaVersion,
    required this.sequenceNumber,
    this.errorMessage,
  });
}

class SaveWriteResult {
  final bool isSuccess;
  final int sequenceNumber;
  final String? errorMessage;

  const SaveWriteResult({
    required this.isSuccess,
    required this.sequenceNumber,
    this.errorMessage,
  });
}

typedef MigrationHandler = Map<String, dynamic> Function(Map<String, dynamic> data);

class SaveRepository {
  final SaveFileDataSource _dataSource;
  final int currentSchemaVersion;
  final Map<int, MigrationHandler> _migrations = {};
  int _lastSequenceNumber = 0;

  SaveRepository({
    required SaveFileDataSource dataSource,
    this.currentSchemaVersion = 1,
  }) : _dataSource = dataSource;

  void registerMigration(int fromVersion, MigrationHandler handler) {
    _migrations[fromVersion] = handler;
  }

  Future<SaveLoadResult> loadSave() async {
    try {
      final envelope = await _dataSource.readSaveEnvelope();

      if (envelope == null) {
        return const SaveLoadResult(
          status: SaveLoadStatus.freshNewGame,
          data: {},
          schemaVersion: 1,
          sequenceNumber: 0,
        );
      }

      _lastSequenceNumber = envelope.sequenceNumber;

      // Check for migrations
      Map<String, dynamic> stateData = Map<String, dynamic>.from(envelope.data);
      int ver = envelope.schemaVersion;

      while (ver < currentSchemaVersion) {
        final handler = _migrations[ver];
        if (handler != null) {
          stateData = handler(stateData);
        }
        ver++;
      }

      return SaveLoadResult(
        status: SaveLoadStatus.success,
        data: stateData,
        schemaVersion: currentSchemaVersion,
        sequenceNumber: envelope.sequenceNumber,
      );
    } catch (e) {
      return SaveLoadResult(
        status: SaveLoadStatus.corruptedAllSlots,
        data: {},
        schemaVersion: currentSchemaVersion,
        sequenceNumber: 0,
        errorMessage: e.toString(),
      );
    }
  }

  Future<SaveWriteResult> saveState(Map<String, dynamic> data) async {
    try {
      _lastSequenceNumber++;
      final envelope = SaveFileEnvelope.create(
        schemaVersion: currentSchemaVersion,
        sequenceNumber: _lastSequenceNumber,
        data: data,
      );

      await _dataSource.writeSaveEnvelope(envelope);

      return SaveWriteResult(
        isSuccess: true,
        sequenceNumber: _lastSequenceNumber,
      );
    } catch (e) {
      return SaveWriteResult(
        isSuccess: false,
        sequenceNumber: _lastSequenceNumber,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> clearAllSaves() async {
    _lastSequenceNumber = 0;
    await _dataSource.wipeAll();
  }
}
