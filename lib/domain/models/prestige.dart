import 'package:idle_office_tycoon/domain/models/big_number.dart';

/// Immutable snapshot of the persistent (soft-reset-surviving) prestige
/// progress for User Story 4 — the IPO & Shareholder engine.
///
/// This mirrors `data-model.md §1.4`. It is a pure value object: it never
/// mutates and carries zero Flutter/IO dependencies so it round-trips cleanly
/// through the save file and drives headless economy tests.
///
/// Key distinction:
///  * [currentShares] are the *spendable* shares — each unspent share grants a
///    permanent income boost, so buying a Shareholder perk lowers this value.
///  * [totalSharesEarnedAllTime] is the *lifetime* count ever issued by IPOs.
///    The pending-share formula subtracts it so a run only rewards the growth
///    achieved since the last offering (prevents double-claiming).
class PrestigeState {
  final BigNumber careerLifetimeCash;
  final int currentShares;
  final int totalSharesEarnedAllTime;
  final int totalIpoCount;
  final Set<String> unlockedPerkIds;

  const PrestigeState({
    required this.careerLifetimeCash,
    this.currentShares = 0,
    this.totalSharesEarnedAllTime = 0,
    this.totalIpoCount = 0,
    this.unlockedPerkIds = const {},
  });

  factory PrestigeState.initial() => PrestigeState(
        careerLifetimeCash: BigNumber.fromDouble(0.0),
      );

  /// Permanent revenue multiplier from unspent shares.
  /// Defaults to the design +2%/share; the provider passes the data-driven
  /// `formula.bonusPerShare` when a balance config is available.
  double passiveMultiplier({double bonusPerShare = 0.02}) =>
      1.0 + (currentShares * bonusPerShare);

  bool hasPerk(String perkId) => unlockedPerkIds.contains(perkId);

  PrestigeState copyWith({
    BigNumber? careerLifetimeCash,
    int? currentShares,
    int? totalSharesEarnedAllTime,
    int? totalIpoCount,
    Set<String>? unlockedPerkIds,
  }) {
    return PrestigeState(
      careerLifetimeCash: careerLifetimeCash ?? this.careerLifetimeCash,
      currentShares: currentShares ?? this.currentShares,
      totalSharesEarnedAllTime:
          totalSharesEarnedAllTime ?? this.totalSharesEarnedAllTime,
      totalIpoCount: totalIpoCount ?? this.totalIpoCount,
      unlockedPerkIds: unlockedPerkIds ?? this.unlockedPerkIds,
    );
  }

  factory PrestigeState.fromJson(Map<String, dynamic> json) {
    return PrestigeState(
      careerLifetimeCash:
          BigNumber.fromString(json['careerLifetimeCash'] as String? ?? '0'),
      currentShares: (json['currentShares'] as int?) ?? 0,
      totalSharesEarnedAllTime:
          (json['totalSharesEarnedAllTime'] as int?) ?? 0,
      totalIpoCount: (json['totalIpoCount'] as int?) ?? 0,
      unlockedPerkIds: ((json['unlockedPerkIds'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toSet(),
    );
  }

  Map<String, dynamic> toJson() => {
    'careerLifetimeCash': careerLifetimeCash.toJson(),
    'currentShares': currentShares,
    'totalSharesEarnedAllTime': totalSharesEarnedAllTime,
    'totalIpoCount': totalIpoCount,
    'unlockedPerkIds': unlockedPerkIds.toList(),
  };
}
