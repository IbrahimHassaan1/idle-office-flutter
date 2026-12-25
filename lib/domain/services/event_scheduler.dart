import 'dart:math';

import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/office_event.dart';

/// Random corporate-event scheduler & resolver (User Story 5, FR-042).
///
/// Pure and deterministic-by-injection: every source of randomness is a
/// supplied [Random], so trigger cadence, weighted picks and probabilistic
/// outcome branches all run headlessly in tests with a seeded RNG.
class EventScheduler {
  /// Mean number of rolled triggers between successive events (~8 min at one
  /// roll per minute in the live controller).
  final int averageMinutesBetweenEvents;

  const EventScheduler({this.averageMinutesBetweenEvents = 8});

  /// Roll whether an event should trigger now. [rng] supplies one uniform
  /// value in [0,1); the per-minute trigger chance is the reciprocal of the
  /// configured mean cadence, so events feel spontaneous but never spammy.
  bool shouldTrigger({required Random rng}) =>
      rng.nextDouble() < 1.0 / averageMinutesBetweenEvents;

  /// Weighted pick among events eligible at [ipoCount]; `null` when none are.
  OfficeEventConfig? pickEvent({
    required List<OfficeEventConfig> events,
    required int ipoCount,
    required Random rng,
  }) {
    final eligible =
        events.where((e) => ipoCount >= e.minIpoCount).toList(growable: false);
    if (eligible.isEmpty) return null;

    final totalWeight =
        eligible.fold(0.0, (acc, e) => acc + e.triggerWeight);
    if (totalWeight <= 0.0) return eligible[rng.nextInt(eligible.length)];

    double roll = rng.nextDouble() * totalWeight;
    for (final e in eligible) {
      roll -= e.triggerWeight;
      if (roll < 0) return e;
    }
    return eligible.last; // floating-point safety net
  }

  /// True when the player can pay [choice]'s gem entry fee from [heldGems].
  static bool canAfford(EventChoice choice, int heldGems) =>
      heldGems >= choice.gemCost;

  /// Resolves the probabilistic branch of [choice] into a concrete outcome.
  ///
  /// Model (documented in `events.json` shipping data): authored positive
  /// outcome `weight`s are percentages out of 100 — a choice whose weights sum
  /// to 60 succeeds 60% of the time and backfires otherwise. A non-risky
  /// choice is a guaranteed payoff of its first outcome. Never mutates state.
  static EventResolution resolve({
    required EventChoice choice,
    required Random rng,
  }) {
    if (choice.outcomes.isEmpty) {
      return const EventResolution(
        outcomeLabel: 'Nothing happened.',
        gemDelta: 0,
        cashDelta: BigNumber.zero,
        wasGain: false,
      );
    }

    // Conservative branch: deterministic payoff, no roll required.
    if (!choice.isRisky) {
      final o = choice.outcomes.first;
      return EventResolution(
        outcomeLabel: o.label,
        gemDelta: o.gemDelta,
        cashDelta: o.cashDelta,
        wasGain: true,
      );
    }

    final double roll = rng.nextDouble() * 100.0;
    double cumulative = 0;
    for (final o in choice.outcomes) {
      cumulative += o.weight;
      if (roll < cumulative) {
        return EventResolution(
          outcomeLabel: o.label,
          gemDelta: o.gemDelta,
          cashDelta: o.cashDelta,
          wasGain: true,
        );
      }
    }

    // Fell past every positive weight => the plan backfired (fee already paid).
    return const EventResolution(
      outcomeLabel: 'It backfired...',
      gemDelta: 0,
      cashDelta: BigNumber.zero,
      wasGain: false,
    );
  }
}
