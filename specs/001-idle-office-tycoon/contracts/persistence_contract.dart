// Pure Domain Interface: Game Persistence & Save Integrity

abstract class IPersistenceRepository {
  /// Loads the primary save state; automatically verifies SHA-256 checksum
  /// and falls back to backup slot if corrupted.
  Future<SaveLoadResult> loadGame();

  /// Atomically commits game state to disk using dual-slot rotation.
  Future<SaveWriteResult> saveGame(GameState state);

  /// Performs schema migrations on raw save map if schemaVersion < currentVersion.
  Map<String, dynamic> migrateSaveData(Map<String, dynamic> rawData, int fromVersion, int toVersion);

  /// Clears local active and backup saves (e.g. for hard testing reset).
  Future<void> wipeAllSaves();
}

enum SaveLoadStatus {
  loadedPrimary,
  recoveredFromBackup,
  freshNewGame,
  unrecoverableError,
}

class SaveLoadResult {
  final SaveLoadStatus status;
  final GameState gameState;
  final String? errorMessage;

  const SaveLoadResult({
    required this.status,
    required this.gameState,
    this.errorMessage,
  });
}

class SaveWriteResult {
  final bool isSuccess;
  final int sequenceNumber;
  final int timestampUtcMs;
  final String? errorMessage;

  const SaveWriteResult({
    required this.isSuccess,
    required this.sequenceNumber,
    required this.timestampUtcMs,
    this.errorMessage,
  });
}
