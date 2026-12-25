import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart' show Color;

import 'package:idle_office_tycoon/presentation/flame/components/desk_component.dart';
import 'package:idle_office_tycoon/presentation/flame/components/worker_component.dart';

/// Flame-powered isometric office diorama.
///
/// Renders one animated desk + worker pair per unlocked department on a
/// dedicated game loop, decoupled from the Flutter widget tree so UI overlays
/// (HUD, upgrade sheets) never trigger sprite rebuilds (Principle IV).
class OfficeGame extends FlameGame {
  OfficeGame({
    int activeDepartments = 1,
    this.accent = const Color(0xFF10B981),
    this.managerAccent = const Color(0xFFF59E0B),
  }) : activeDepartments = activeDepartments.clamp(1, 8);

  /// Number of department workstations currently rendered.
  int activeDepartments;

  final Color accent;
  final Color managerAccent;

  static const double _columnWidth = 128;
  static const double _rowHeight = 110;
  static const int _columnsPerRow = 3;

  final List<Component> _sceneNodes = <Component>[];

  @override
  Color backgroundColor() => const Color(0xFF0F172A);

  @override
  Future<void> onLoad() async {
    await _rebuildScene();
  }

  /// Update the rendered workstation count when the set of unlocked
  /// departments changes. No-op when the count is unchanged.
  void setActiveDepartments(int count) {
    final clamped = count.clamp(1, 8);
    if (clamped == activeDepartments) return;
    activeDepartments = clamped;
    _rebuildScene();
  }

  Future<void> _rebuildScene() async {
    for (final node in _sceneNodes) {
      node.removeFromParent();
    }
    _sceneNodes.clear();

    for (var i = 0; i < activeDepartments; i++) {
      final column = i % _columnsPerRow;
      final row = i ~/ _columnsPerRow;
      final origin = Vector2(24.0 + column * _columnWidth, 40.0 + row * _rowHeight);

      final desk = DeskComponent(position: origin, accent: accent);
      final worker = WorkerComponent(
        position: Vector2(origin.x + 34, origin.y + 6),
        accent: managerAccent,
      );

      _sceneNodes..add(desk)..add(worker);
      await world.add(desk);
      await world.add(worker);
    }
  }
}
