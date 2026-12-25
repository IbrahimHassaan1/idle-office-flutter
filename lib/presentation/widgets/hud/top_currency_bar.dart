import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:idle_office_tycoon/core/formatters/number_formatter.dart';
import 'package:idle_office_tycoon/core/theme/app_theme.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';

/// Top resource HUD (Figma UI Kit · "Resource HUD").
///
/// Left: gold coin + NET WORTH eyebrow + large mint cash number + emerald
/// income-per-second. Right: violet gem pill. Purely presentational — driven by
/// the values passed in by the game screen.
class TopCurrencyBar extends StatelessWidget {
  final BigNumber cash;
  final BigNumber incomePerSecond;
  final int gems;

  const TopCurrencyBar({
    super.key,
    required this.cash,
    required this.incomePerSecond,
    this.gems = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Cash & income rate
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFBBF24), Color(0xFFD97706)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [AppGlow.glow(AppColors.gold, blur: 14)],
                  ),
                  child: const Center(
                    child: Text(
                      r'$',
                      style: TextStyle(
                        color: Color(0xFF3B2501),
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'NET WORTH',
                      style: GoogleFonts.outfit(
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 200),
                      child: Text(
                        NumberFormatter.format(cash, prefix: r'$'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 24,
                          height: 1.05,
                          fontWeight: FontWeight.w900,
                          color: AppColors.mint,
                        ),
                      ),
                    ),
                    Text(
                      '${NumberFormatter.format(incomePerSecond, prefix: r'+$')}/ sec',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Violet gem pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.tint(AppColors.gem, 0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.tint(AppColors.gem, 0.20)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.exposure_rounded,
                    size: 18, color: AppColors.gemLight),
                const SizedBox(width: 6),
                Text(
                  '$gems',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.gemLight,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
