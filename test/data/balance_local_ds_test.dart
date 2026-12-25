import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/data/datasources/balance_local_ds.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BalanceLocalDataSource Asset Loading', () {
    late BalanceLocalDataSource dataSource;

    setUp(() {
      dataSource = const BalanceLocalDataSource();
    });

    test('loads and parses departments.json successfully', () async {
      final departments = await dataSource.loadDepartments();
      expect(departments.length, equals(8));

      final reception = departments.firstWhere((d) => d.id == 'reception');
      expect(reception.displayName, equals('Reception Desk'));
      expect(reception.costGrowthRate, equals(1.07));
      expect(reception.milestones.length, equals(5));
      expect(reception.milestones[0].level, equals(10));
      expect(reception.milestones[0].multiplier, equals(2.0));
    });

    test('loads and parses upgrades.json successfully', () async {
      final upgrades = await dataSource.loadUpgrades();
      expect(upgrades, isNotEmpty);
      expect(upgrades.any((u) => u.id == 'reception_coffee_pot'), isTrue);
    });

    test('loads and parses prestige.json successfully', () async {
      final prestige = await dataSource.loadPrestigeConfig();
      expect(prestige.formula.baseFactor, equals(150.0));
      expect(prestige.formula.bonusPerShare, equals(0.02));
      expect(prestige.perks, isNotEmpty);
      expect(prestige.perks.any((p) => p.id == 'board_synergy'), isTrue);
    });

    test('loads and parses achievements.json (30+ launch achievements)', () async {
      final achievements = await dataSource.loadAchievements();
      expect(achievements.length, greaterThanOrEqualTo(30));
      expect(achievements.any((a) => a.id == 'first_paycheck'), isTrue);
      // Every shipped condition type must be a known enum value (parses ok).
      expect(achievements.every((a) => a.gemReward > 0), isTrue);
    });

    test('loads and parses events.json (choice trees)', () async {
      final events = await dataSource.loadEvents();
      expect(events, isNotEmpty);
      final coffee = events.firstWhere((e) => e.id == 'coffee_run');
      expect(coffee.choices.length, equals(2));
      expect(coffee.choices.any((c) => c.isRisky), isTrue);
    });
  });
}
