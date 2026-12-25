/// Pure 7-day progressive login-streak engine (User Story 5, FR-040).
///
/// All calendar reasoning is injected (never `DateTime.now()` inside), so the
/// service is fully deterministic in tests. A "day" is the UTC calendar date;
/// claiming is idempotent per day: a second attempt on the same date reports
/// [claimDayIndex] `null` ("already claimed").
///
/// Streak semantics (spec acceptance scenario 1):
///  * Consecutive-day claims advance the 1..7 cycle.
///  * Missing a calendar day resets the streak back to day 1.
///  * Beyond day 7 the reward cycle wraps on the 7-day table so the modal
///    always shows a full, meaningful week.
class DailyRewardService {
  /// Progressive gem rewards for streak days 1..7 (data-model quickstart §1:
  /// "progressive 7-day streak"). Kept here as the single tuning surface; the
  /// UI reads them through [rewardForDay] so nothing is duplicated.
  static const List<int> weekRewards = [5, 10, 15, 25, 40, 60, 100];

  const DailyRewardService._();

  /// Canonical UTC calendar-day key ("yyyy-MM-dd") used for persistence and
  /// comparison. Time-of-day is deliberately discarded.
  static String dayKey(DateTime utc) =>
      '${utc.year.toString().padLeft(4, '0')}-'
      '${utc.month.toString().padLeft(2, '0')}-'
      '${utc.day.toString().padLeft(2, '0')}';

  static bool isSameDay(DateTime a, DateTime b) =>
      dayKey(a) == dayKey(b);

  /// True when whole calendar days separate [earlier] from [later]
  /// (calendar-aware: DST/timezone changes can never produce fractional days).
  static bool isNextCalendarDay(DateTime earlier, DateTime later) {
    final int diff = DateDiff.laterDayGap(earlier, later);
    return diff == 1;
  }

  /// Number of calendar days between [lastClaimDay] and [today] (>= 0 when
  /// today is later, 0 same day, negative if the clock went backwards).
  static int dayGap({required DateTime lastClaimDay, required DateTime today}) =>
      DateDiff.laterDayGap(lastClaimDay, today);

  /// Advances the streak for a claim attempt and returns the 1-based reward-day
  /// index that should be paid, or `null` when the player already claimed today
  /// (or the clock moved backwards — treated as "nothing due", never punished).
  ///
  /// [currentStreak] is the streak reached *so far* (0 = never claimed).
  static int? claimDayIndex({
    required String? lastClaimedDayKey,
    required int currentStreak,
    required DateTime todayUtc,
  }) {
    final today = dayKey(todayUtc);
    if (lastClaimedDayKey == today) return null; // already claimed today

    if (lastClaimedDayKey == null) return 1; // first ever claim

    final int gap = DateDiff.dayGapFromKey(lastClaimedDayKey, todayUtc);
    // Clock tamper / same-day retry after date-line oddity: nothing due.
    if (gap <= 0) return null;
    // Missed at least one full day: streak restarts at day 1.
    if (gap > 1) return 1;
    // Consecutive day: advance, wrapping the display cycle at 7.
    final next = currentStreak + 1;
    return next > 7 ? ((next - 1) % 7) + 1 : next;
  }

  /// The streak value that should be persisted after a successful claim of
  /// [dayIndex] (monotonic within a week; the UI cycle index wraps separately).
  static int nextStreak({required int currentStreak, required int dayIndex}) =>
      dayIndex > currentStreak ? dayIndex : ((dayIndex - 1) % 7) + 1;

  /// Gem reward for a 1-based streak day index (clamped into the 7-day table).
  static int rewardForDay(int dayIndex) {
    final idx = ((dayIndex - 1) % 7);
    return weekRewards[idx];
  }
}

/// Calendar-only date difference helper: operates on UTC date components so
/// results are always whole days regardless of timezones or DST.
class DateDiff {
  const DateDiff._();

  static DateTime _dateOnly(DateTime t) => DateTime.utc(t.year, t.month, t.day);

  /// Whole calendar days from [earlier] to [later] (negative if reversed).
  static int laterDayGap(DateTime earlier, DateTime later) =>
      _dateOnly(later).difference(_dateOnly(earlier)).inDays;

  /// Whole calendar days from a persisted "yyyy-MM-dd" key to [todayUtc].
  static int dayGapFromKey(String dayKey, DateTime todayUtc) {
    final parts = dayKey.split('-');
    if (parts.length != 3) return 999; // malformed => treat as "long missed"
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return 999; // non-numeric => missed
    final parsed = DateTime.utc(y, m, d);
    return laterDayGap(parsed, todayUtc);
  }
}
