import 'package:idle_office_tycoon/domain/models/big_number.dart';

class MilestoneConfig {
  final int level;
  final double multiplier;

  const MilestoneConfig({
    required this.level,
    required this.multiplier,
  });

  factory MilestoneConfig.fromJson(Map<String, dynamic> json) {
    return MilestoneConfig(
      level: json['level'] as int,
      multiplier: (json['multiplier'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'level': level,
    'multiplier': multiplier,
  };
}

class DepartmentConfig {
  final String id;
  final String displayName;
  final BigNumber baseCost;
  final double costGrowthRate;
  final BigNumber baseIncomePerSecond;
  final BigNumber managerHireCost;
  final String managerName;
  final List<MilestoneConfig> milestones;

  const DepartmentConfig({
    required this.id,
    required this.displayName,
    required this.baseCost,
    required this.costGrowthRate,
    required this.baseIncomePerSecond,
    required this.managerHireCost,
    required this.managerName,
    required this.milestones,
  });

  factory DepartmentConfig.fromJson(Map<String, dynamic> json) {
    return DepartmentConfig(
      id: json['id'] as String,
      displayName: json['displayName'] as String,
      baseCost: BigNumber.fromString(json['baseCost'] as String),
      costGrowthRate: (json['costGrowthRate'] as num).toDouble(),
      baseIncomePerSecond: BigNumber.fromString(json['baseIncomePerSecond'] as String),
      managerHireCost: BigNumber.fromString(json['managerHireCost'] as String),
      managerName: json['managerName'] as String,
      milestones: (json['milestones'] as List<dynamic>)
          .map((m) => MilestoneConfig.fromJson(m as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'displayName': displayName,
    'baseCost': baseCost.toJson(),
    'costGrowthRate': costGrowthRate,
    'baseIncomePerSecond': baseIncomePerSecond.toJson(),
    'managerHireCost': managerHireCost.toJson(),
    'managerName': managerName,
    'milestones': milestones.map((m) => m.toJson()).toList(),
  };
}
