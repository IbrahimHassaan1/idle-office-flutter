import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:idle_office_tycoon/core/formatters/number_formatter.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/office_event.dart';

/// Random corporate-event decision dialog (User Story 5, FR-042).
///
/// Renders an [OfficeEventConfig] and its choice branches. Each choice button
/// surfaces its Gem entry fee; risky branches show their authored success
/// chance (sum of positive weights / 100). The controller owns resolution; this
/// widget only reports the tapped [EventChoice].
class EventChoiceDialog extends StatelessWidget {
  final OfficeEventConfig event;
  final int heldGems;
  final bool Function(EventChoice choice) canAfford;
  final void Function(EventChoice choice) onChoose;
  final VoidCallback onDismiss;

  const EventChoiceDialog({
    super.key,
    required this.event,
    required this.heldGems,
    required this.canAfford,
    required this.onChoose,
    required this.onDismiss,
  });

  static Future<void> show(
    BuildContext context, {
    required OfficeEventConfig event,
    required int heldGems,
    required bool Function(EventChoice choice) canAfford,
    required void Function(EventChoice choice) onChoose,
    required VoidCallback onDismiss,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EventChoiceDialog(
        event: event,
        heldGems: heldGems,
        canAfford: canAfford,
        onChoose: onChoose,
        onDismiss: onDismiss,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1E293B),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Icon(Icons.campaign_rounded,
              color: Color(0xFFF59E0B), size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              event.title.toUpperCase(),
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              event.description,
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: const Color(0xFFCBD5E1),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Gems held: $heldGems',
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 14),
            for (final choice in event.choices)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ChoiceButton(
                  choice: choice,
                  enabled: canAfford(choice),
                  onTap: () => onChoose(choice),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: onDismiss,
          child: Text(
            'IGNORE',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF64748B),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  final EventChoice choice;
  final bool enabled;
  final VoidCallback onTap;

  const _ChoiceButton({
    required this.choice,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool risky = choice.isRisky;
    final Color accent = risky ? const Color(0xFFEF4444) : const Color(0xFF10B981);

    // Success chance for a risky branch: authored positive weights are out of
    // 100, so their sum *is* the win probability. A safe branch always pays.
    final String subtitle = risky
        ? '${(choice.totalPositiveWeight.clamp(0, 100)).round()}% success chance'
        : 'Guaranteed outcome';

    return OutlinedButton(
      onPressed: enabled ? onTap : null,
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: accent.withValues(alpha: enabled ? 0.6 : 0.2)),
        backgroundColor: accent.withValues(alpha: enabled ? 0.08 : 0.03),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                risky ? Icons.flash_on_rounded : Icons.shield_rounded,
                size: 16,
                color: accent,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  choice.label,
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.white,
                  ),
                ),
              ),
              if (choice.gemCost > 0)
                Row(
                  children: [
                    const Icon(Icons.diamond_rounded,
                        size: 13, color: Color(0xFFF59E0B)),
                    const SizedBox(width: 2),
                    Text(
                      '${choice.gemCost}',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: enabled
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            choice.flavor,
            style: GoogleFonts.outfit(
              fontSize: 11.5,
              color: const Color(0xFF94A3B8),
              height: 1.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            enabled ? subtitle : 'Not enough gems (need ${choice.gemCost})',
            style: GoogleFonts.outfit(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: enabled ? accent : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}

/// Formats an [EventResolution] reward line for the outcome toast.
String describeResolution(EventResolution r) {
  final parts = <String>[];
  if (r.cashDelta > BigNumber.zero) {
    parts.add('+${NumberFormatter.format(r.cashDelta, prefix: '\$')}');
  }
  if (r.gemDelta > 0) parts.add('+${r.gemDelta} Gems');
  if (parts.isEmpty) return r.outcomeLabel;
  return '${r.outcomeLabel}  ${parts.join('  ')}';
}
