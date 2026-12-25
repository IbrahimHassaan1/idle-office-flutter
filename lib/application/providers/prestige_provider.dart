import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:idle_office_tycoon/application/providers/game_state_provider.dart';
import 'package:idle_office_tycoon/domain/models/prestige.dart';
import 'package:idle_office_tycoon/domain/models/prestige_config.dart';
import 'package:idle_office_tycoon/domain/services/prestige_calculator.dart';

/// Loads the data-driven IPO valuation formula + Shareholder perk tree from
/// `assets/data/prestige.json` (Constitution Principle I: balance lives in JSON).
final prestigeConfigProvider = FutureProvider<PrestigeConfig>((ref) async {
  final ds = ref.watch(balanceLocalDataSourceProvider);
  return await ds.loadPrestigeConfig();
});

/// A pure, view-friendly projection of the current IPO opportunity shown in the
/// confirmation modal: pending payout plus the before/after permanent multiplier.
class IpoPreview {
  final int pendingShares;
  final double currentMultiplier;
  final double nextMultiplier;
  final bool canIpo;

  const IpoPreview({
    required this.pendingShares,
    required this.currentMultiplier,
    required this.nextMultiplier,
    required this.canIpo,
  });

  static const IpoPreview unavailable = IpoPreview(
    pendingShares: 0,
    currentMultiplier: 1.0,
    nextMultiplier: 1.0,
    canIpo: false,
  );
}

/// Reactive IPO preview derived from the live [GameState] and balance config.
/// Recomputes automatically as career cash grows, driving the "IPO ready" HUD.
final ipoPreviewProvider = Provider<IpoPreview>((ref) {
  final gameState = ref.watch(gameStateProvider);
  final config = ref.watch(prestigeConfigProvider).value;
  if (config == null) return IpoPreview.unavailable;

  final bonusPerShare = config.formula.bonusPerShare;
  final pending = PrestigeCalculator.computePendingShares(
    careerLifetimeCash: gameState.careerLifetimeCash,
    totalSharesEarnedAllTime: gameState.totalSharesEarnedAllTime,
    formula: config.formula,
  );

  return IpoPreview(
    pendingShares: pending,
    currentMultiplier:
        PrestigeCalculator.multiplierFor(shares: gameState.shares, bonusPerShare: bonusPerShare),
    nextMultiplier: PrestigeCalculator.multiplierFor(
      shares: gameState.shares + pending,
      bonusPerShare: bonusPerShare,
    ),
    canIpo: pending > 0,
  );
});

/// Application-service controller for the prestige loop (User Story 4).
///
/// The authoritative soft-reset & perk mutations live on [GameStateNotifier]
/// (they touch cash/departments); this controller owns the isolated
/// [PrestigeState] slice for the Shareholder Boardroom UI and simply delegates,
/// then re-snapshots so the tree reflects the new spendable Shares.
class PrestigeController extends StateNotifier<PrestigeState> {
  PrestigeController(this._ref)
      : super(_ref.read(gameStateProvider).toPrestigeState());

  final Ref _ref;

  /// Executes the IPO, returning the Shares issued (0 when not yet eligible).
  int confirmIpo() {
    final gained = _ref.read(gameStateProvider.notifier).executeIpo();
    state = _ref.read(gameStateProvider).toPrestigeState();
    return gained;
  }

  /// Purchases a permanent Shareholder perk with unspent Shares.
  bool buyPerk(String perkId) {
    final ok = _ref.read(gameStateProvider.notifier).purchasePerk(perkId);
    if (ok) state = _ref.read(gameStateProvider).toPrestigeState();
    return ok;
  }

  /// Convenience lookup of a perk definition by id for the tree UI.
  ShareholderPerkConfig? perkById(String perkId) {
    final config = _ref.read(prestigeConfigProvider).value;
    if (config == null) return null;
    for (final p in config.perks) {
      if (p.id == perkId) return p;
    }
    return null;
  }
}

final prestigeControllerProvider =
    StateNotifierProvider<PrestigeController, PrestigeState>((ref) {
  return PrestigeController(ref);
});
