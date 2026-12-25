import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:idle_office_tycoon/application/providers/game_state_provider.dart';
import 'package:idle_office_tycoon/application/services/ad_service.dart';
import 'package:idle_office_tycoon/domain/models/boost_timer.dart';

/// Riverpod binding for the ad service. Production overrides this with the
/// real `google_mobile_ads` wrapper; tests and default offline mode use
/// [MockAdService].
final adServiceProvider = Provider<IAdService>((_) => defaultAdService);

/// Immutable view exposed to the UI for the boost timer indicator.
class BoostState {
  final BoostTimer timer;
  final bool isAdShowing;

  const BoostState({
    this.timer = BoostTimer.idle,
    this.isAdShowing = false,
  });

  bool get isActive => timer.isActive;
  double get multiplier => timer.incomeMultiplier;
  String get label => timer.remainingLabel;

  BoostState copyWith({BoostTimer? timer, bool? isAdShowing}) => BoostState(
        timer: timer ?? this.timer,
        isAdShowing: isAdShowing ?? this.isAdShowing,
      );
}

/// Application-service controller for the "Coffee Frenzy" temporary income
/// booster (User Story 6, spec scenario 2).
///
/// Activation is 100% opt-in: the player taps "Watch Ad for 2x Boost", the
/// rewarded video plays, and on [AdResult.earned] the 20-minute 2x window is
/// stacked. The multiplier is derived live from [GameState.boostRemainingSeconds]
/// which the tick loop drains — no periodic timer in this controller.
class BoostController extends StateNotifier<BoostState> {
  BoostController(this._ref)
      : super(BoostState(
          timer: BoostTimer(
            remainingSeconds: _ref.read(gameStateProvider).boostRemainingSeconds,
          ),
        ));

  final Ref _ref;

  /// Synchronises the exposed [BoostTimer] from the authoritative game-state
  /// field. Called after external state changes (e.g. IPO reset).
  void refresh() {
    final seconds = _ref.read(gameStateProvider).boostRemainingSeconds;
    state = state.copyWith(timer: BoostTimer(remainingSeconds: seconds));
  }

  /// Requests a rewarded ad and, on completion, stacks one 20-minute 2x boost.
  /// Returns true when the reward was earned; false on skip/failure.
  /// Sets [isAdShowing] while the ad plays so the UI can show a spinner.
  Future<bool> activateViaAd() async {
    state = state.copyWith(isAdShowing: true);
    try {
      final adService = _ref.read(adServiceProvider);
      final result = await adService.showRewarded(placementId: 'boost_frenzy');

      if (result == AdResult.earned) {
        _ref.read(gameStateProvider.notifier).activateBoost();
        refresh();
        return true;
      }
      return false;
    } finally {
      state = state.copyWith(isAdShowing: false);
    }
  }
}

final boostControllerProvider =
    StateNotifierProvider<BoostController, BoostState>((ref) {
  return BoostController(ref);
});
