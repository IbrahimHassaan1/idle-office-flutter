import 'package:idle_office_tycoon/domain/models/big_number.dart';

/// The measurable fact an achievement condition is evaluated against.
/// Everything except [incomeRatePerSecond] is read straight from the persisted
/// career aggregate; the income-rate hook is injected by the evaluator because
/// live rate is a computed (not stored) value.
enum AchievementConditionType {
  careerCash,
  incomeRatePerSecond,
  managersHired,
  departmentsUnlocked,
  maxDepartmentLevel,
  totalTaps,
  ipoCount,
  sharesHeld,
  streakDays,
  gemsHeld,
}

class AchievementCondition {
  final AchievementConditionType type;
  final BigNumber target;

  const AchievementCondition({
    required this.type,
    required this.target,
  });

  factory AchievementCondition.fromJson(Map<String, dynamic> json) {
    return AchievementCondition(
      type: AchievementConditionType.values.byName(json['type'] as String),
      target: BigNumber.fromString(json['target'] as String? ?? '0'),
    );
  }
}

/// Data-driven achievement definition parsed from `assets/data/achievements.json`
/// (FR-041: 30+ launch achievements awarding Gems).
class AchievementConfig {
  final String id;
  final String title;
  final String description;
  final int gemReward;
  final AchievementCondition condition;

  const AchievementConfig({
    required this.id,
    required this.title,
    required this.description,
    required this.gemReward,
    required this.condition,
  });

  factory AchievementConfig.fromJson(Map<String, dynamic> json) {
    return AchievementConfig(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      gemReward: (json['gemReward'] as num).toInt(),
      condition:
          AchievementCondition.fromJson(json['condition'] as Map<String, dynamic>),
    );
  }
}

/// The complete set of observable facts an achievement is evaluated against —
/// a flat projection of the live game state (Constitution: domain stays pure).
class AchievementSnapshot {
  final BigNumber careerLifetimeCash;
  final BigNumber incomeRatePerSecond;
  final int managersHired;
  final int departmentsUnlocked;
  final int maxDepartmentLevel;
  final int totalTaps;
  final int ipoCount;
  final int sharesHeld;
  final int streakDays;
  final int gems;

  const AchievementSnapshot({
    required this.careerLifetimeCash,
    required this.incomeRatePerSecond,
    required this.managersHired,
    required this.departmentsUnlocked,
    required this.maxDepartmentLevel,
    required this.totalTaps,
    required this.ipoCount,
    required this.sharesHeld,
    required this.streakDays,
    required this.gems,
  });

  BigNumber valueFor(AchievementConditionType type) {
    switch (type) {
      case AchievementConditionType.careerCash:
        return careerLifetimeCash;
      case AchievementConditionType.incomeRatePerSecond:
        return incomeRatePerSecond;
      case AchievementConditionType.managersHired:
        return BigNumber.fromInt(managersHired);
      case AchievementConditionType.departmentsUnlocked:
        return BigNumber.fromInt(departmentsUnlocked);
      case AchievementConditionType.maxDepartmentLevel:
        return BigNumber.fromInt(maxDepartmentLevel);
      case AchievementConditionType.totalTaps:
        return BigNumber.fromInt(totalTaps);
      case AchievementConditionType.ipoCount:
        return BigNumber.fromInt(ipoCount);
      case AchievementConditionType.sharesHeld:
        return BigNumber.fromInt(sharesHeld);
      case AchievementConditionType.streakDays:
        return BigNumber.fromInt(streakDays);
      case AchievementConditionType.gemsHeld:
        return BigNumber.fromInt(gems);
    }
  }
}
