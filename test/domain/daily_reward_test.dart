import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/domain/services/daily_reward_service.dart';

/// Deterministic UTC date helper (never uses the wall clock).
DateTime d(int y, int m, int day) => DateTime.utc(y, m, day, 12);

void main() {
  group('DailyRewardService.dayKey', () {
    test('formats a zero-padded yyyy-MM-dd key ignoring time of day', () {
      expect(DailyRewardService.dayKey(d(2026, 1, 5)), equals('2026-01-05'));
      expect(
        DailyRewardService.dayKey(DateTime.utc(2026, 12, 31, 23, 59)),
        equals('2026-12-31'),
      );
    });

    test('isSameDay is calendar-based, not timestamp-based', () {
      expect(
        DailyRewardService.isSameDay(
          DateTime.utc(2026, 3, 3, 1),
          DateTime.utc(2026, 3, 3, 22),
        ),
        isTrue,
      );
      expect(
        DailyRewardService.isSameDay(d(2026, 3, 3), d(2026, 3, 4)),
        isFalse,
      );
    });
  });

  group('DailyRewardService.claimDayIndex — progression', () {
    test('first ever claim (no anchor) pays day 1', () {
      expect(
        DailyRewardService.claimDayIndex(
          lastClaimedDayKey: null,
          currentStreak: 0,
          todayUtc: d(2026, 1, 1),
        ),
        equals(1),
      );
    });

    test('consecutive day advances the streak by one', () {
      expect(
        DailyRewardService.claimDayIndex(
          lastClaimedDayKey: '2026-01-01',
          currentStreak: 1,
          todayUtc: d(2026, 1, 2),
        ),
        equals(2),
      );
      expect(
        DailyRewardService.claimDayIndex(
          lastClaimedDayKey: '2026-01-02',
          currentStreak: 2,
          todayUtc: d(2026, 1, 3),
        ),
        equals(3),
      );
    });

    test('already claimed today returns null (idempotent)', () {
      expect(
        DailyRewardService.claimDayIndex(
          lastClaimedDayKey: '2026-01-03',
          currentStreak: 3,
          todayUtc: d(2026, 1, 3),
        ),
        isNull,
      );
    });

    test('missing a calendar day resets the streak back to day 1', () {
      // Last claim day 1; skipped day 2; claim on day 3 => restart at 1.
      expect(
        DailyRewardService.claimDayIndex(
          lastClaimedDayKey: '2026-01-01',
          currentStreak: 1,
          todayUtc: d(2026, 1, 3),
        ),
        equals(1),
      );
    });

    test('clock moving backwards yields nothing due (never punished)', () {
      expect(
        DailyRewardService.claimDayIndex(
          lastClaimedDayKey: '2026-01-10',
          currentStreak: 5,
          todayUtc: d(2026, 1, 8),
        ),
        isNull,
      );
    });

    test('streak wraps at day 7 back into the 1..7 cycle', () {
      // At streak 7, a consecutive claim wraps to day 1.
      expect(
        DailyRewardService.claimDayIndex(
          lastClaimedDayKey: '2026-01-07',
          currentStreak: 7,
          todayUtc: d(2026, 1, 8),
        ),
        equals(1),
      );
      // ...and day 8 continues to 2.
      expect(
        DailyRewardService.claimDayIndex(
          lastClaimedDayKey: '2026-01-08',
          currentStreak: 1,
          todayUtc: d(2026, 1, 9),
        ),
        equals(2),
      );
    });
  });

  group('DailyRewardService.rewardForDay', () {
    test('maps the 7-day progressive gem table', () {
      expect(DailyRewardService.rewardForDay(1), equals(5));
      expect(DailyRewardService.rewardForDay(2), equals(10));
      expect(DailyRewardService.rewardForDay(3), equals(15));
      expect(DailyRewardService.rewardForDay(4), equals(25));
      expect(DailyRewardService.rewardForDay(5), equals(40));
      expect(DailyRewardService.rewardForDay(6), equals(60));
      expect(DailyRewardService.rewardForDay(7), equals(100));
    });

    test('wraps indices beyond 7 back into the table', () {
      expect(DailyRewardService.rewardForDay(8), equals(5));
      expect(DailyRewardService.rewardForDay(14), equals(100));
    });
  });

  group('DateDiff', () {
    test('counts whole calendar days independent of time', () {
      expect(
        DateDiff.laterDayGap(
          DateTime.utc(2026, 1, 1, 0),
          DateTime.utc(2026, 1, 2, 23),
        ),
        equals(1),
      );
    });

    test('dayGapFromKey parses persisted keys', () {
      expect(DateDiff.dayGapFromKey('2026-01-01', d(2026, 1, 4)), equals(3));
    });

    test('malformed key is treated as long-missed (resets streak)', () {
      expect(DateDiff.dayGapFromKey('not-a-date', d(2026, 1, 4)), greaterThan(1));
    });
  });
}
