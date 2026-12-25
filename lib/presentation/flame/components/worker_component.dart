import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

/// Animated worker sprite seated at a [DeskComponent]. Uses a lightweight
/// sinusoidal "typing bob" driven by Flame's `update(dt)` loop so animation is
/// fully decoupled from the Flutter widget tree (Principle IV: Mobile Perf).
class WorkerComponent extends PositionComponent {
  final Color accent;
  double _elapsed = 0;

  WorkerComponent({
    required Vector2 position,
    this.accent = const Color(0xFFF59E0B),
  }) : super(position: position, size: Vector2(24, 34));

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final double bob = math.sin(_elapsed * 3.0) * 1.5;
    final double cx = size.x / 2;

    // Body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 7, 12 + bob, 14, size.y - 12),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF94A3B8),
    );

    // Head
    canvas.drawCircle(
      Offset(cx, 8 + bob),
      6,
      Paint()..color = accent,
    );
  }
}
