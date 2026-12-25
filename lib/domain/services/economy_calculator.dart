import 'dart:math' as math;
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/department_config.dart';

class AffordableUpgradeResult {
  final int count;
  final BigNumber totalCost;

  const AffordableUpgradeResult({
    required this.count,
    required this.totalCost,
  });
}

class EconomyCalculator {
  /// Computes the cost of purchasing a single level upgrade:
  /// Cost(L) = baseCost * (costGrowthRate)^L
  static BigNumber calculateSingleUpgradeCost({
    required DepartmentConfig config,
    required int currentLevel,
  }) {
    if (currentLevel == 0) {
      return config.baseCost;
    }

    final r = BigNumber.fromDouble(config.costGrowthRate);
    final growthTerm = r.pow(currentLevel);
    return config.baseCost * growthTerm;
  }

  /// Computes the bulk cost of purchasing [count] levels starting from [currentLevel]:
  /// Cost(L, k) = baseCost * r^L * ((r^k - 1) / (r - 1))
  static BigNumber calculateBulkUpgradeCost({
    required DepartmentConfig config,
    required int currentLevel,
    required int count,
  }) {
    if (count <= 0) return BigNumber.zero;
    if (count == 1) {
      return calculateSingleUpgradeCost(
        config: config,
        currentLevel: currentLevel,
      );
    }

    final double r = config.costGrowthRate;
    final rBig = BigNumber.fromDouble(r);
    final startTerm = config.baseCost * rBig.pow(currentLevel);

    // Sum of geometric series factor: (r^k - 1) / (r - 1)
    final double seriesSumFactor = (math.pow(r, count) - 1.0) / (r - 1.0);
    return startTerm.multiplyByDouble(seriesSumFactor);
  }

  /// Analytically determines the maximum levels affordable given [availableCash]:
  /// k = floor( ln( 1 + (availableCash * (r - 1)) / (baseCost * r^L) ) / ln(r) )
  static AffordableUpgradeResult calculateMaxAffordableUpgrades({
    required DepartmentConfig config,
    required int currentLevel,
    required BigNumber availableCash,
  }) {
    final singleCost = calculateSingleUpgradeCost(
      config: config,
      currentLevel: currentLevel,
    );

    if (availableCash < singleCost) {
      return const AffordableUpgradeResult(
        count: 0,
        totalCost: BigNumber.zero,
      );
    }

    final double r = config.costGrowthRate;
    final rBig = BigNumber.fromDouble(r);
    final currentLevelBase = config.baseCost * rBig.pow(currentLevel);

    // Cash / (baseCost * r^L)
    final ratio = availableCash / currentLevelBase;

    // Convert ratio to double (if beyond standard double range, cap at safe exponent)
    double ratioDouble;
    if (ratio.exponent > 15) {
      ratioDouble = math.pow(10.0, 15).toDouble();
    } else {
      ratioDouble = ratio.mantissa * math.pow(10.0, ratio.exponent);
    }

    final double arg = 1.0 + ratioDouble * (r - 1.0);
    int k = (math.log(arg) / math.log(r)).floor();

    if (k < 1) k = 1;

    // Verify exact cost and safely decrement if precision rounded slightly up
    BigNumber exactCost = calculateBulkUpgradeCost(
      config: config,
      currentLevel: currentLevel,
      count: k,
    );

    while (exactCost > availableCash && k > 0) {
      k--;
      exactCost = calculateBulkUpgradeCost(
        config: config,
        currentLevel: currentLevel,
        count: k,
      );
    }

    return AffordableUpgradeResult(count: k, totalCost: exactCost);
  }

  /// Calculates total income generated per second by a department:
  /// Rate = baseIncome * Level * Milestones * Upgrades * Prestige
  static BigNumber calculateDepartmentIncomeRate({
    required DepartmentConfig config,
    required int level,
    double upgradeMultiplier = 1.0,
    double prestigeMultiplier = 1.0,
  }) {
    if (level <= 0) return BigNumber.zero;

    // Base contribution
    final baseTotal = config.baseIncomePerSecond * BigNumber.fromInt(level);

    // Compute cumulative milestone bonuses
    double milestoneFactor = 1.0;
    for (final milestone in config.milestones) {
      if (level >= milestone.level) {
        milestoneFactor *= milestone.multiplier;
      }
    }

    final double totalFactor = milestoneFactor * upgradeMultiplier * prestigeMultiplier;
    return baseTotal.multiplyByDouble(totalFactor);
  }

  /// Computes the bonus cash granted by tapping "Work Hard":
  /// TapBonus = max(1.0, totalIncomeRate * 0.25 * tapMultiplier)
  static BigNumber calculateTapBonus({
    required BigNumber totalIncomeRate,
    double tapMultiplier = 1.0,
  }) {
    final bonus = totalIncomeRate.multiplyByDouble(0.25 * tapMultiplier);
    if (bonus < BigNumber.one) {
      return BigNumber.one;
    }
    return bonus;
  }
}
