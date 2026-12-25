import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:idle_office_tycoon/application/providers/engagement_provider.dart';
import 'package:idle_office_tycoon/domain/models/achievement.dart';

/// Achievement showcase screen (User Story 5, FR-041).
///
/// Reads the joined catalogue + unlock progress from [achievementProgressProvider]
/// and renders a scrollable grid. Locked entries are dimmed and reveal only their
/// flavour text, never the numeric target, to preserve discovery.
class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AchievementsScreen()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(achievementProgressProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        leading: const Icon(Icons.emoji_events_rounded,
            color: Color(0xFFF59E0B)),
        title: Text(
          'ACHIEVEMENTS',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            color: Colors.white,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${progress.unlockedCount} / ${progress.total}',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF10B981),
                ),
              ),
            ),
          ),
        ],
      ),
      body: progress.catalogue.isEmpty
          ? Center(
              child: Text(
                'Loading achievements…',
                style: GoogleFonts.outfit(color: const Color(0xFF64748B)),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.15,
              ),
              itemCount: progress.catalogue.length,
              itemBuilder: (_, i) =>
                  _AchievementTile(config: progress.catalogue[i],
                      unlocked: progress.isUnlocked(progress.catalogue[i])),
            ),
    );
  }
}

class _AchievementTile extends StatelessWidget {
  final AchievementConfig config;
  final bool unlocked;

  const _AchievementTile({required this.config, required this.unlocked});

  @override
  Widget build(BuildContext context) {
    final Color accent =
        unlocked ? const Color(0xFF10B981) : const Color(0xFF334155);

    return Container(
      decoration: BoxDecoration(
        color: unlocked
            ? const Color(0xFF10B981).withValues(alpha: 0.10)
            : const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent, width: unlocked ? 1.6 : 1),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                unlocked
                    ? Icons.check_circle_rounded
                    : Icons.lock_rounded,
                size: 18,
                color: accent,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  config.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: unlocked ? Colors.white : const Color(0xFF94A3B8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Text(
              config.description,
              style: GoogleFonts.outfit(
                fontSize: 11,
                color: const Color(0xFF94A3B8),
                height: 1.3,
              ),
            ),
          ),
          Row(
            children: [
              const Icon(Icons.diamond_rounded,
                  size: 14, color: Color(0xFFF59E0B)),
              const SizedBox(width: 3),
              Text(
                '${config.gemReward} Gems',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFF59E0B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
