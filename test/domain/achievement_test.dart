import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/domain/models/achievement.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/services/achievement_service.dart';

AchievementSnapshot snap({
  BigNumber? careerCash,
  BigNumber? income,
  int managers = 0,
  int depts = 0,
  int maxLevel = 0,
  int taps = 0,
  int ipo = 0,
  int shares = 0,
  int streak = 0,
  int gems = 0,
}) {
  return AchievementSnapshot(
    careerLifetimeCash: careerCash ?? BigNumber.zero,
    incomeRatePerSecond: income ?? BigNumber.zero,
    managersHired: managers,
    departmentsUnlocked: depts,
    maxDepartmentLevel: maxLevel,
    totalTaps: taps,
    ipoCount: ipo,
    sharesHeld: shares,
    streakDays: streak,
    gems: gems,
  );
}

AchievementConfig cfg(String id, AchievementConditionType type, String target,
        {int gems = 10}) =>
    AchievementConfig(
      id: id,
      title: id,
      description: '',
      gemReward: gems,
      condition:
          AchievementCondition(type: type, target: BigNumber.fromString(target)),
    );

void main() {
  group('AchievementSnapshot.valueFor', () {
    test('maps each condition type to its projected fact', () {
      final s = snap(
        careerCash: BigNumber.fromString('1.0e6'),
        income: BigNumber.fromString('2.0e3'),
        managers: 3,
        depts: 5,
        maxLevel: 42,
        taps: 900,
        ipo: 2,
        shares: 120,
        streak: 6,
        gems: 300,
      );
      expect(s.valueFor(AchievementConditionType.careerCash),
          equals(BigNumber.fromString('1.0e6')));
      expect(s.valueFor(AchievementConditionType.incomeRatePerSecond),
          equals(BigNumber.fromString('2.0e3')));
      expect(s.valueFor(AchievementConditionType.managersHired),
          equals(BigNumber.fromInt(3)));
      expect(s.valueFor(AchievementConditionType.departmentsUnlocked),
          equals(BigNumber.fromInt(5)));
      expect(s.valueFor(AchievementConditionType.maxDepartmentLevel),
          equals(BigNumber.fromInt(42)));
      expect(s.valueFor(AchievementConditionType.totalTaps),
          equals(BigNumber.fromInt(900)));
      expect(s.valueFor(AchievementConditionType.ipoCount),
          equals(BigNumber.fromInt(2)));
      expect(s.valueFor(AchievementConditionType.sharesHeld),
          equals(BigNumber.fromInt(120)));
      expect(s.valueFor(AchievementConditionType.streakDays),
          equals(BigNumber.fromInt(6)));
      expect(s.valueFor(AchievementConditionType.gemsHeld),
          equals(BigNumber.fromInt(300)));
    });
  });

  group('AchievementManager.isSatisfied', () {
    final target500 = AchievementCondition(
        type: AchievementConditionType.totalTaps,
        target: BigNumber.fromInt(500));
    test('satisfied when observed value meets or exceeds the target', () {
      expect(
        AchievementManager.isSatisfied(
          condition: target500,
          snapshot: snap(taps: 500),
        ),
        isTrue,
      );
      expect(
        AchievementManager.isSatisfied(
          condition: target500,
          snapshot: snap(taps: 501),
        ),
        isTrue,
      );
    });

    test('not satisfied below the target', () {
      expect(
        AchievementManager.isSatisfied(
          condition: target500,
          snapshot: snap(taps: 499),
        ),
        isFalse,
      );
    });

    test('zero target is trivially satisfied even at zero progress', () {
      expect(
        AchievementManager.isSatisfied(
          condition: const AchievementCondition(
              type: AchievementConditionType.careerCash,
              target: BigNumber.zero),
          snapshot: snap(),
        ),
        isTrue,
      );
    });
  });

  group('AchievementManager.newlyUnlocked', () {
    test('returns only satisfied, not-yet-unlocked achievements in order', () {
      final a = cfg('a', AchievementConditionType.totalTaps, '500');
      final b = cfg('b', AchievementConditionType.careerCash, '1.0e5');
      final c = cfg('c', AchievementConditionType.managersHired, '1');
      final manager = AchievementManager([a, b, c]);

      final result = manager.newlyUnlocked(
        snapshot: snap(taps: 600, careerCash: BigNumber.fromString('2.0e5'), managers: 0),
        alreadyUnlocked: const {},
      );
      expect(result.map((e) => e.id), equals(['a', 'b']));
    });

    test('excludes achievements already unlocked (idempotent)', () {
      final a = cfg('a', AchievementConditionType.totalTaps, '500');
      final manager = AchievementManager([a]);

      final first = manager.newlyUnlocked(
        snapshot: snap(taps: 600),
        alreadyUnlocked: const {},
      );
      expect(first.map((e) => e.id), equals(['a']));

      final second = manager.newlyUnlocked(
        snapshot: snap(taps: 600),
        alreadyUnlocked: const {'a'},
      );
      expect(second, isEmpty);
    });

    test('empty catalogue yields no unlocks and reports total 0', () {
      const manager = AchievementManager([]);
      expect(manager.total, equals(0));
      expect(
        manager.newlyUnlocked(snapshot: snap(taps: 9999), alreadyUnlocked: const {}),
        isEmpty,
      );
    });
  });

  group('AchievementConfig.fromJson', () {
    test('parses a data-driven definition with string target', () {
      final parsed = AchievementConfig.fromJson({
        'id': 'first_paycheck',
        'title': 'First Paycheck',
        'description': 'Earn \$1,000 lifetime.',
        'gemReward': 5,
        'condition': {'type': 'careerCash', 'target': '1.0e3'},
      });
      expect(parsed.id, equals('first_paycheck'));
      expect(parsed.gemReward, equals(5));
      expect(parsed.condition.type, equals(AchievementConditionType.careerCash));
      expect(parsed.condition.target, equals(BigNumber.fromString('1.0e3')));
    });

    test('rejects an unknown condition type (guards JSON drift)', () {
      expect(
        () => AchievementConfig.fromJson({
          'id': 'x',
          'title': 'X',
          'description': '',
          'gemReward': 1,
          'condition': {'type': 'not_a_real_type', 'target': '1'},
        }),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
