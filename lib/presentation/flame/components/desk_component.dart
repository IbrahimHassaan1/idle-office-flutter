import 'dart:ui';

import 'package:flame/components.dart';

/// Isometric-style desk sprite renderer drawn procedurally (no bitmap assets),
/// keeping the office diorama lightweight while respecting the sprite-batching
/// budget. Each unlocked department renders one [DeskComponent].
class DeskComponent extends PositionComponent {
  final Color accent;

  DeskComponent({
    required Vector2 position,
    this.accent = const Color(0xFF10B981),
  }) : super(position: position, size: Vector2(96, 64));

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // Desk surface
    final deskPaint = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, size.y * 0.42, size.x, size.y * 0.5),
        const Radius.circular(6),
      ),
      deskPaint,
    );

    // Desk front shadow
    final shadowPaint = Paint()..color = const Color(0xFF1E293B);
    canvas.drawRect(
      Rect.fromLTWH(0, size.y * 0.86, size.x, size.y * 0.06),
      shadowPaint,
    );

    // Monitor screen (accent colored)
    final monitorPaint = Paint()..color = accent;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.x * 0.32, size.y * 0.06, size.x * 0.36, size.y * 0.28),
        const Radius.circular(3),
      ),
      monitorPaint,
    );

    // Monitor stand
    canvas.drawRect(
      Rect.fromLTWH(size.x * 0.48, size.y * 0.34, size.x * 0.04, size.y * 0.08),
      Paint()..color = const Color(0xFF0F172A),
    );
  }
}
