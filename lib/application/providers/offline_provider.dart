import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:idle_office_tycoon/application/providers/boost_provider.dart';
import 'package:idle_office_tycoon/application/providers/game_state_provider.dart';
import 'package:idle_office_tycoon/application/services/ad_service.dart';
import 'package:idle_office_tycoon/data/datasources/save_file_ds.dart';
import 'package:idle_office_tycoon/data/repositories/save_repository.dart';
import 'package:idle_office_tycoon/domain/models/offline_summary.dart';
import 'package:idle_office_tycoon/domain/services/offline_simulator.dart';

/// Low-level dual-slot atomic file writer (real device documents directory).
final saveFileDataSourceProvider =
    Provider<SaveFileDataSource>((_) => SaveFileDataSource());

/// Persistence façade carrying schema migrations + SHA-256 integrity.
final saveRepositoryProvider = Provider<SaveRepository>((ref) {
  return SaveRepository(dataSource: ref.watch(saveFileDataSourceProvider));
});

/// Application-service controller wiring the OS lifecycle to the offline
/// progression engine (User Story 3).
///
/// Exposes the most recent [OfflineEarningsSummary] so the presentation layer
/// can surface the "Welcome Back" modal. A `null` state means there is nothing
/// to display.
class OfflineController extends StateNotifier<OfflineEarningsSummary?> {
  OfflineController(this._ref) : super(null) {
    _listener = AppLifecycleListener(
      onInactive: handlePause,
      onPause: handlePause,
      onResume: handleResume,
    );
  }

  final Ref _ref;
  late final AppLifecycleListener _listener;

  /// Monotonic elapsed-time proxy valid within a single app session. A process
  /// restart resets it, in which case the simulator falls back to wall clock.
  final Stopwatch _monotonic = Stopwatch()..start();

  DateTime? _pausedWallUtc;
  int? _pausedUptimeMs;

  /// Triggered when the app is backgrounded: capture time anchors and perform
  /// an atomic dual-slot save so no progress is lost on a sudden kill.
  void handlePause() {
    _pausedWallUtc = DateTime.now().toUtc();
    _pausedUptimeMs = _monotonic.elapsedMilliseconds;
    _persistCurrentGame();
  }

  /// Triggered on foreground: reconcile elapsed time (tamper-safe), credit the
  /// capped earnings, and stage the summary for the "Welcome Back" modal.
  void handleResume() {
    final savedUtc = _pausedWallUtc;
    final savedUptime = _pausedUptimeMs;
    if (savedUtc == null) return;

    final notifier = _ref.read(gameStateProvider.notifier);
    final summary = OfflineSimulator.simulate(
      savedAtUtc: savedUtc,
      resumedAtUtc: DateTime.now().toUtc(),
      savedDeviceUptimeMs: savedUptime ?? 0,
      resumedDeviceUptimeMs: _monotonic.elapsedMilliseconds,
      incomeRatePerSecond: notifier.totalIncomeRate(),
      offlineCap: notifier.effectiveOfflineCap,
    );

    _pausedWallUtc = null;
    _pausedUptimeMs = null;

    if (summary.isEmpty) return;

    notifier.grantOfflineEarnings(summary.finalEarnedCash);
    state = summary;
  }

  /// Ethical, 100% opt-in rewarded-ad doubling: shows a rewarded video and,
  /// upon successful completion, credits a second copy of the base offline
  /// earnings exactly once per summary. Returns true when the reward was
  /// earned, false on skip/failure. Fully offline-playable regardless (the base
  /// amount was already granted on resume).
  Future<bool> doubleWithRewardedAd() async {
    final current = state;
    if (current == null || current.isDoubledByRewardedAd) return false;

    final adService = _ref.read(adServiceProvider);
    final result = await adService.showRewarded(placementId: 'offline_double');
    if (result != AdResult.earned) return false;

    _ref.read(gameStateProvider.notifier).grantOfflineEarnings(current.baseEarnedCash);
    state = current.withMultiplier(2.0);
    return true;
  }

  /// Hides the modal. Earnings stay granted regardless (no forced reward).
  void dismissWelcomeBack() => state = null;

  Future<void> _persistCurrentGame() async {
    try {
      final snapshot = _ref.read(gameStateProvider).toJson();
      await _ref.read(saveRepositoryProvider).saveState(snapshot);
    } catch (_) {
      // Persistence is best-effort: a failed offline save must never crash the
      // resume flow or lose in-memory progress.
    }
  }

  @override
  void dispose() {
    _listener.dispose();
    _monotonic.stop();
    super.dispose();
  }
}

final offlineControllerProvider =
    StateNotifierProvider<OfflineController, OfflineEarningsSummary?>((ref) {
  return OfflineController(ref);
});
