import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BulkBuyToggle extends StatelessWidget {
  final int currentMode; // 1, 10, 100, -1 (Max)
  final ValueChanged<int> onModeChanged;

  const BulkBuyToggle({
    super.key,
    required this.currentMode,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    const modes = [1, 10, 100, -1];
    const labels = ['x1', 'x10', 'x100', 'MAX'];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(modes.length, (index) {
          final mode = modes[index];
          final label = labels[index];
          final isSelected = currentMode == mode;

          return GestureDetector(
            onTap: () => onModeChanged(mode),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF10B981) : Colors.transparent,
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
