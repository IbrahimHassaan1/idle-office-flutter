import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/prestige_config.dart';
import 'package:idle_office_tycoon/domain/services/prestige_calculator.dart';

/// User Story 4 tests: IPO share valuation formula and Shareholder perk
/// aggregation. All values are sourced from a data-driven [PrestigeConfig] so
/// the assertions double as a balance regression guard.
void main() {
  // Mirrors the shipped assets/data/prestige.json formula:
  //   gross = floor(150 * sqrt(careerCash / 1e7))
  final formula = PrestigeFormulaConfig(
    baseDivisor: BigNumber.fromString('1.0e7'),
    baseFactor: 150.0,
    exponent: 0.5,
    bonusPerShare: 0.02,
  );

  const perks = <ShareholderPerkConfig>[
    ShareholderPerkConfig(
      id: 'board_synergy',
      title: 'Corporate Synergy',
      description: '+15% global income',
      shareCost: 25,
      effectType: 'globalIncome',
      effectValue: 0.15,
    ),
    ShareholderPerkConfig(
      id: 'turbo_keyboards',
      title: 'Mechanical Keyboards',
      description: '+50% tap value',
      shareCost: 35,
      effectType: 'tapPower',
      effectValue: 0.50,
    ),
    ShareholderPerkConfig(
      id: 'bulk_supplier_deal',
      title: 'Wholesale Furniture',
      description: '-10% upgrade costs',
      shareCost: 100,
      effectType: 'costDiscount',
      effectValue: 0.10,
    ),
    ShareholderPerkConfig(
      id: 'executive_overtime',
      title: 'Night Shift Lighting',
      description: '+2h offline cap',
      shareCost: 50,
      effectType: 'offlineCapHours',
      effectValue: 2.0,
    ),
  ];

  group('IPO gross valuation', () {
    test('first \$10M threshold yields ~150 shares', () {
      expect(
        PrestigeCalculator.computeGrossShares(
          careerLifetimeCash: BigNumber.fromDouble(1e7),
          formula: formula,
        ),
        150,
      );
    });

    test('scaling with sqrt: \$40M yields 300 shares', () {
      expect(
        PrestigeCalculator.computeGrossShares(
          careerLifetimeCash: BigNumber.fromDouble(4e7),
          formula: formula,
        ),
        300,
      );
    });

    test('sub-threshold small career cash yields few shares', () {
      // 150 * sqrt(1e5 / 1e7) = 150 * 0.1 = 15
      expect(
        PrestigeCalculator.computeGrossShares(
          careerLifetimeCash: BigNumber.fromDouble(1e5),
          formula: formula,
        ),
        15,
      );
    });

    test('zero career cash yields zero shares', () {
      expect(
        PrestigeCalculator.computeGrossShares(
          careerLifetimeCash: BigNumber.zero,
          formula: formula,
        ),
        0,
      );
    });

    test('a valuation below one share floors to zero', () {
      // 150 * sqrt(1 / 1e7) ~= 0.047 -> 0
      expect(
        PrestigeCalculator.computeGrossShares(
          careerLifetimeCash: BigNumber.one,
          formula: formula,
        ),
        0,
      );
    });

    test('astronomically large career cash saturates instead of overflowing',
        () {
      expect(
        PrestigeCalculator.computeGrossShares(
          careerLifetimeCash: BigNumber(5.0, 40),
          formula: formula,
        ),
        PrestigeCalculator.maxShareCount,
      );
    });
  });

  group('Pending shares (net of lifetime issuance)', () {
    test('fresh run: pending equals gross', () {
      expect(
        PrestigeCalculator.computePendingShares(
          careerLifetimeCash: BigNumber.fromDouble(1e7),
          totalSharesEarnedAllTime: 0,
          formula: formula,
        ),
        150,
      );
    });

    test('only rewards growth since the last IPO', () {
      // gross 300 - 150 already issued = 150 new
      expect(
        PrestigeCalculator.computePendingShares(
          careerLifetimeCash: BigNumber.fromDouble(4e7),
          totalSharesEarnedAllTime: 150,
          formula: formula,
        ),
        150,
      );
    });

    test('never double-claims: pending clamps to zero when fully earned', () {
      expect(
        PrestigeCalculator.computePendingShares(
          careerLifetimeCash: BigNumber.fromDouble(1e7),
          totalSharesEarnedAllTime: 150,
          formula: formula,
        ),
        0,
      );
    });

    test('canExecuteIpo reflects the pending gate', () {
      expect(
        PrestigeCalculator.canExecuteIpo(
          careerLifetimeCash: BigNumber.fromDouble(1e7),
          totalSharesEarnedAllTime: 0,
          formula: formula,
        ),
        isTrue,
      );
      expect(
        PrestigeCalculator.canExecuteIpo(
          careerLifetimeCash: BigNumber.fromDouble(1e7),
          totalSharesEarnedAllTime: 150,
          formula: formula,
        ),
        isFalse,
      );
    });
  });

  group('Share multiplier', () {
    test('each unspent share grants +2% (data-driven bonusPerShare)', () {
      expect(
        PrestigeCalculator.multiplierFor(shares: 0, bonusPerShare: 0.02),
        1.0,
      );
      expect(
        PrestigeCalculator.multiplierFor(shares: 100, bonusPerShare: 0.02),
        closeTo(3.0, 1e-9),
      );
    });
  });

  group('Shareholder perk aggregation', () {
    test('no perks unlocked returns neutral identity factors', () {
      const none = <String>{};
      expect(
        PrestigeCalculator.globalIncomeMultiplier(
            unlockedPerkIds: none, perks: perks),
        1.0,
      );
      expect(
        PrestigeCalculator.tapPowerMultiplier(
            unlockedPerkIds: none, perks: perks),
        1.0,
      );
      expect(
        PrestigeCalculator.costDiscountMultiplier(
            unlockedPerkIds: none, perks: perks),
        1.0,
      );
      expect(
        PrestigeCalculator.offlineCapBonusHours(
            unlockedPerkIds: none, perks: perks),
        0,
      );
    });

    test('global income perk applies +15%', () {
      expect(
        PrestigeCalculator.globalIncomeMultiplier(
            unlockedPerkIds: const {'board_synergy'}, perks: perks),
        closeTo(1.15, 1e-9),
      );
    });

    test('tap power perk applies +50%', () {
      expect(
        PrestigeCalculator.tapPowerMultiplier(
            unlockedPerkIds: const {'turbo_keyboards'}, perks: perks),
        closeTo(1.5, 1e-9),
      );
    });

    test('cost discount perk applies -10%', () {
      expect(
        PrestigeCalculator.costDiscountMultiplier(
            unlockedPerkIds: const {'bulk_supplier_deal'}, perks: perks),
        closeTo(0.9, 1e-9),
      );
    });

    test('offline cap perk grants +2 hours', () {
      expect(
        PrestigeCalculator.offlineCapBonusHours(
            unlockedPerkIds: const {'executive_overtime'}, perks: perks),
        2,
      );
    });

    test('unrelated unlocked perks do not leak into other effect types', () {
      // Owning only the discount perk must not change income/tap/offline.
      const onlyDiscount = {'bulk_supplier_deal'};
      expect(
        PrestigeCalculator.globalIncomeMultiplier(
            unlockedPerkIds: onlyDiscount, perks: perks),
        1.0,
      );
      expect(
        PrestigeCalculator.tapPowerMultiplier(
            unlockedPerkIds: onlyDiscount, perks: perks),
        1.0,
      );
      expect(
        PrestigeCalculator.offlineCapBonusHours(
            unlockedPerkIds: onlyDiscount, perks: perks),
        0,
      );
    });
  });
}
