/// Pure value-object representing a stackable "Coffee Frenzy" temporary
/// income multiplier (User Story 6, FR-050 / spec scenario 2).
///
/// Boost semantics:
///  * Each activation (from watching a rewarded ad) adds 20 minutes of 2x
///    passive income.
///  * Activations stack by extending duration; the multiplier itself is always
///    2x while any time remains.
///  * Total duration is capped at 2 hours (120 minutes / 6 stacks).
///
/// Time is never read from the wall clock inside this model: remaining seconds
/// are decremented externally by the tick loop, making the model trivially
/// deterministic in tests.
class BoostTimer {
  /// Remaining boost seconds. 0 means no active boost.
  final int remainingSeconds;

  /// Seconds granted per single rewarded-ad activation.
  static const int boostDurationSeconds = 20 * 60; // 20 min

  /// Absolute cap for a single contiguous boosted window.
  static const int maxStackSeconds = 2 * 60 * 60; // 120 min

  /// Multiplier applied to all passive income while [isActive].
  static const double multiplier = 2.0;

  const BoostTimer({this.remainingSeconds = 0});

  /// No-op singleton when the boost has expired or was never activated.
  static const BoostTimer idle = BoostTimer();

  bool get isActive => remainingSeconds > 0;

  /// The combined income multiplier derived from this timer.
  double get incomeMultiplier => isActive ? multiplier : 1.0;

  /// Stacks one more 20-minute activation, clamped at the 2-hour cap.
  BoostTimer stack() {
    final next = (remainingSeconds + boostDurationSeconds);
    return BoostTimer(
      remainingSeconds: next > maxStackSeconds ? maxStackSeconds : next,
    );
  }

  /// Advances the timer by [dt] seconds, draining toward zero.
  BoostTimer tick(double dt) {
    if (remainingSeconds == 0) return this;
    final next = remainingSeconds - dt.round();
    return BoostTimer(remainingSeconds: next > 0 ? next : 0);
  }

  /// Human-readable remaining time like "19m 30s" or "1h 5m".
  String get remainingLabel {
    if (!isActive) return 'Idle';
    final h = remainingSeconds ~/ 3600;
    final m = (remainingSeconds % 3600) ~/ 60;
    final s = remainingSeconds % 60;
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m ${s}s';
    return '${s}s';
  }
}
