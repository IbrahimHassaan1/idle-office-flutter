import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/department.dart';
import 'package:idle_office_tycoon/domain/models/prestige.dart';

class GameState {
  final BigNumber cash;
  final int gems;
  final Map<String, DepartmentState> departments;
  final Set<String> unlockedUpgradeIds;
  final BigNumber careerLifetimeCash;
  final int shares;
  final int totalSharesEarnedAllTime;
  final int totalPrestiges;
  final Set<String> unlockedPerkIds;
  final int bulkBuyMode; // 1, 10, 100, -1 (for Max)

  // --- Engagement (User Story 5) -------------------------------------------
  // Career-level facts that survive IPO resets, unlike cash/departments.
  final int totalTaps;
  final String? lastClaimedDayUtc; // "yyyy-MM-dd" daily-streak anchor
  final int currentStreakDays; // 0..7 cycle position
  final Set<String> unlockedAchievementIds;
  final Set<String> acknowledgedAchievementIds; // banner queue

  // --- Monetization (User Story 6) -------------------------------------------
  final int boostRemainingSeconds; // "Coffee Frenzy" stack 0..7200
  final bool isVipPurchased; // permanent ad-removal + 10% speed

  const GameState({
    required this.cash,
    required this.gems,
    required this.departments,
    required this.unlockedUpgradeIds,
    required this.careerLifetimeCash,
    required this.shares,
    required this.totalSharesEarnedAllTime,
    required this.totalPrestiges,
    required this.unlockedPerkIds,
    this.bulkBuyMode = 1,
    this.totalTaps = 0,
    this.lastClaimedDayUtc,
    this.currentStreakDays = 0,
    this.unlockedAchievementIds = const {},
    this.acknowledgedAchievementIds = const {},
    this.boostRemainingSeconds = 0,
    this.isVipPurchased = false,
  });

  factory GameState.initial() {
    return GameState(
      cash: BigNumber.fromDouble(0.0),
      gems: 0,
      departments: {
        'reception': const DepartmentState(
          id: 'reception',
          level: 1,
          isUnlocked: true,
          hasManager: false,
        ),
      },
      unlockedUpgradeIds: const {},
      careerLifetimeCash: BigNumber.fromDouble(0.0),
      shares: 0,
      totalSharesEarnedAllTime: 0,
      totalPrestiges: 0,
      unlockedPerkIds: const {},
      bulkBuyMode: 1,
    );
  }

  GameState copyWith({
    BigNumber? cash,
    int? gems,
    Map<String, DepartmentState>? departments,
    Set<String>? unlockedUpgradeIds,
    BigNumber? careerLifetimeCash,
    int? shares,
    int? totalSharesEarnedAllTime,
    int? totalPrestiges,
    Set<String>? unlockedPerkIds,
    int? bulkBuyMode,
    int? totalTaps,
    String? lastClaimedDayUtc,
    int? currentStreakDays,
    Set<String>? unlockedAchievementIds,
    Set<String>? acknowledgedAchievementIds,
    int? boostRemainingSeconds,
    bool? isVipPurchased,
  }) {
    return GameState(
      cash: cash ?? this.cash,
      gems: gems ?? this.gems,
      departments: departments ?? this.departments,
      unlockedUpgradeIds: unlockedUpgradeIds ?? this.unlockedUpgradeIds,
      careerLifetimeCash: careerLifetimeCash ?? this.careerLifetimeCash,
      shares: shares ?? this.shares,
      totalSharesEarnedAllTime:
          totalSharesEarnedAllTime ?? this.totalSharesEarnedAllTime,
      totalPrestiges: totalPrestiges ?? this.totalPrestiges,
      unlockedPerkIds: unlockedPerkIds ?? this.unlockedPerkIds,
      bulkBuyMode: bulkBuyMode ?? this.bulkBuyMode,
      totalTaps: totalTaps ?? this.totalTaps,
      lastClaimedDayUtc: lastClaimedDayUtc ?? this.lastClaimedDayUtc,
      currentStreakDays: currentStreakDays ?? this.currentStreakDays,
      unlockedAchievementIds:
          unlockedAchievementIds ?? this.unlockedAchievementIds,
      acknowledgedAchievementIds:
          acknowledgedAchievementIds ?? this.acknowledgedAchievementIds,
      boostRemainingSeconds: boostRemainingSeconds ?? this.boostRemainingSeconds,
      isVipPurchased: isVipPurchased ?? this.isVipPurchased,
    );
  }

  /// Projects the prestige-relevant slice of the aggregate into a standalone
  /// [PrestigeState] value object (data-model §1.4) for the IPO engine & UI.
  PrestigeState toPrestigeState() => PrestigeState(
        careerLifetimeCash: careerLifetimeCash,
        currentShares: shares,
        totalSharesEarnedAllTime: totalSharesEarnedAllTime,
        totalIpoCount: totalPrestiges,
        unlockedPerkIds: unlockedPerkIds,
      );

  factory GameState.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> deptMapRaw = json['departments'] is List
        ? {
            for (var item in (json['departments'] as List))
              (item as Map)['id'].toString(): item
          }
        : ((json['departments'] as Map?)?.cast<String, dynamic>() ?? {});

    final Map<String, DepartmentState> depts = deptMapRaw.map(
      (k, v) => MapEntry(k, DepartmentState.fromJson(Map<String, dynamic>.from(v as Map))),
    );

    return GameState(
      cash: BigNumber.fromString(json['cash'] as String? ?? '0'),
      gems: (json['gems'] as int?) ?? 0,
      departments: depts,
      unlockedUpgradeIds: ((json['unlockedUpgradeIds'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toSet(),
      careerLifetimeCash: BigNumber.fromString(json['careerLifetimeCash'] as String? ?? '0'),
      shares: (json['shares'] as int?) ?? 0,
      totalSharesEarnedAllTime: (json['totalSharesEarnedAllTime'] as int?) ?? 0,
      totalPrestiges: (json['totalPrestiges'] as int?) ?? 0,
      unlockedPerkIds: ((json['unlockedPerkIds'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toSet(),
      bulkBuyMode: (json['bulkBuyMode'] as int?) ?? 1,
      totalTaps: (json['totalTaps'] as int?) ?? 0,
      lastClaimedDayUtc: json['lastClaimedDayUtc'] as String?,
      currentStreakDays: (json['currentStreakDays'] as int?) ?? 0,
      unlockedAchievementIds: ((json['unlockedAchievementIds'] as List<dynamic>?) ??
              [])
          .map((e) => e.toString())
          .toSet(),
      acknowledgedAchievementIds: ((json['acknowledgedAchievementIds']
                  as List<dynamic>?) ??
              [])
          .map((e) => e.toString())
          .toSet(),
      boostRemainingSeconds: (json['boostRemainingSeconds'] as int?) ?? 0,
      isVipPurchased: (json['isVipPurchased'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'cash': cash.toJson(),
    'gems': gems,
    'departments': departments.map((k, v) => MapEntry(k, v.toJson())),
    'unlockedUpgradeIds': unlockedUpgradeIds.toList(),
    'careerLifetimeCash': careerLifetimeCash.toJson(),
    'shares': shares,
    'totalSharesEarnedAllTime': totalSharesEarnedAllTime,
    'totalPrestiges': totalPrestiges,
    'unlockedPerkIds': unlockedPerkIds.toList(),
    'bulkBuyMode': bulkBuyMode,
    'totalTaps': totalTaps,
    'lastClaimedDayUtc': lastClaimedDayUtc,
    'currentStreakDays': currentStreakDays,
    'unlockedAchievementIds': unlockedAchievementIds.toList(),
    'acknowledgedAchievementIds': acknowledgedAchievementIds.toList(),
    'boostRemainingSeconds': boostRemainingSeconds,
    'isVipPurchased': isVipPurchased,
  };
}
