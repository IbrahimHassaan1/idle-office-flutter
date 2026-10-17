// Pure Domain Interface: Economy Calculation Service

abstract class IEconomyCalculator {
  /// Computes the exact cash generated per second by a specific department
  BigNumber calculateDepartmentIncomeRate({
    required DepartmentConfig config,
    required DepartmentState state,
    required List<UpgradeConfig> activeUpgrades,
    required double globalPrestigeMultiplier,
    required double activeAdBoostMultiplier,
  });

  /// Computes the total aggregate income per second across all unlocked departments
  BigNumber calculateTotalIncomeRate({
    required List<DepartmentConfig> configs,
    required List<DepartmentState> states,
    required List<UpgradeConfig> activeUpgrades,
    required double globalPrestigeMultiplier,
    required double activeAdBoostMultiplier,
  });

  /// Computes the single-level upgrade cost for a department
  BigNumber calculateSingleUpgradeCost({
    required DepartmentConfig config,
    required int currentLevel,
  });

  /// Computes bulk upgrade cost analytically for [count] levels
  BigNumber calculateBulkUpgradeCost({
    required DepartmentConfig config,
    required int currentLevel,
    required int count,
  });

  /// Computes the maximum affordable levels and the total cost given available [cash]
  AffordableUpgradeResult calculateMaxAffordableUpgrades({
    required DepartmentConfig config,
    required int currentLevel,
    required BigNumber availableCash,
  });

  /// Calculates offline earnings given passive rate and elapsed duration, applying caps
  OfflineEarningsSummary calculateOfflineEarnings({
    required BigNumber incomeRatePerSecond,
    required Duration elapsed,
    required Duration offlineCap,
    required double adMultiplier,
  });

  /// Calculates pending IPO shares based on career lifetime cash
  int calculatePendingIpoShares({
    required BigNumber careerLifetimeCash,
    required int totalSharesEarnedAllTime,
  });
}

class AffordableUpgradeResult {
  final int count;
  final BigNumber totalCost;

  const AffordableUpgradeResult({required this.count, required this.totalCost});
}
