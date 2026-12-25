import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:idle_office_tycoon/application/providers/game_state_provider.dart';
import 'package:idle_office_tycoon/core/formatters/number_formatter.dart';
import 'package:idle_office_tycoon/core/theme/app_theme.dart';
import 'package:idle_office_tycoon/domain/models/department.dart';
import 'package:idle_office_tycoon/domain/models/department_config.dart';
import 'package:idle_office_tycoon/domain/models/manager.dart';
import 'package:idle_office_tycoon/presentation/widgets/upgrade_sheet/department_card.dart';

/// Scrollable list drawer of all 8 departments (User Story 2).
///
/// Unlocked departments render an upgrade [DepartmentCard] plus a "Hire
/// Manager" action; locked departments show their unlock requirement, driven
/// entirely by the data-loaded config order.
class DepartmentListSheet extends ConsumerWidget {
  const DepartmentListSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateProvider);
    final configs = ref.watch(departmentConfigsProvider).value ?? <DepartmentConfig>[];

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: configs.length,
      itemBuilder: (context, index) {
        final config = configs[index];
        final state = gameState.departments[config.id] ??
            DepartmentState(id: config.id);

        if (!state.isUnlocked) {
          return _LockedDepartmentRow(
            config: config,
            previousName: index > 0 ? configs[index - 1].displayName : null,
          );
        }

        return Column(
          children: [
            DepartmentCard(
              config: config,
              currentLevel: state.level,
              availableCash: gameState.cash,
              bulkBuyMode: gameState.bulkBuyMode,
              onUpgrade: () =>
                  ref.read(gameStateProvider.notifier).purchaseUpgrade(config.id),
            ),
            if (ManagerAutomation.canHireManager(state))
              _HireManagerButton(
                config: config,
                canAfford: gameState.cash >= config.managerHireCost,
                onHire: () =>
                    ref.read(gameStateProvider.notifier).hireManager(config.id),
              ),
          ],
        );
      },
    );
  }
}

class _HireManagerButton extends StatelessWidget {
  final DepartmentConfig config;
  final bool canAfford;
  final VoidCallback onHire;

  const _HireManagerButton({
    required this.config,
    required this.canAfford,
    required this.onHire,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: OutlinedButton.icon(
        onPressed: canAfford ? onHire : null,
        style: OutlinedButton.styleFrom(
          side: BorderSide(
            color: canAfford
                ? const Color(0xFFF59E0B)
                : const Color(0xFF334155),
          ),
          foregroundColor: canAfford
              ? const Color(0xFFF59E0B)
              : const Color(0xFF64748B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          minimumSize: const Size(double.infinity, 44),
        ),
        icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
        label: Text(
          'Hire ${config.managerName}  •  '
          '${NumberFormatter.format(config.managerHireCost, prefix: '\$')}',
          style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _LockedDepartmentRow extends StatelessWidget {
  final DepartmentConfig config;
  final String? previousName;

  const _LockedDepartmentRow({
    required this.config,
    this.previousName,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.tint(AppColors.border, 0.6)),
      ),
      child: Opacity(
        opacity: 0.6,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.tint(AppColors.textMuted, 0.13),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.lock_rounded,
                  color: AppColors.textMuted, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    config.displayName,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    previousName == null
                        ? 'Locked'
                        : 'Unlocks at $previousName Lv $kUnlockLevelThreshold',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
