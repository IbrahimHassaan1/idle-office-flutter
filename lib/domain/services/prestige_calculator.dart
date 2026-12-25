import 'dart:math' as math;

import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/prestige_config.dart';

/// Pure, deterministic IPO valuation & Shareholder-perk engine
/// (User Story 4).
///
/// Holds zero Flutter/IO dependencies so the entire prestige loop runs headlessly
/// in unit tests and inside the CLI balance simulator. Every value is sourced
/// from the data-driven [PrestigeFormulaConfig] / [ShareholderPerkConfig] parsed
/// from `assets/data/prestige.json` — nothing about the economy is hard-coded
/// here (Constitution Principle I).
class PrestigeCalculator {
  const PrestigeCalculator._();

  /// Largest exactly-representable share count we are willing to materialise as
  /// a native `int`. Beyond this the valuation is saturating (astronomically
  /// generous) and clamping keeps arithmetic free of overflow glitches.
  static const int maxShareCount = 0x7FFFFFFFFFFFFFFF;

  /// Lifetime (gross) shares the current career cash entitles the player to:
  ///
  /// `gross = floor(baseFactor * (careerLifetimeCash / baseDivisor) ^ exponent)`
  ///
  /// which for the shipped balance (`150`, `1e7`, `0.5`) yields ~150 shares at
  /// the first $10M threshold. Monotonic in [careerLifetimeCash].
  static int computeGrossShares({
    required BigNumber careerLifetimeCash,
    required PrestigeFormulaConfig formula,
  }) {
    if (careerLifetimeCash.isZero || formula.baseDivisor.isZero) return 0;

    final ratio = careerLifetimeCash / formula.baseDivisor;
    final powered = ratio.pow(formula.exponent);
    final scaled = powered.multiplyByDouble(formula.baseFactor);
    return _floorToInt(scaled);
  }

  /// Shares claimable by executing an IPO right now: the lifetime entitlement
  /// minus every share already ever issued, so a run only rewards *new* growth
  /// and shares can never be double-claimed across repeated offerings.
  static int computePendingShares({
    required BigNumber careerLifetimeCash,
    required int totalSharesEarnedAllTime,
    required PrestigeFormulaConfig formula,
  }) {
    final gross = computeGrossShares(
      careerLifetimeCash: careerLifetimeCash,
      formula: formula,
    );
    final pending = gross - totalSharesEarnedAllTime;
    return pending < 0 ? 0 : pending;
  }

  /// True when an IPO would issue at least one share.
  static bool canExecuteIpo({
    required BigNumber careerLifetimeCash,
    required int totalSharesEarnedAllTime,
    required PrestigeFormulaConfig formula,
  }) =>
      computePendingShares(
        careerLifetimeCash: careerLifetimeCash,
        totalSharesEarnedAllTime: totalSharesEarnedAllTime,
        formula: formula,
      ) >
      0;

  /// Permanent revenue multiplier granted by a stack of unspent [shares]
  /// (`1 + shares * bonusPerShare`), matching the data-model passive boost.
  static double multiplierFor({
    required int shares,
    required double bonusPerShare,
  }) =>
      1.0 + (shares * bonusPerShare);

  // ---------------------------------------------------------------------------
  // Shareholder perk aggregation
  //
  // Perks are single-rank, permanently-owned booleans captured by [unlockedPerkIds].
  // Each helper folds the matching effect types into a single multiplicative
  // (or additive, for the offline cap) factor. Unknown / unowned perks are inert,
  // so every helper returns its neutral identity when nothing is unlocked.
  // ---------------------------------------------------------------------------

  /// Additive global income bonus -> multiplier (e.g. +15% => 1.15).
  static double globalIncomeMultiplier({
    required Set<String> unlockedPerkIds,
    required List<ShareholderPerkConfig> perks,
  }) {
    double bonus = 0.0;
    for (final p in perks) {
      if (p.effectType == 'globalIncome' && unlockedPerkIds.contains(p.id)) {
        bonus += p.effectValue;
      }
    }
    return 1.0 + bonus;
  }

  /// Additive tap-power bonus -> multiplier (e.g. +50% => 1.5).
  static double tapPowerMultiplier({
    required Set<String> unlockedPerkIds,
    required List<ShareholderPerkConfig> perks,
  }) {
    double bonus = 0.0;
    for (final p in perks) {
      if (p.effectType == 'tapPower' && unlockedPerkIds.contains(p.id)) {
        bonus += p.effectValue;
      }
    }
    return 1.0 + bonus;
  }

  /// Multiplicative upgrade-cost discount (e.g. -10% => 0.9). Clamped to a
  /// small positive floor so stacked discounts can never zero/negate a price.
  static double costDiscountMultiplier({
    required Set<String> unlockedPerkIds,
    required List<ShareholderPerkConfig> perks,
  }) {
    double factor = 1.0;
    for (final p in perks) {
      if (p.effectType == 'costDiscount' && unlockedPerkIds.contains(p.id)) {
        factor *= (1.0 - p.effectValue);
      }
    }
    if (factor < 0.01) factor = 0.01;
    return factor;
  }

  /// Extra offline-earning cap granted by perks, in whole hours (added on top
  /// of the base 8h cap by the caller).
  static int offlineCapBonusHours({
    required Set<String> unlockedPerkIds,
    required List<ShareholderPerkConfig> perks,
  }) {
    double hours = 0.0;
    for (final p in perks) {
      if (p.effectType == 'offlineCapHours' && unlockedPerkIds.contains(p.id)) {
        hours += p.effectValue;
      }
    }
    return hours.floor();
  }

  /// Converts a non-negative [BigNumber] to the nearest lower integer without
  /// overflowing the platform int. Values below 1 collapse to 0; values above
  /// the safe integer window saturate at [maxShareCount].
  static int _floorToInt(BigNumber value) {
    if (value.isZero) return 0;
    if (value.exponent < 0) return 0; // magnitude < 1
    if (value.exponent > 15) return maxShareCount; // saturating, absurdly large

    final double asDouble = value.mantissa * math.pow(10.0, value.exponent);
    // `BigNumber.pow` works in log space, so an exact square root such as
    // sqrt(4) -> 2 can land on 1.9999999997. A tiny relative nudge restores the
    // mathematically correct integer without ever promoting a genuine value.
    final int floored = (asDouble * (1.0 + 1e-9)).floor();
    return floored < 0 ? 0 : floored;
  }
}
