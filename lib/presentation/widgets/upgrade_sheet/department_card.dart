import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:idle_office_tycoon/core/formatters/number_formatter.dart';
import 'package:idle_office_tycoon/core/theme/app_theme.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/department_config.dart';
import 'package:idle_office_tycoon/domain/services/economy_calculator.dart';

/// Department upgrade row, styled per the Figma UI Kit "Department list".
///
/// 42px tinted icon tile · name + LV eyebrow · mint passive-income readout ·
/// a 3px emerald "skill bar" milestone progress · a bordered UPGRADE button.
class DepartmentCard extends StatelessWidget {
  final DepartmentConfig config;
  final int currentLevel;
  final BigNumber availableCash;
  final int bulkBuyMode;
  final VoidCallback onUpgrade;

  const DepartmentCard({
    super.key,
    required this.config,
    required this.currentLevel,
    required this.availableCash,
    required this.bulkBuyMode,
    required this.onUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    // Resolve buy count + total cost for the active bulk mode.
    int buyCount = bulkBuyMode;
    BigNumber cost;

    if (bulkBuyMode == -1) {
      final maxRes = EconomyCalculator.calculateMaxAffordableUpgrades(
        config: config,
        currentLevel: currentLevel,
        availableCash: availableCash,
      );
      buyCount = maxRes.count > 0 ? maxRes.count : 1;
      cost = maxRes.count > 0
          ? maxRes.totalCost
          : EconomyCalculator.calculateSingleUpgradeCost(
              config: config,
              currentLevel: currentLevel,
            );
    } else {
      cost = EconomyCalculator.calculateBulkUpgradeCost(
        config: config,
        currentLevel: currentLevel,
        count: buyCount,
      );
    }

    final bool canAfford = availableCash >= cost;

    final incomeRate = EconomyCalculator.calculateDepartmentIncomeRate(
      config: config,
      level: currentLevel,
    );

    // Milestone progress toward the next multiplier threshold.
    int nextMilestoneLevel = 10;
    for (final m in config.milestones) {
      if (currentLevel < m.level) {
        nextMilestoneLevel = m.level;
        break;
      }
    }
    final double progress = (currentLevel / nextMilestoneLevel).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.surface2, Color(0xFF182437)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          // Tinted icon tile
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.tint(AppColors.primary, 0.13),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.tint(AppColors.primary, 0.33)),
            ),
            child: const Icon(Icons.desk_rounded,
                color: AppColors.mint, size: 22),
          ),
          const SizedBox(width: 10),

          // Name / level / income + skill bar
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        config.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'LV. $currentLevel',
                      style: GoogleFonts.outfit(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      NumberFormatter.format(incomeRate, prefix: r'+$'),
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.mint,
                      ),
                    ),
                    Text(
                      '/s',
                      style: GoogleFonts.outfit(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.mint,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'passive income',
                      style: GoogleFonts.outfit(
                        fontSize: 8,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // 3px "skill bar"
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: Stack(
                    children: [
                      Container(
                        height: 3,
                        color: const Color(0xFF0C1422),
                      ),
                      FractionallySizedBox(
                        widthFactor: progress,
                        child: Container(
                          height: 3,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            boxShadow: [AppGlow.glow(AppColors.primary, blur: 5)],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 9),

          // UPGRADE buy button
          GestureDetector(
            onTap: canAfford ? onUpgrade : null,
            child: Container(
              width: 76,
              height: 48,
              decoration: BoxDecoration(
                color: canAfford
                    ? AppColors.tint(AppColors.primary, 0.07)
                    : AppColors.tint(AppColors.textMuted, 0.07),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: canAfford
                      ? AppColors.tint(AppColors.primary, 0.33)
                      : AppColors.tint(AppColors.textMuted, 0.30),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    bulkBuyMode == -1 ? 'UPG MAX' : 'UPG x$buyCount',
                    style: GoogleFonts.outfit(
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.7,
                      color: canAfford
                          ? AppColors.mint
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    NumberFormatter.format(cost, prefix: r'$'),
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: canAfford
                          ? AppColors.text
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
