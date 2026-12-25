import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/application/providers/game_state_provider.dart';
import 'package:idle_office_tycoon/application/providers/prestige_provider.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/department.dart';
import 'package:idle_office_tycoon/domain/models/department_config.dart';
import 'package:idle_office_tycoon/domain/models/game_state.dart';
import 'package:idle_office_tycoon/domain/models/prestige_config.dart';

/// User Story 4 application tests: IPO soft-reset execution and permanent
/// Shareholder perk unlocks. These exercise [GameStateNotifier] (the
/// authoritative StateNotifier carrying cash/departments/shares) directly, plus
/// a light ProviderContainer integration check for the reactive IPO preview and
/// [PrestigeController] delegation.

/// Best-effort double reading of a [BigNumber] for tolerance-based assertions.
double approx(BigNumber n) =>
    n.mantissa * math.pow(10.0, n.exponent).toDouble();

void main() {
  DepartmentConfig dept(String id, {double income = 10.0, double baseCost = 10.0}) {
    return DepartmentConfig(
      id: id,
      displayName: id,
      baseCost: BigNumber.fromDouble(baseCost),
      costGrowthRate: 1.07,
      baseIncomePerSecond: BigNumber.fromDouble(income),
      managerHireCost: BigNumber.fromDouble(1000.0),
      managerName: 'Manager $id',
      milestones: const [],
    );
  }

  final configs = [dept('reception'), dept('sales')];

  final prestigeCfg = PrestigeConfig(
    formula: PrestigeFormulaConfig(
      baseDivisor: BigNumber.fromDouble(1e7),
      baseFactor: 150.0,
      exponent: 0.5,
      bonusPerShare: 0.02,
    ),
    perks: [
      const ShareholderPerkConfig(
        id: 'board_synergy',
        title: 'Corporate Synergy',
        description: '+15% global income',
        shareCost: 25,
        effectType: 'globalIncome',
        effectValue: 0.15,
      ),
      const ShareholderPerkConfig(
        id: 'bulk_supplier_deal',
        title: 'Wholesale Furniture',
        description: '-10% upgrade costs',
        shareCost: 100,
        effectType: 'costDiscount',
        effectValue: 0.10,
      ),
      const ShareholderPerkConfig(
        id: 'turbo_keyboards',
        title: 'Mechanical Keyboards',
        description: '+50% tap value',
        shareCost: 35,
        effectType: 'tapPower',
        effectValue: 0.50,
      ),
      const ShareholderPerkConfig(
        id: 'executive_overtime',
        title: 'Night Shift Lighting',
        description: '+2h offline cap',
        shareCost: 50,
        effectType: 'offlineCapHours',
        effectValue: 2.0,
      ),
    ],
  );

  GameState seed({
    BigNumber? career,
    BigNumber? cash,
    int shares = 0,
    int earned = 0,
    int ipoCount = 0,
    Set<String> perks = const {},
    int receptionLevel = 5,
    int bulk = 10,
  }) {
    return GameState(
      cash: cash ?? BigNumber.fromDouble(5e6),
      gems: 3,
      departments: {
        'reception': DepartmentState(
          id: 'reception',
          level: receptionLevel,
          isUnlocked: true,
          hasManager: true,
        ),
      },
      unlockedUpgradeIds: const {'legacy_upgrade'},
      careerLifetimeCash: career ?? BigNumber.fromDouble(1e7),
      shares: shares,
      totalSharesEarnedAllTime: earned,
      totalPrestiges: ipoCount,
      unlockedPerkIds: perks,
      bulkBuyMode: bulk,
    );
  }

  GameStateNotifier createNotifier(GameState initial) {
    return GameStateNotifier(
      departmentConfigs: configs,
      prestigeConfig: prestigeCfg,
      initialState: initial,
    );
  }

  GameStateNotifier makeNotifier(GameState initial) {
    final notifier = createNotifier(initial);
    addTearDown(notifier.dispose);
    return notifier;
  }

  group('IPO soft-reset (executeIpo)', () {
    test('credits pending shares and resets soft progress', () {
      final notifier = makeNotifier(seed());
      final gained = notifier.executeIpo();

      expect(gained, 150);
      final s = notifier.state;
      expect(s.shares, 150);
      expect(s.totalSharesEarnedAllTime, 150);
      expect(s.totalPrestiges, 1);
      // Soft cash fully cleared back to the initial seed.
      expect(s.cash, BigNumber.zero);
      // Department levels reset to the starter seed (Reception Lv 1).
      expect(s.departments['reception']!.level, 1);
      expect(s.departments['sales']!.isUnlocked, isFalse);
      // Cash-purchased upgrades are wiped, but premium gems persist.
      expect(s.unlockedUpgradeIds, isEmpty);
      expect(s.gems, 3);
      // Bulk-buy preference is retained across the reset (T045 requirement).
      expect(s.bulkBuyMode, 10);
    });

    test('lifetime career cash is preserved (never reset)', () {
      final notifier = makeNotifier(seed(career: BigNumber.fromDouble(1e7)));
      notifier.executeIpo();
      expect(notifier.state.careerLifetimeCash, BigNumber.fromDouble(1e7));
    });

    test('only rewards growth since the last IPO', () {
      final notifier = makeNotifier(seed(
        career: BigNumber.fromDouble(4e7),
        shares: 150,
        earned: 150,
        ipoCount: 1,
      ));
      final gained = notifier.executeIpo();

      expect(gained, 150); // gross 300 - 150 already issued
      expect(notifier.state.shares, 300);
      expect(notifier.state.totalSharesEarnedAllTime, 300);
      expect(notifier.state.totalPrestiges, 2);
    });

    test('is a no-op below the valuation threshold', () {
      final notifier = makeNotifier(seed(
        career: BigNumber.zero,
        cash: BigNumber.fromDouble(100),
      ));
      final gained = notifier.executeIpo();

      expect(gained, 0);
      expect(notifier.state.cash, BigNumber.fromDouble(100));
      expect(notifier.state.totalPrestiges, 0);
    });

    test('permanently unlocked perks survive the reset', () {
      final notifier = makeNotifier(seed(perks: const {'board_synergy'}));
      notifier.executeIpo();
      expect(notifier.state.unlockedPerkIds, contains('board_synergy'));
    });
  });

  group('Shareholder perk purchase (purchasePerk)', () {
    test('spends shares and unlocks the perk permanently', () {
      final notifier = makeNotifier(seed(shares: 100));
      final ok = notifier.purchasePerk('board_synergy');

      expect(ok, isTrue);
      expect(notifier.state.shares, 75);
      expect(notifier.state.unlockedPerkIds, contains('board_synergy'));
    });

    test('rejects when shares are insufficient', () {
      final notifier = makeNotifier(seed(shares: 10));
      final ok = notifier.purchasePerk('bulk_supplier_deal');

      expect(ok, isFalse);
      expect(notifier.state.shares, 10);
      expect(notifier.state.unlockedPerkIds, isEmpty);
    });

    test('rejects an already-owned perk', () {
      final notifier = makeNotifier(
        seed(shares: 100, perks: const {'board_synergy'}),
      );
      final ok = notifier.purchasePerk('board_synergy');

      expect(ok, isFalse);
      expect(notifier.state.shares, 100);
    });

    test('rejects an unknown perk id', () {
      final notifier = makeNotifier(seed(shares: 1000));
      expect(notifier.purchasePerk('nonexistent'), isFalse);
    });

    test('global-income perk boosts the passive rate by +15%', () {
      final plain = makeNotifier(seed(receptionLevel: 10, shares: 0));
      final boosted = makeNotifier(
        seed(receptionLevel: 10, shares: 0, perks: const {'board_synergy'}),
      );
      final base = plain.totalIncomeRate();
      final withPerk = boosted.totalIncomeRate();

      expect(approx(withPerk), closeTo(approx(base) * 1.15, 1e-3));
    });

    test('offline-cap perk extends the effective cap by +2h', () {
      final notifier = makeNotifier(seed(perks: const {'executive_overtime'}));
      expect(notifier.effectiveOfflineCap, const Duration(hours: 10));
    });

    test('cost-discount perk makes an upgrade cheaper', () {
      // Reception Lv1 next-level full cost = 10 * 1.07^1 ~= 10.7; discounted
      // (x0.9) ~= 9.63. Cash of 10 buys with the discount but not without.
      final without = makeNotifier(
        seed(receptionLevel: 1, cash: BigNumber.fromDouble(10.0), bulk: 1),
      );
      final withDiscount = makeNotifier(
        seed(
          receptionLevel: 1,
          cash: BigNumber.fromDouble(10.0),
          bulk: 1,
          perks: const {'bulk_supplier_deal'},
        ),
      );

      expect(without.purchaseUpgrade('reception'), isFalse);
      expect(withDiscount.purchaseUpgrade('reception'), isTrue);
    });
  });

  group('Reactive preview & controller (integration)', () {
    Future<ProviderContainer> buildContainer(GameState initial) async {
      final container = ProviderContainer(overrides: [
        departmentConfigsProvider.overrideWith((ref) => Future.value(configs)),
        prestigeConfigProvider.overrideWith((ref) => Future.value(prestigeCfg)),
        gameStateProvider.overrideWith(
          (ref) => createNotifier(initial),
        ),
      ]);
      addTearDown(container.dispose);
      // Ensure the async balance config is materialised before reading derived
      // providers that fall back to `.value`.
      await container.read(prestigeConfigProvider.future);
      return container;
    }

    test('ipoPreviewProvider reports pending shares and next multiplier',
        () async {
      final container = await buildContainer(seed());
      final preview = container.read(ipoPreviewProvider);

      expect(preview.canIpo, isTrue);
      expect(preview.pendingShares, 150);
      expect(preview.currentMultiplier, 1.0);
      expect(preview.nextMultiplier, closeTo(1.0 + 150 * 0.02, 1e-9));
    });

    test('PrestigeController.confirmIpo delegates and refreshes state',
        () async {
      final container = await buildContainer(seed());
      final gained =
          container.read(prestigeControllerProvider.notifier).confirmIpo();

      expect(gained, 150);
      expect(container.read(prestigeControllerProvider).currentShares, 150);
      expect(container.read(gameStateProvider).shares, 150);
    });

    test('PrestigeController.buyPerk spends shares', () async {
      final container = await buildContainer(seed(shares: 100));
      final ok =
          container.read(prestigeControllerProvider.notifier).buyPerk('turbo_keyboards');

      expect(ok, isTrue);
      expect(container.read(prestigeControllerProvider).currentShares, 65);
      expect(container.read(prestigeControllerProvider).unlockedPerkIds,
          contains('turbo_keyboards'));
    });
  });
}
