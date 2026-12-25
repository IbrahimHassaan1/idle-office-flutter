import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:idle_office_tycoon/core/formatters/number_formatter.dart';
import 'package:idle_office_tycoon/domain/models/offline_summary.dart';

/// "Welcome Back" modal displayed after an offline session (User Story 3).
///
/// Shows the away duration (with the 8-hour cap noted), the cash accrued at the
/// passive rate, and a fully optional "Double with Ad" rewarded boost. The base
/// earnings are already credited, so dismissing this dialog forfeits nothing —
/// honouring the zero-coercion monetization principle.
class WelcomeBackDialog extends StatelessWidget {
  final OfflineEarningsSummary summary;
  final VoidCallback onCollect;
  final VoidCallback? onDoubleWithAd;

  const WelcomeBackDialog({
    super.key,
    required this.summary,
    required this.onCollect,
    this.onDoubleWithAd,
  });

  /// Human-readable duration like "8h 0m", "24m 15s", or "35s".
  static String formatDuration(Duration d) {
    final int h = d.inHours;
    final int m = d.inMinutes % 60;
    final int s = d.inSeconds % 60;
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m ${s}s';
    return '${s}s';
  }

  static Future<void> show(
    BuildContext context,
    OfflineEarningsSummary summary, {
    required VoidCallback onCollect,
    VoidCallback? onDoubleWithAd,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => WelcomeBackDialog(
        summary: summary,
        onCollect: onCollect,
        onDoubleWithAd: onDoubleWithAd,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool wasCapped = summary.cappedDuration < summary.elapsedDuration;
    final bool canDouble = onDoubleWithAd != null && !summary.isDoubledByRewardedAd;

    return AlertDialog(
      backgroundColor: const Color(0xFF1E293B),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Center(
        child: Text(
          'WELCOME BACK!',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: 1.0,
          ),
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Your office ran for ${formatDuration(summary.elapsedDuration)}'
            '${wasCapped ? ' (credited ${formatDuration(summary.cappedDuration)}, capped at 8h)' : ''}',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 18),
          const Icon(Icons.account_balance_wallet_rounded,
              color: Color(0xFF10B981), size: 34),
          const SizedBox(height: 6),
          Text(
            NumberFormatter.format(summary.finalEarnedCash, prefix: '\$'),
            style: GoogleFonts.outfit(
              fontSize: 30,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF10B981),
            ),
          ),
          Text(
            summary.isDoubledByRewardedAd ? 'Doubled with Ad' : 'Cash earned offline',
            style: GoogleFonts.outfit(
              fontSize: 12,
              color: const Color(0xFF64748B),
            ),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: canDouble ? onDoubleWithAd : null,
          child: Text(
            summary.isDoubledByRewardedAd ? 'DOUBLED' : 'DOUBLE WITH AD',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              color: canDouble ? const Color(0xFFF59E0B) : const Color(0xFF64748B),
            ),
          ),
        ),
        ElevatedButton(
          onPressed: onCollect,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10B981),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            'COLLECT',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
