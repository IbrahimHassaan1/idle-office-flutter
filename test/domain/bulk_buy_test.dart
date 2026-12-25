import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/department_config.dart';
import 'package:idle_office_tycoon/domain/services/economy_calculator.dart';

/// User Story 2 tests: analytical geometric-series bulk-buy and Max-buy solvers.
void main() {
  late DepartmentConfig sales;

  setUp(() {
    sales = DepartmentConfig(
      id: 'sales',
      displayName: 'Sales Floor',
      baseCost: BigNumber.fromDouble(720.0),
      costGrowthRate: 1.09,
      baseIncomePerSecond: BigNumber.fromDouble(32.0),
      managerHireCost: BigNumber.fromDouble(2500.0),
      managerName: 'Jim Halpert',
      milestones: const [
        MilestoneConfig(level: 10, multiplier: 2.0),
        MilestoneConfig(level: 25, multiplier: 2.0),
      ],
    );
  });

  group('Bulk-Buy Geometric Series', () {
    test('bulk cost for k levels equals baseCost * r^L * (r^k - 1)/(r - 1)', () {
      // From level 0, buying 10 levels:
      // 720 * (1.09^10 - 1) / (1.09 - 1) = 720 * 15.1929... ≈ 10938.9
      final bulk = EconomyCalculator.calculateBulkUpgradeCost(
        config: sales,
        currentLevel: 0,
        count: 10,
      );
      expect(bulk.mantissa, closeTo(1.0939, 1e-3));
      expect(bulk.exponent, equals(4));
    });

    test('bulk cost from a non-zero start level scales by r^L', () {
      final bulkFrom0 = EconomyCalculator.calculateBulkUpgradeCost(
        config: sales,
        currentLevel: 0,
        count: 5,
      );
      final bulkFrom10 = EconomyCalculator.calculateBulkUpgradeCost(
        config: sales,
        currentLevel: 10,
        count: 5,
      );
      // bulkFrom10 / bulkFrom0 should equal r^10 = 1.09^10 ≈ 2.3674
      final ratio = bulkFrom10.mantissa *
          _pow10(bulkFrom10.exponent) /
          (bulkFrom0.mantissa * _pow10(bulkFrom0.exponent));
      expect(ratio, closeTo(2.3674, 1e-3));
    });

    test('count of 1 equals the single-level cost', () {
      final single = EconomyCalculator.calculateSingleUpgradeCost(
        config: sales,
        currentLevel: 7,
      );
      final bulk1 = EconomyCalculator.calculateBulkUpgradeCost(
        config: sales,
        currentLevel: 7,
        count: 1,
      );
      expect(bulk1.mantissa, closeTo(single.mantissa, 1e-9));
      expect(bulk1.exponent, single.exponent);
    });

    test('count <= 0 returns zero cost', () {
      final bulk = EconomyCalculator.calculateBulkUpgradeCost(
        config: sales,
        currentLevel: 3,
        count: 0,
      );
      expect(bulk.isZero, isTrue);
    });
  });

  group('Max-Buy Solver', () {
    test('computes the largest affordable level count for available cash', () {
      // Cost of 10 from level 0 ≈ 10938.9; give 20000 => should afford 10
      final result = EconomyCalculator.calculateMaxAffordableUpgrades(
        config: sales,
        currentLevel: 0,
        availableCash: BigNumber.fromDouble(20000.0),
      );
      expect(result.count, greaterThanOrEqualTo(10));
      expect(result.totalCost <= BigNumber.fromDouble(20000.0), isTrue);
    });

    test('returns zero when a single level cannot be afforded', () {
      final result = EconomyCalculator.calculateMaxAffordableUpgrades(
        config: sales,
        currentLevel: 0,
        availableCash: BigNumber.fromDouble(100.0), // < 720 base cost
      );
      expect(result.count, equals(0));
      expect(result.totalCost.isZero, isTrue);
    });

    test('never exceeds available cash even when the analytic estimate rounds up', () {
      final cash = BigNumber.fromDouble(5000.0);
      final result = EconomyCalculator.calculateMaxAffordableUpgrades(
        config: sales,
        currentLevel: 0,
        availableCash: cash,
      );
      expect(result.totalCost <= cash, isTrue);
    });

    test('huge cash reserves scale the batch count exponentially', () {
      final result = EconomyCalculator.calculateMaxAffordableUpgrades(
        config: sales,
        currentLevel: 0,
        availableCash: BigNumber(1.0, 12), // 1e12
      );
      expect(result.count, greaterThan(50));
    });
  });
}

double _pow10(int exp) {
  double v = 1.0;
  for (var i = 0; i < exp; i++) {
    v *= 10.0;
  }
  return v;
}
