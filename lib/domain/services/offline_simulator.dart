import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/offline_summary.dart';

/// Pure, deterministic offline-progression engine (User Story 3).
///
/// Reconciles the device wall-clock against a monotonic uptime source so that
/// clock manipulation neither rewards nor penalizes the player (research §5):
///  * Negative deltas (clock rolled back) clamp to zero — progress is preserved.
///  * Wall-clock advanced far beyond monotonic uptime (forward hack) credits
///    only the tamper-evident monotonic elapsed time.
///  * When monotonic uptime is unavailable (e.g. device rebooted), falls back to
///    the wall-clock delta, still clamped to zero.
///  * Credited duration is capped at [defaultOfflineCap] (8 hours by default).
///
/// Contains zero Flutter/IO imports and runs headlessly in unit tests.
class OfflineSimulator {
  /// Maximum offline duration credited per session (NFR: capped progression).
  static const Duration defaultOfflineCap = Duration(hours: 8);

  const OfflineSimulator._();

  /// Computes the earnings summary for a single pause/resume window.
  ///
  /// [savedDeviceUptimeMs] / [resumedDeviceUptimeMs] are monotonic uptime
  /// readings; pass `0` for either when a trustworthy monotonic value is not
  /// available (the calculator then falls back to the wall-clock delta).
  static OfflineEarningsSummary simulate({
    required DateTime savedAtUtc,
    required DateTime resumedAtUtc,
    required BigNumber incomeRatePerSecond,
    int savedDeviceUptimeMs = 0,
    int resumedDeviceUptimeMs = 0,
    Duration offlineCap = defaultOfflineCap,
  }) {
    final int wallDeltaMs = resumedAtUtc.difference(savedAtUtc).inMilliseconds;

    final bool monotonicUsable = savedDeviceUptimeMs > 0 &&
        resumedDeviceUptimeMs > 0 &&
        resumedDeviceUptimeMs >= savedDeviceUptimeMs;

    int effectiveMs;
    if (monotonicUsable) {
      final int monotonicDeltaMs = resumedDeviceUptimeMs - savedDeviceUptimeMs;
      if (wallDeltaMs < 0) {
        // Wall clock rolled backwards => clear tamper attempt; credit nothing.
        effectiveMs = 0;
      } else {
        // Trust the tamper-evident monotonic elapsed time. Forward clock hacks
        // (wall >> monotonic) are neutralised because we never exceed monotonic.
        effectiveMs = monotonicDeltaMs;
      }
    } else {
      // No monotonic reference: fall back to wall clock, clamping negatives.
      effectiveMs = wallDeltaMs < 0 ? 0 : wallDeltaMs;
    }

    if (effectiveMs < 0) effectiveMs = 0;

    final int capMs = offlineCap.inMilliseconds;
    final int creditedMs = effectiveMs > capMs ? capMs : effectiveMs;

    final Duration elapsed = Duration(milliseconds: effectiveMs);
    final Duration capped = Duration(milliseconds: creditedMs);

    final baseEarned = incomeRatePerSecond.multiplyByDouble(creditedMs / 1000.0);

    return OfflineEarningsSummary(
      elapsedDuration: elapsed,
      cappedDuration: capped,
      baseEarnedCash: baseEarned,
      multiplier: 1.0,
      finalEarnedCash: baseEarned,
    );
  }

  /// True when the wall-clock disagrees materially with the monotonic source,
  /// used to flag a suspected time-tamper attempt for telemetry/soft-rollback.
  static bool detectClockTamper({
    required DateTime savedAtUtc,
    required DateTime resumedAtUtc,
    required int savedDeviceUptimeMs,
    required int resumedDeviceUptimeMs,
    Duration tolerance = const Duration(minutes: 5),
  }) {
    final int wallDeltaMs = resumedAtUtc.difference(savedAtUtc).inMilliseconds;
    if (wallDeltaMs < 0) return true; // clock rolled backwards

    if (savedDeviceUptimeMs <= 0 || resumedDeviceUptimeMs <= 0) return false;
    if (resumedDeviceUptimeMs < savedDeviceUptimeMs) return true; // uptime went backwards

    final int monotonicDeltaMs = resumedDeviceUptimeMs - savedDeviceUptimeMs;
    return (wallDeltaMs - monotonicDeltaMs).abs() > tolerance.inMilliseconds;
  }
}
