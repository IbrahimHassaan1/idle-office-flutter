import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/application/providers/engagement_provider.dart';
import 'package:idle_office_tycoon/application/providers/game_state_provider.dart';
import 'package:idle_office_tycoon/domain/models/achievement.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/department.dart';
import 'package:idle_office_tycoon/domain/models/department_config.dart';
import 'package:idle_office_tycoon/domain/models/game_state.dart';
import 'package:idle_office_tycoon/domain/models/office_event.dart';

/// Deterministic RNG: every draw is zero, so event triggers and weighted picks
/// are fully predictable (roll `0.0` always fires and selects the first entry).
class _ZeroRng implements Random {
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0.0;
  @override
  int nextInt(int max) => 0;
}

void main() {
  final configs = [
    DepartmentConfig(
      id: 'reception',
      displayName: 'Reception',
      baseCost: BigNumber.fromDouble(10),
      costGrowthRate: 1.07,
      baseIncomePerSecond: BigNumber.fromDouble(10),
      managerHireCost: BigNumber.fromDouble(1000),
      managerName: 'Pat',
      milestones: const [],
    ),
  ];

  final catalogue = [
    AchievementConfig(
      id: 'first_paycheck',
      title: 'First Paycheck',
      description: 'Earn \$1,000 lifetime.',
      gemReward: 5,
      condition: AchievementCondition(
        type: AchievementConditionType.careerCash,
        target: BigNumber.fromString('1.0e3'),
      ),
    ),
  ];

  final events = [
    OfficeEventConfig(
      id: 'coffee_run',
      title: 'Coffee Run',
      description: 'A latte hit the server.',
      choices: [
        const EventChoice(
          label: 'Order gear',
          flavor: 'Safe',
          gemCost: 0,
          isRisky: false,
          outcomes: [
            EventOutcome(
              label: 'Back online',
              weight: 100,
              gemDelta: 3,
              cashDelta: BigNumber.zero,
            ),
          ],
        ),
        EventChoice(
          label: 'Reprogram AI',
          flavor: 'Risky',
          gemCost: 20,
          isRisky: true,
          outcomes: [
            EventOutcome(
              label: 'Espresso surge',
              weight: 50,
              gemDelta: 0,
              cashDelta: BigNumber.fromString('1.0e4'),
            ),
          ],
        ),
      ],
    ),
  ];

  GameState seed({
    int gems = 0,
    String? lastClaim,
    int streak = 0,
    int taps = 0,
    Set<String> unlockedAch = const {},
  }) {
    return GameState(
      cash: BigNumber.fromDouble(1000),
      gems: gems,
      departments: {
        'reception': const DepartmentState(
          id: 'reception',
          level: 3,
          isUnlocked: true,
          hasManager: true,
        ),
      },
      unlockedUpgradeIds: const {},
      careerLifetimeCash: BigNumber.fromDouble(1e7),
      shares: 0,
      totalSharesEarnedAllTime: 0,
      totalPrestiges: 0,
      unlockedPerkIds: const {},
      lastClaimedDayUtc: lastClaim,
      currentStreakDays: streak,
      totalTaps: taps,
      unlockedAchievementIds: unlockedAch,
    );
  }

  Future<ProviderContainer> buildContainer(
    GameState initial, {
    Random? rng,
    DateTime Function()? clock,
  }) async {
    final container = ProviderContainer(overrides: [
      departmentConfigsProvider.overrideWith((ref) => Future.value(configs)),
      achievementConfigsProvider.overrideWith((ref) => Future.value(catalogue)),
      eventConfigsProvider.overrideWith((ref) => Future.value(events)),
      gameStateProvider.overrideWith(
        (ref) => GameStateNotifier(
          departmentConfigs: configs,
          initialState: initial,
        ),
      ),
      engagementControllerProvider.overrideWith(
        (ref) => EngagementController(
          ref,
          rng: rng ?? _ZeroRng(),
          clock: clock ?? (() => DateTime.utc(2026, 1, 1, 12)),
          eventRollInterval: const Duration(days: 365), // never auto-fires
        ),
      ),
    ]);
    addTearDown(container.dispose);
    // Materialise the async catalogues so `.value` reads are populated.
    await container.read(achievementConfigsProvider.future);
    await container.read(eventConfigsProvider.future);
    return container;
  }

  group('EngagementController — achievements (FR-041)', () {
    test('evaluateAchievements unlocks, grants gems and queues a banner', () async {
      final container = await buildContainer(seed());
      final controller = container.read(engagementControllerProvider.notifier);

      controller.evaluateAchievements();

      expect(container.read(gameStateProvider).unlockedAchievementIds,
          contains('first_paycheck'));
      expect(container.read(gameStateProvider).gems, equals(5));
      expect(container.read(engagementControllerProvider).unlockQueue.length,
          equals(1));
    });

    test('re-evaluation is idempotent (no double reward)', () async {
      final container = await buildContainer(seed());
      final controller = container.read(engagementControllerProvider.notifier);

      controller.evaluateAchievements();
      controller.acknowledgeNextAchievement();
      controller.evaluateAchievements();

      expect(container.read(gameStateProvider).gems, equals(5));
      expect(container.read(engagementControllerProvider).unlockQueue, isEmpty);
    });
  });

  group('EngagementController — daily reward (FR-040)', () {
    test('first claim pays day 1 and grants 5 gems', () async {
      // Pre-unlock the career-cash achievement so its reactive grant does not
      // contaminate the daily-reward gem assertion.
      final container = await buildContainer(
          seed(unlockedAch: const {'first_paycheck'}));
      final controller = container.read(engagementControllerProvider.notifier);

      expect(controller.claimableDayIndex, equals(1));
      final awarded = controller.claimDailyReward();

      expect(awarded, equals(5));
      expect(container.read(gameStateProvider).gems, equals(5));
      expect(container.read(gameStateProvider).lastClaimedDayUtc,
          equals('2026-01-01'));
    });

    test('second claim on the same day yields nothing due', () async {
      final container =
          await buildContainer(seed(lastClaim: '2026-01-01', streak: 1));
      final controller = container.read(engagementControllerProvider.notifier);

      expect(controller.claimableDayIndex, isNull);
      expect(controller.claimDailyReward(), isNull);
    });

    test('consecutive day advances the streak', () async {
      final container = await buildContainer(
        seed(lastClaim: '2025-12-31', streak: 1),
        clock: () => DateTime.utc(2026, 1, 1, 12),
      );
      final controller = container.read(engagementControllerProvider.notifier);

      expect(controller.claimableDayIndex, equals(2));
      expect(controller.claimDailyReward(), equals(10));
    });
  });

  group('EngagementController — events (FR-042)', () {
    test('rollForEvent selects the first eligible event', () async {
      final container = await buildContainer(seed());
      final controller = container.read(engagementControllerProvider.notifier);

      controller.rollForEvent();

      expect(container.read(engagementControllerProvider).pendingEvent?.id,
          equals('coffee_run'));
    });

    test('conservative choice grants its guaranteed outcome', () async {
      final container = await buildContainer(
          seed(gems: 10, unlockedAch: const {'first_paycheck'}));
      final controller = container.read(engagementControllerProvider.notifier);
      controller.rollForEvent();

      final safe = events.first.choices.first;
      final res = controller.chooseEventOption(safe);

      expect(res?.wasGain, isTrue);
      expect(container.read(gameStateProvider).gems, equals(13)); // 10 + 3
      expect(container.read(engagementControllerProvider).pendingEvent, isNull);
    });

    test('risky choice deducts the fee and rolls a cash win', () async {
      final container = await buildContainer(
          seed(gems: 50, unlockedAch: const {'first_paycheck'}));
      final controller = container.read(engagementControllerProvider.notifier);
      controller.rollForEvent();

      final risky = events.first.choices.last;
      final res = controller.chooseEventOption(risky);

      // _ZeroRng => roll 0.0 lands in the first positive outcome (success).
      expect(res?.wasGain, isTrue);
      expect(container.read(gameStateProvider).gems, equals(30)); // 50 - 20
      expect(
        container.read(gameStateProvider).cash > BigNumber.fromString('1.0e3'),
        isTrue,
      );
    });

    test('unaffordable risky choice is rejected and keeps the modal open', () async {
      final container = await buildContainer(seed(gems: 5));
      final controller = container.read(engagementControllerProvider.notifier);
      controller.rollForEvent();

      final risky = events.first.choices.last; // costs 20 gems
      final res = controller.chooseEventOption(risky);

      expect(res, isNull);
      expect(container.read(engagementControllerProvider).pendingEvent, isNotNull);
      expect(container.read(gameStateProvider).gems, equals(5));
    });

    test('dismissEvent clears the pending modal', () async {
      final container = await buildContainer(seed());
      final controller = container.read(engagementControllerProvider.notifier);
      controller.rollForEvent();

      controller.dismissEvent();
      expect(container.read(engagementControllerProvider).pendingEvent, isNull);
    });
  });
}
