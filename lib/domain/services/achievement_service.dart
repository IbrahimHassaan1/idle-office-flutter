import 'package:idle_office_tycoon/domain/models/achievement.dart';

/// Monitors economy-state facts against the data-driven achievement catalogue
/// and reports newly-satisfied conditions (User Story 5, FR-041).
///
/// Deliberately stateless: ownership ("already unlocked") lives in the persisted
/// [GameState.unlockedAchievementIds]; the manager only answers the pure
/// question "which of these definitions are satisfied by this snapshot and not
/// yet unlocked?". That keeps evaluation idempotent, save-safe and trivially
/// testable without any Flutter or IO dependency.
class AchievementManager {
  final List<AchievementConfig> _catalogue;

  const AchievementManager(this._catalogue);

  /// Total tracked achievements (used by the showcase header "x / N").
  int get total => _catalogue.length;

  /// Pure predicate used by [newlyUnlocked] and directly under test.
  static bool isSatisfied({
    required AchievementCondition condition,
    required AchievementSnapshot snapshot,
  }) {
    final observed = snapshot.valueFor(condition.type);
    return observed >= condition.target;
  }

  /// Achievements satisfied right now that are not in [alreadyUnlocked],
  /// in catalogue order (deterministic, so banners queue predictably).
  List<AchievementConfig> newlyUnlocked({
    required AchievementSnapshot snapshot,
    required Set<String> alreadyUnlocked,
  }) {
    return _catalogue
        .where((a) =>
            !alreadyUnlocked.contains(a.id) &&
            isSatisfied(condition: a.condition, snapshot: snapshot))
        .toList();
  }
}
