import 'package:idle_office_tycoon/domain/models/big_number.dart';

/// Immutable result of an offline-progression calculation (data-model §1.5).
///
/// Produced purely by [OfflineSimulator] and consumed by the "Welcome Back"
/// modal. Kept free of any Flutter/IO dependency so it is trivially testable.
class OfflineEarningsSummary {
  /// Real elapsed time since the last save (after tamper clamping, before cap).
  final Duration elapsedDuration;

  /// Elapsed time actually credited (clamped to the offline cap).
  final Duration cappedDuration;

  /// Cash earned at the passive rate before any rewarded-ad multiplier.
  final BigNumber baseEarnedCash;

  /// Multiplier applied on top of [baseEarnedCash] (1.0 base, 2.0 after an ad).
  final double multiplier;

  /// Final cash credited to the player.
  final BigNumber finalEarnedCash;

  /// Whether a rewarded ad has already doubled this session's earnings.
  final bool isDoubledByRewardedAd;

  const OfflineEarningsSummary({
    required this.elapsedDuration,
    required this.cappedDuration,
    required this.baseEarnedCash,
    required this.multiplier,
    required this.finalEarnedCash,
    this.isDoubledByRewardedAd = false,
  });

  /// True when nothing meaningful was earned (e.g. clock rollback or instant
  /// resume) — the "Welcome Back" modal should then stay hidden.
  bool get isEmpty => finalEarnedCash.isZero;

  /// Returns a copy with the [multiplier] re-applied to the base earnings
  /// (used by the ethical rewarded-ad doubling flow).
  OfflineEarningsSummary withMultiplier(double newMultiplier) {
    return OfflineEarningsSummary(
      elapsedDuration: elapsedDuration,
      cappedDuration: cappedDuration,
      baseEarnedCash: baseEarnedCash,
      multiplier: newMultiplier,
      finalEarnedCash: baseEarnedCash.multiplyByDouble(newMultiplier),
      isDoubledByRewardedAd: newMultiplier > 1.0,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is OfflineEarningsSummary &&
      other.cappedDuration == cappedDuration &&
      other.finalEarnedCash.compareTo(finalEarnedCash) == 0 &&
      other.isDoubledByRewardedAd == isDoubledByRewardedAd;

  @override
  int get hashCode => Object.hash(cappedDuration, finalEarnedCash, isDoubledByRewardedAd);
}
