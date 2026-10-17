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
  });
}
