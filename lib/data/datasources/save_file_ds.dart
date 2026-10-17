import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

class SaveFileEnvelope {
  final int schemaVersion;
  final int sequenceNumber;
  final int savedAtUtcMs;
  final int deviceUptimeMs;
  final String checksumSha256;
  final Map<String, dynamic> data;

  const SaveFileEnvelope({
    required this.schemaVersion,
    required this.sequenceNumber,
    required this.savedAtUtcMs,
    required this.deviceUptimeMs,
    required this.checksumSha256,
    required this.data,
  });

  factory SaveFileEnvelope.create({
    required int schemaVersion,
    required int sequenceNumber,
    required Map<String, dynamic> data,
    int? deviceUptimeMs,
  }) {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final canonicalJson = jsonEncode(data);
    final hash = sha256.convert(utf8.encode(canonicalJson)).toString();

    return SaveFileEnvelope(
      schemaVersion: schemaVersion,
      sequenceNumber: sequenceNumber,
      savedAtUtcMs: now,
      deviceUptimeMs: deviceUptimeMs ?? 0,
      checksumSha256: hash,
      data: data,
    );
  }

  bool verifyChecksum() {
    try {
      final canonicalJson = jsonEncode(data);
      final computedHash = sha256.convert(utf8.encode(canonicalJson)).toString();
      return computedHash == checksumSha256;
    } catch (_) {
      return false;
    }
  }

  factory SaveFileEnvelope.fromJson(Map<String, dynamic> json) {
    return SaveFileEnvelope(
      schemaVersion: json['schemaVersion'] as int,
      sequenceNumber: json['sequenceNumber'] as int,
      savedAtUtcMs: json['savedAtUtcMs'] as int,
      deviceUptimeMs: (json['deviceUptimeMs'] as int?) ?? 0,
      checksumSha256: json['checksumSha256'] as String,
      data: Map<String, dynamic>.from(json['data'] as Map),
    );
  }

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'sequenceNumber': sequenceNumber,
    'savedAtUtcMs': savedAtUtcMs,
    'deviceUptimeMs': deviceUptimeMs,
    'checksumSha256': checksumSha256,
    'data': data,
  };
}

class SaveFileDataSource {
  final Directory? _baseDirectory;

  SaveFileDataSource({Directory? baseDirectory}) : _baseDirectory = baseDirectory;

  Future<Directory> _getDirectory() async {
    if (_baseDirectory != null) return _baseDirectory;
    return await getApplicationDocumentsDirectory();
  }

  File _fileFor(Directory dir, String filename) => File('${dir.path}/$filename');

  /// Atomically writes a new save envelope using dual-slot rotation:
  /// 1. Write to temp file: `save_temp.dat`
  /// 2. If `save_active.dat` exists, copy it to `save_backup.dat`
  /// 3. Rename `save_temp.dat` to `save_active.dat`
  Future<void> writeSaveEnvelope(SaveFileEnvelope envelope) async {
    final dir = await _getDirectory();
    final tempFile = _fileFor(dir, 'save_temp.dat');
    final activeFile = _fileFor(dir, 'save_active.dat');
    final backupFile = _fileFor(dir, 'save_backup.dat');

    final jsonContent = jsonEncode(envelope.toJson());

    // 1. Write to temporary slot
    await tempFile.writeAsString(jsonContent, flush: true);

    // 2. Rotate current active into backup slot
    if (await activeFile.exists()) {
      await activeFile.copy(backupFile.path);
    }

    // 3. Atomically promote temp to active
    await tempFile.rename(activeFile.path);
  }

  /// Reads save state: first checks `save_active.dat`. If missing or checksum
  /// fails, transparently recovers from `save_backup.dat`.
  Future<SaveFileEnvelope?> readSaveEnvelope() async {
    final dir = await _getDirectory();
    final activeFile = _fileFor(dir, 'save_active.dat');
    final backupFile = _fileFor(dir, 'save_backup.dat');

    // 1. Try reading active file
    if (await activeFile.exists()) {
      final envelope = await _tryParseAndVerify(activeFile);
      if (envelope != null) {
        return envelope;
      }
    }

    // 2. Fall back to backup file
    if (await backupFile.exists()) {
      final envelope = await _tryParseAndVerify(backupFile);
      if (envelope != null) {
        return envelope;
      }
    }

    return null;
  }

  Future<SaveFileEnvelope?> _tryParseAndVerify(File file) async {
    try {
      final content = await file.readAsString();
      final Map<String, dynamic> json = jsonDecode(content) as Map<String, dynamic>;
      final envelope = SaveFileEnvelope.fromJson(json);

      if (envelope.verifyChecksum()) {
        return envelope;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> wipeAll() async {
    final dir = await _getDirectory();
    for (final name in ['save_active.dat', 'save_backup.dat', 'save_temp.dat']) {
      final f = _fileFor(dir, name);
      if (await f.exists()) {
        await f.delete();
      }
    }
  }
}
