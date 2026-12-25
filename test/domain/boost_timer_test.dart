import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/domain/models/boost_timer.dart';

/// Unit tests for the stackable "Coffee Frenzy" 2x temporary income boost
/// (User Story 6, FR-050 / spec scenario 2).
void main() {
  group('BoostTimer constants', () {
    test('a single activation lasts 20 minutes', () {
      expect(BoostTimer.boostDurationSeconds, 20 * 60);
    });

    test('the total window is capped at 2 hours', () {
      expect(BoostTimer.maxStackSeconds, 2 * 60 * 60);
    });

    test('the active multiplier is 2x', () {
      expect(BoostTimer.multiplier, 2.0);
    });
  });

  group('idle state', () {
    test('the idle singleton is inactive with a 1x multiplier', () {
      expect(BoostTimer.idle.isActive, isFalse);
      expect(BoostTimer.idle.remainingSeconds, 0);
      expect(BoostTimer.idle.incomeMultiplier, 1.0);
    });

    test('remaining label reads "Idle" when there is no boost', () {
      expect(BoostTimer.idle.remainingLabel, 'Idle');
    });
  });

  group('stacking', () {
    test('a first activation grants exactly 20 minutes', () {
      final boosted = BoostTimer.idle.stack();
      expect(boosted.isActive, isTrue);
      expect(boosted.remainingSeconds, BoostTimer.boostDurationSeconds);
      expect(boosted.incomeMultiplier, 2.0);
    });

    test('consecutive activations extend the duration additively', () {
      final threeStacks = BoostTimer.idle.stack().stack().stack();
      expect(threeStacks.remainingSeconds, 3 * BoostTimer.boostDurationSeconds);
    });

    test('stacking clamps at the 2-hour cap and never exceeds it', () {
      // Six 20-min stacks reach exactly 120 min; further stacks are no-ops.
      var timer = BoostTimer.idle;
      for (var i = 0; i < 12; i++) {
        timer = timer.stack();
      }
      expect(timer.remainingSeconds, BoostTimer.maxStackSeconds);
    });

    test('stacking from a partially-drained timer respects the cap', () {
      const nearlyFull =
          BoostTimer(remainingSeconds: BoostTimer.maxStackSeconds - 60);
      final stacked = nearlyFull.stack();
      expect(stacked.remainingSeconds, BoostTimer.maxStackSeconds);
    });
  });

  group('tick / drain', () {
    test('ticking drains remaining seconds by the elapsed amount', () {
      const timer = BoostTimer(remainingSeconds: 100);
      expect(timer.tick(30).remainingSeconds, 70);
    });

    test('ticking never goes below zero', () {
      const timer = BoostTimer(remainingSeconds: 10);
      final drained = timer.tick(60);
      expect(drained.remainingSeconds, 0);
      expect(drained.isActive, isFalse);
      expect(drained.incomeMultiplier, 1.0);
    });

    test('ticking an idle timer is a no-op', () {
      const idle = BoostTimer.idle;
      expect(identical(idle.tick(5), idle), isTrue);
    });

    test('repeated ticks fully expire a boost back to idle', () {
      var timer = const BoostTimer(remainingSeconds: 50);
      timer = timer.tick(20);
      timer = timer.tick(20);
      timer = timer.tick(20); // overshoots, clamps to 0
      expect(timer.remainingSeconds, 0);
      expect(timer.isActive, isFalse);
    });
  });

  group('remainingLabel', () {
    test('formats sub-minute durations as seconds', () {
      expect(const BoostTimer(remainingSeconds: 45).remainingLabel, '45s');
    });

    test('formats minute-and-second durations', () {
      expect(const BoostTimer(remainingSeconds: 90).remainingLabel, '1m 30s');
    });

    test('formats hour-and-minute durations, dropping seconds', () {
      expect(
        const BoostTimer(remainingSeconds: 3660).remainingLabel,
        '1h 1m',
      );
    });
  });
}
