import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:idle_office_tycoon/application/providers/game_state_provider.dart';
import 'package:idle_office_tycoon/domain/models/achievement.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/game_state.dart';
import 'package:idle_office_tycoon/domain/models/office_event.dart';
import 'package:idle_office_tycoon/domain/services/achievement_service.dart';
import 'package:idle_office_tycoon/domain/services/daily_reward_service.dart';
import 'package:idle_office_tycoon/domain/services/event_scheduler.dart';

/// Data-driven achievement catalogue (FR-041) loaded once from JSON.
final achievementConfigsProvider =
    FutureProvider<List<AchievementConfig>>((ref) async {
  final ds = ref.watch(balanceLocalDataSourceProvider);
  return await ds.loadAchievements();
});

/// Data-driven corporate-event catalogue (FR-042) loaded once from JSON.
final eventConfigsProvider =
    FutureProvider<List<OfficeEventConfig>>((ref) async {
  final ds = ref.watch(balanceLocalDataSourceProvider);
  return await ds.loadEvents();
});

/// Immutable view of everything the engagement layer pushes to the UI.
class EngagementState {
  /// Achievements unlocked this session that still need a celebratory banner.
  final List<AchievementConfig> unlockQueue;

  /// The corporate event currently awaiting a player decision, if any.
  final OfficeEventConfig? pendingEvent;

  /// The last event outcome, shown as a short toast before it clears itself.
  final EventResolution? lastEventOutcome;

  const EngagementState({
    this.unlockQueue = const [],
    this.pendingEvent,
    this.lastEventOutcome,
  });

  EngagementState copyWith({
    List<AchievementConfig>? unlockQueue,
    OfficeEventConfig? pendingEvent,
    bool clearEvent = false,
    EventResolution? lastEventOutcome,
    bool clearOutcome = false,
  }) {
    return EngagementState(
      unlockQueue: unlockQueue ?? this.unlockQueue,
      pendingEvent: clearEvent ? null : (pendingEvent ?? this.pendingEvent),
      lastEventOutcome:
          clearOutcome ? null : (lastEventOutcome ?? this.lastEventOutcome),
    );
  }
}

/// Application-service controller for the retention loop (User Story 5).
///
/// It owns no economy truth of its own: it reacts to [GameState] mutations,
/// delegates the pure decisions to [AchievementManager] / [DailyRewardService] /
/// [EventScheduler], and applies the resulting gem/cash grants back through the
/// [GameStateNotifier]. All sources of time and randomness are injectable so it
/// runs deterministically under test.
class EngagementController extends StateNotifier<EngagementState> {
  EngagementController(
    this._ref, {
    Random? rng,
    DateTime Function()? clock,
    Duration eventRollInterval = const Duration(minutes: 1),
  })  : _rng = rng ?? Random(),
        _clock = clock ?? (() => DateTime.now().toUtc()),
        _eventRollInterval = eventRollInterval,
        super(const EngagementState()) {
    // Re-evaluate achievements whenever any observable game fact changes.
    _gameListener = _ref.listen<GameState>(gameStateProvider, (_, __) {
      evaluateAchievements();
    });
    _startEventRolls();
  }

  final Ref _ref;
  final Random _rng;
  final DateTime Function() _clock;
  final Duration _eventRollInterval;
  late final ProviderSubscription<GameState> _gameListener;
  Timer? _eventTimer;

  GameStateNotifier get _game => _ref.read(gameStateProvider.notifier);

  /// Re-entrancy guard: our own grants/cash mutations synchronously notify the
  /// [gameStateProvider] listener installed in the constructor, which would
  /// otherwise re-enter evaluation and recurse until the stack overflows.
  bool _evaluating = false;

  // --- Achievements (FR-041) ----------------------------------------------

  /// Evaluates the live snapshot against the catalogue, credits the Gems for
  /// every newly-satisfied achievement, records it, and queues it for a banner.
  /// Idempotent: already-unlocked ids are skipped, so re-running is cheap.
  void evaluateAchievements() {
    if (_evaluating) return; // ignore re-entrant notifications from our grants
    final configs = _ref.read(achievementConfigsProvider).value;
    if (configs == null || configs.isEmpty) return;

    final manager = AchievementManager(configs);
    final fresh = manager.newlyUnlocked(
      snapshot: _game.buildAchievementSnapshot(),
      alreadyUnlocked: _ref.read(gameStateProvider).unlockedAchievementIds,
    );
    if (fresh.isEmpty) return;

    _evaluating = true;
    try {
      // Record ownership FIRST so any nested evaluation sees them satisfied and
      // returns without granting twice.
      _game.markAchievementsUnlocked(fresh.map((a) => a.id));
      for (final a in fresh) {
        _game.grantGems(a.gemReward);
      }
      state = state.copyWith(unlockQueue: [...state.unlockQueue, ...fresh]);
    } finally {
      _evaluating = false;
    }
  }

  /// Removes the front achievement from the celebratory queue (banner dismissed).
  void acknowledgeNextAchievement() {
    if (state.unlockQueue.isEmpty) return;
    state = state.copyWith(
      unlockQueue: state.unlockQueue.sublist(1),
    );
  }

  // --- Daily login reward (FR-040) ----------------------------------------

  /// The 1-based streak day that is claimable right now, or `null` when the
  /// player already claimed today (or the clock moved backwards).
  int? get claimableDayIndex {
    final game = _ref.read(gameStateProvider);
    return DailyRewardService.claimDayIndex(
      lastClaimedDayKey: game.lastClaimedDayUtc,
      currentStreak: game.currentStreakDays,
      todayUtc: _clock(),
    );
  }

  bool get dailyRewardAvailable => claimableDayIndex != null;

  /// Claims today's streak reward, granting the progressive Gems. Returns the
  /// gems awarded, or `null` when nothing is due (already claimed today).
  int? claimDailyReward() {
    final dayIndex = claimableDayIndex;
    if (dayIndex == null) return null;

    final gems = DailyRewardService.rewardForDay(dayIndex);
    final today = _clock();
    _game.claimDailyReward(
      dayIndex: dayIndex,
      dayKey: DailyRewardService.dayKey(today),
    );
    _game.grantGems(gems);
    // Streak grew: re-check achievements (e.g. 3/7-day streak badges).
    evaluateAchievements();
    return gems;
  }

  // --- Corporate events (FR-042) ------------------------------------------

  void _startEventRolls() {
    _eventTimer?.cancel();
    _eventTimer = Timer.periodic(_eventRollInterval, (_) => rollForEvent());
  }

  /// One scheduler roll: fires an eligible event with the configured cadence.
  /// Kept public so tests can drive it directly without waiting on a timer.
  void rollForEvent() {
    final events = _ref.read(eventConfigsProvider).value;
    if (events == null || events.isEmpty) return;
    if (state.pendingEvent != null) return; // never stack modals

    const scheduler = EventScheduler();
    if (!scheduler.shouldTrigger(rng: _rng)) return;

    final picked = scheduler.pickEvent(
      events: events,
      ipoCount: _ref.read(gameStateProvider).totalPrestiges,
      rng: _rng,
    );
    if (picked == null) return;
    state = state.copyWith(pendingEvent: picked);
  }

  /// True when the player can pay [choice]'s gem entry fee right now.
  bool canAfford(EventChoice choice) =>
      EventScheduler.canAfford(choice, _ref.read(gameStateProvider).gems);

  /// Applies the player's decision: pays any entry fee, resolves the branch
  /// through the pure scheduler, credits cash/gems, and clears the modal.
  /// Returns the outcome for the caller to present, or `null` if the fee is
  /// unaffordable (the modal stays open so the player can pick otherwise).
  EventResolution? chooseEventOption(EventChoice choice) {
    final event = state.pendingEvent;
    if (event == null) return null;

    if (!canAfford(choice)) return null;
    _game.spendGems(choice.gemCost);

    final resolution = EventScheduler.resolve(choice: choice, rng: _rng);
    if (resolution.cashDelta > BigNumber.zero) {
      _game.grantCash(resolution.cashDelta);
    }
    if (resolution.gemDelta > 0) _game.grantGems(resolution.gemDelta);

    state = state.copyWith(
      clearEvent: true,
      lastEventOutcome: resolution,
    );
    evaluateAchievements();
    return resolution;
  }

  /// Dismisses a pending event without any reward (player walked away).
  void dismissEvent() => state = state.copyWith(clearEvent: true);

  /// Clears the transient outcome toast after it has been shown.
  void clearOutcome() => state = state.copyWith(clearOutcome: true);

  @override
  void dispose() {
    _eventTimer?.cancel();
    _gameListener.close();
    super.dispose();
  }
}

final engagementControllerProvider =
    StateNotifierProvider<EngagementController, EngagementState>((ref) {
  return EngagementController(ref);
});

/// Flat read-only list of achievements a showcase screen can render, joining the
/// catalogue to the set of ids the player has actually unlocked.
class AchievementProgress {
  final List<AchievementConfig> catalogue;
  final Set<String> unlockedIds;
  int get total => catalogue.length;
  int get unlockedCount =>
      catalogue.where((a) => unlockedIds.contains(a.id)).length;

  const AchievementProgress({
    required this.catalogue,
    required this.unlockedIds,
  });

  bool isUnlocked(AchievementConfig a) => unlockedIds.contains(a.id);
}

final achievementProgressProvider = Provider<AchievementProgress>((ref) {
  final catalogue = ref.watch(achievementConfigsProvider).value ?? const [];
  final unlocked = ref.watch(
    gameStateProvider.select((s) => s.unlockedAchievementIds),
  );
  return AchievementProgress(catalogue: catalogue, unlockedIds: unlocked);
});
