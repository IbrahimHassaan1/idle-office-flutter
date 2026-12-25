import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:idle_office_tycoon/domain/services/daily_reward_service.dart';

/// 7-day progressive daily login reward popup (User Story 5, FR-040).
///
/// Purely presentational: it renders the streak table and reports the player's
/// single "Claim" action upward. All calendar math and gem granting live in
/// [DailyRewardService] / the engagement controller, so this widget stays
/// trivially previewable and testable.
class DailyRewardModal extends StatelessWidget {
  /// 1-based streak day that will be paid on claim (from the controller).
  final int claimableDayIndex;

  /// Current committed streak (days already banked), used to mark the grid.
  final int completedStreak;

  final Future<void> Function() onClaim;

  const DailyRewardModal({
    super.key,
    required this.claimableDayIndex,
    required this.completedStreak,
    required this.onClaim,
  });

  static Future<void> show(
    BuildContext context, {
    required int claimableDayIndex,
    required int completedStreak,
    required Future<void> Function() onClaim,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DailyRewardModal(
        claimableDayIndex: claimableDayIndex,
        completedStreak: completedStreak,
        onClaim: onClaim,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF1E293B),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'DAILY BONUS',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
                fontSize: 18,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Keep the streak alive, CEO.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 18),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.82,
              children: [
                for (var day = 1; day <= 7; day++)
                  _DayCell(
                    day: day,
                    gems: DailyRewardService.rewardForDay(day),
                    isToday: day == claimableDayIndex,
                    isCompleted: day <= completedStreak,
                  ),
              ],
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () => onClaim(),
              icon: const Icon(Icons.card_giftcard_rounded, size: 20),
              label: Text(
                'CLAIM DAY $claimableDayIndex  •  '
                '${DailyRewardService.rewardForDay(claimableDayIndex)} Gems',
                style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF59E0B),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final int day;
  final int gems;
  final bool isToday;
  final bool isCompleted;

  const _DayCell({
    required this.day,
    required this.gems,
    required this.isToday,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg = isToday
        ? const Color(0xFFF59E0B).withValues(alpha: 0.18)
        : isCompleted
            ? const Color(0xFF10B981).withValues(alpha: 0.14)
            : const Color(0xFF0F172A);
    final Color border = isToday
        ? const Color(0xFFF59E0B)
        : isCompleted
            ? const Color(0xFF10B981)
            : const Color(0xFF334155);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border, width: isToday ? 2 : 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            isCompleted ? '✓' : 'Day $day',
            style: GoogleFonts.outfit(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isCompleted
                  ? const Color(0xFF10B981)
                  : const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 4),
          Icon(
            Icons.diamond_rounded,
            size: 16,
            color: isToday ? const Color(0xFFF59E0B) : const Color(0xFF64748B),
          ),
          Text(
            '$gems',
            style: GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
