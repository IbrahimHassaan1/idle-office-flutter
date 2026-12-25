import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:idle_office_tycoon/application/providers/prestige_provider.dart';
import 'package:idle_office_tycoon/domain/models/prestige_config.dart';

/// Shareholder Boardroom perk tree (User Story 4, acceptance scenario 3).
///
/// Lists every permanent corporate perk from `prestige.json` and lets the player
/// spend unspent Shares to unlock it. Owned perks are marked and permanently
/// survive future IPOs; unaffordable perks are disabled. Data-driven end to end.
class ShareholderTreeSheet extends ConsumerWidget {
  const ShareholderTreeSheet({super.key});

  /// Opens the boardroom as a full-height modal bottom sheet.
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) =>
            _BoardroomContainer(scrollController: scrollController),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Embedded usage (no sheet chrome) — reused by the container above.
    return const _BoardroomBody();
  }
}

class _BoardroomContainer extends StatelessWidget {
  final ScrollController scrollController;

  const _BoardroomContainer({required this.scrollController});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0F172A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: _BoardroomBody(scrollController: scrollController),
    );
  }
}

class _BoardroomBody extends ConsumerWidget {
  final ScrollController? scrollController;

  const _BoardroomBody({this.scrollController});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prestige = ref.watch(prestigeControllerProvider);
    final perksAsync = ref.watch(prestigeConfigProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header + spendable share balance
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SHAREHOLDER BOARDROOM',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Spend Shares on permanent perks',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF10B981).withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.pie_chart_rounded,
                      color: Color(0xFF10B981),
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${prestige.currentShares}',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(color: Color(0xFF1E293B), height: 1),
        Expanded(
          child: perksAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: Color(0xFF10B981)),
            ),
            error: (err, _) => Center(
              child: Text(
                'Failed to load perks: $err',
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
            data: (config) => ListView.separated(
              controller: scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: config.perks.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final perk = config.perks[index];
                return _PerkCard(
                  perk: perk,
                  isOwned: prestige.hasPerk(perk.id),
                  canAfford: prestige.currentShares >= perk.shareCost,
                  onBuy: () => ref
                      .read(prestigeControllerProvider.notifier)
                      .buyPerk(perk.id),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _PerkCard extends StatelessWidget {
  final ShareholderPerkConfig perk;
  final bool isOwned;
  final bool canAfford;
  final VoidCallback onBuy;

  const _PerkCard({
    required this.perk,
    required this.isOwned,
    required this.canAfford,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    final bool buyable = !isOwned && canAfford;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16202F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOwned ? const Color(0xFF10B981) : const Color(0xFF1E293B),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  perk.title,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  perk.description,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          isOwned
              ? const _OwnedBadge()
              : ElevatedButton(
                  onPressed: buyable ? onBuy : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        buyable ? const Color(0xFFF59E0B) : const Color(0xFF334155),
                    disabledBackgroundColor: const Color(0xFF1E293B),
                    foregroundColor:
                        buyable ? const Color(0xFF0F172A) : const Color(0xFF64748B),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    '${perk.shareCost} Sh',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

class _OwnedBadge extends StatelessWidget {
  const _OwnedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_rounded, color: Color(0xFF10B981), size: 16),
          const SizedBox(width: 4),
          Text(
            'ACTIVE',
            style: GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF10B981),
            ),
          ),
        ],
      ),
    );
  }
}
