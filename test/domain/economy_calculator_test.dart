import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/department_config.dart';
import 'package:idle_office_tycoon/domain/services/economy_calculator.dart';

void main() {
  late DepartmentConfig sampleReception;

  setUp(() {
    sampleReception = DepartmentConfig(
      id: 'reception',
      displayName: 'Reception Desk',
      baseCost: BigNumber.fromDouble(10.0),
      costGrowthRate: 1.07,
      baseIncomePerSecond: BigNumber.fromDouble(1.0),
      managerHireCost: BigNumber.fromDouble(100.0),
      managerName: 'Pam',
      milestones: const [
        MilestoneConfig(level: 10, multiplier: 2.0),
        MilestoneConfig(level: 25, multiplier: 2.0),
        MilestoneConfig(level: 50, multiplier: 3.0),
      ],
    );
  });

  group('EconomyCalculator - Single Upgrade Cost', () {
    test('level 0 cost equals base cost', () {
      final cost = EconomyCalculator.calculateSingleUpgradeCost(
        config: sampleReception,
        currentLevel: 0,
      );
      expect(cost, equals(BigNumber.fromDouble(10.0)));
    });

    test('level 1 cost equals baseCost * 1.07^1 = 10.7', () {
      final cost = EconomyCalculator.calculateSingleUpgradeCost(
        config: sampleReception,
        currentLevel: 1,
      );
      expect(cost.mantissa, closeTo(1.07, 1e-4));
      expect(cost.exponent, equals(1));
    });

    test('level 10 cost escalates exponentially (10 * 1.07^10 = ~19.67)', () {
      final cost = EconomyCalculator.calculateSingleUpgradeCost(
        config: sampleReception,
        currentLevel: 10,
      );
      expect(cost.mantissa, closeTo(1.967, 1e-2));
      expect(cost.exponent, equals(1));
    });
  });

  group('EconomyCalculator - Analytical Bulk-Buy (Geometric Series)', () {
    test('bulk cost for 1 level matches single upgrade cost', () {
      final single = EconomyCalculator.calculateSingleUpgradeCost(
        config: sampleReception,
        currentLevel: 5,
      );
      final bulk1 = EconomyCalculator.calculateBulkUpgradeCost(
        config: sampleReception,
        currentLevel: 5,
        count: 1,
      );
      expect(bulk1.mantissa, closeTo(single.mantissa, 1e-6));
      expect(bulk1.exponent, equals(single.exponent));
    });

    test('bulk cost for 10 levels equals sum of individual levels', () {
      final bulk10 = EconomyCalculator.calculateBulkUpgradeCost(
        config: sampleReception,
        currentLevel: 0,
        count: 10,
      );

      // Manual sum of level 0 to 9: 10 * (1.07^10 - 1) / (1.07 - 1) = 138.164
      expect(bulk10.exponent, equals(2));
      expect(bulk10.mantissa, closeTo(1.3816, 1e-2));
    });

    test('calculates max affordable levels given available cash', () {
      // With $150 available at level 0, can afford 10 levels (costs ~138.16)
      final maxAffordable = EconomyCalculator.calculateMaxAffordableUpgrades(
        config: sampleReception,
        currentLevel: 0,
        availableCash: BigNumber.fromDouble(150.0),
      );

      expect(maxAffordable.count, equals(10));
      expect(maxAffordable.totalCost <= BigNumber.fromDouble(150.0), isTrue);
    });

    test('returns 0 affordable if cash is less than level 0 cost', () {
      final maxAffordable = EconomyCalculator.calculateMaxAffordableUpgrades(
        config: sampleReception,
        currentLevel: 0,
        availableCash: BigNumber.fromDouble(5.0),
      );

      expect(maxAffordable.count, equals(0));
      expect(maxAffordable.totalCost, equals(BigNumber.zero));
    });
  });

  group('EconomyCalculator - Income & Tap Bonus', () {
    test('calculates base income without milestone bonus', () {
      final rate = EconomyCalculator.calculateDepartmentIncomeRate(
        config: sampleReception,
        level: 5,
        upgradeMultiplier: 1.0,
        prestigeMultiplier: 1.0,
      );
      // 1.0 * 5 = 5.0/sec
      expect(rate, equals(BigNumber.fromDouble(5.0)));
    });

    test('applies milestone multiplier when level threshold passed', () {
      final rateLv10 = EconomyCalculator.calculateDepartmentIncomeRate(
        config: sampleReception,
        level: 10,
        upgradeMultiplier: 1.0,
        prestigeMultiplier: 1.0,
      );
      // 1.0 * 10 * 2.0 (Lv 10 milestone) = 20.0/sec
      expect(rateLv10, equals(BigNumber.fromDouble(20.0)));

      final rateLv25 = EconomyCalculator.calculateDepartmentIncomeRate(
        config: sampleReception,
        level: 25,
        upgradeMultiplier: 1.0,
        prestigeMultiplier: 1.0,
      );
      // 1.0 * 25 * 2.0 (Lv 10) * 2.0 (Lv 25) = 100.0/sec
      expect(rateLv25, equals(BigNumber.fromDouble(100.0)));
    });

    test('calculates tap bonus correctly', () {
      final totalIncome = BigNumber.fromDouble(100.0);
      final tapBonus = EconomyCalculator.calculateTapBonus(
        totalIncomeRate: totalIncome,
        tapMultiplier: 1.0,
      );
      // 100.0 * 0.25 = 25.0
      expect(tapBonus, equals(BigNumber.fromDouble(25.0)));
    });
  });
}
