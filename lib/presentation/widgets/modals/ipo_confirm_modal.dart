import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:idle_office_tycoon/application/providers/prestige_provider.dart';

/// IPO confirmation modal (User Story 4, FR-032).
///
/// Presents the exact pending Share valuation and the resulting permanent
/// multiplier before the player commits to the soft-reset, alongside an explicit
/// risk/reward breakdown of what is wiped versus what is retained. Purely
/// presentational: it receives an [IpoPreview] and reports the player's choice.
class IpoConfirmModal extends StatelessWidget {
  final IpoPreview preview;
  final VoidCallback onConfirm;
  final VoidCallback? onCancel;

  const IpoConfirmModal({
    super.key,
    required this.preview,
    required this.onConfirm,
    this.onCancel,
  });

  static Future<void> show(
    BuildContext context,
    IpoPreview preview, {
    required VoidCallback onConfirm,
    VoidCallback? onCancel,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => IpoConfirmModal(
        preview: preview,
        onConfirm: onConfirm,
        onCancel: onCancel,
      ),
    );
  }

  static String _mult(double m) => 'x${m.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final bool canIpo = preview.canIpo;

    return AlertDialog(
      backgroundColor: const Color(0xFF1E293B),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Center(
        child: Text(
          'INITIAL PUBLIC OFFERING',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w900,
            fontSize: 18,
            color: const Color(0xFFF59E0B),
            letterSpacing: 0.5,
          ),
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Pending share payout headline
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Text(
                    canIpo ? '+${preview.pendingShares} SHARES' : 'NOT IPO READY',
                    style: GoogleFonts.outfit(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: canIpo
                          ? const Color(0xFF10B981)
                          : const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Permanent income boost',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _mult(preview.currentMultiplier),
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: Color(0xFF475569),
                          ),
                        ),
                        Text(
                          _mult(preview.nextMultiplier),
                          style: GoogleFonts.outfit(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF10B981),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Risk / reward breakdown
            Text(
              'ON GOING PUBLIC',
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF94A3B8),
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 8),
            const _Row(
              icon: Icons.refresh_rounded,
              color: Color(0xFFEF4444),
              label: 'Resets cash, department levels & cash upgrades',
            ),
            const _Row(
              icon: Icons.lock_open_rounded,
              color: Color(0xFF10B981),
              label: 'Keeps your Shares, perks & Gems permanently',
            ),
            const _Row(
              icon: Icons.trending_up_rounded,
              color: Color(0xFF10B981),
              label: 'New run earns faster with the share multiplier',
            ),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: onCancel ?? () => Navigator.of(context).pop(),
          child: Text(
            'NOT YET',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF94A3B8),
            ),
          ),
        ),
        ElevatedButton(
          onPressed: canIpo
              ? () {
                  onConfirm();
                  Navigator.of(context).pop();
                }
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFF59E0B),
            disabledBackgroundColor: const Color(0xFF334155),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            'GO PUBLIC',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;

  const _Row({
    required this.icon,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.outfit(fontSize: 12, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
