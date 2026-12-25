import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/department.dart';
import 'package:idle_office_tycoon/domain/models/department_config.dart';
import 'package:idle_office_tycoon/domain/models/manager.dart';
import 'package:idle_office_tycoon/domain/services/economy_calculator.dart';

/// User Story 2 tests: manager automation flags and milestone multipliers.
void main() {
  const starterId = 'reception';

  group('Manager model', () {
    final config = DepartmentConfig(
      id: 'sales',
      displayName: 'Sales Floor',
      baseCost: BigNumber.fromDouble(720.0),
      costGrowthRate: 1.09,
      baseIncomePerSecond: BigNumber.fromDouble(32.0),
      managerHireCost: BigNumber.fromDouble(2500.0),
      managerName: 'Jim Halpert',
      milestones: const [MilestoneConfig(level: 10, multiplier: 2.0)],
    );

    test('builds a manager from data-driven config', () {
      final manager = Manager.fromConfig(config);
      expect(manager.departmentId, 'sales');
      expect(manager.name, 'Jim Halpert');
      expect(manager.hireCost, BigNumber.fromDouble(2500.0));
      expect(manager.isHired, isFalse);
      expect(manager.automatesIncome, isFalse);
    });

    test('hiring toggles the automation flag via copyWith', () {
      final hired = Manager.fromConfig(config).copyWith(isHired: true);
      expect(hired.isHired, isTrue);
      expect(hired.automatesIncome, isTrue);
    });

    test('serializes and round-trips through JSON', () {
      final manager = Manager.fromConfig(config, isHired: true);
      final restored = Manager.fromJson(manager.toJson());
      expect(restored.departmentId, manager.departmentId);
      expect(restored.hireCost, manager.hireCost);
      expect(restored.isHired, isTrue);
    });
  });

  group('ManagerAutomation flags', () {
    DepartmentState dept({
      String id = 'sales',
      int level = 5,
      bool isUnlocked = true,
      bool hasManager = false,
    }) {
      return DepartmentState(
        id: id,
        level: level,
        isUnlocked: isUnlocked,
        hasManager: hasManager,
      );
    }

    test('locked department never generates passively', () {
      expect(
        ManagerAutomation.generatesPassively(
          dept(isUnlocked: false, hasManager: true),
          starterId: starterId,
        ),
        isFalse,
      );
    });

    test('unlocked non-starter without a manager does not auto-generate', () {
      expect(
        ManagerAutomation.generatesPassively(dept(), starterId: starterId),
        isFalse,
      );
    });

    test('unlocked non-starter with a manager auto-generates', () {
      expect(
        ManagerAutomation.generatesPassively(
          dept(hasManager: true),
          starterId: starterId,
        ),
        isTrue,
      );
    });

    test('starter desk always self-operates even without a manager', () {
      expect(
        ManagerAutomation.generatesPassively(
          dept(id: starterId, hasManager: false),
          starterId: starterId,
        ),
        isTrue,
      );
    });

    test('zero-level department never generates', () {
      expect(
        ManagerAutomation.generatesPassively(
          dept(level: 0, hasManager: true),
          starterId: starterId,
        ),
        isFalse,
      );
    });

    test('canHireManager only for unlocked, non-automated departments', () {
      expect(ManagerAutomation.canHireManager(dept()), isTrue);
      expect(ManagerAutomation.canHireManager(dept(hasManager: true)), isFalse);
      expect(
        ManagerAutomation.canHireManager(dept(isUnlocked: false)),
        isFalse,
      );
    });
  });

  group('Milestone multipliers', () {
    final config = DepartmentConfig(
      id: 'sales',
      displayName: 'Sales Floor',
      baseCost: BigNumber.fromDouble(720.0),
      costGrowthRate: 1.09,
      baseIncomePerSecond: BigNumber.fromDouble(1.0),
      managerHireCost: BigNumber.fromDouble(2500.0),
      managerName: 'Jim',
      milestones: const [
        MilestoneConfig(level: 10, multiplier: 2.0),
        MilestoneConfig(level: 25, multiplier: 2.0),
        MilestoneConfig(level: 50, multiplier: 3.0),
      ],
    );

    BigNumber rate(int level) => EconomyCalculator.calculateDepartmentIncomeRate(
          config: config,
          level: level,
        );

    test('no milestone applied below the first threshold', () {
      // 1.0 * 9 = 9
      expect(rate(9), BigNumber.fromDouble(9.0));
    });

    test('cumulative 2x applied at Lv 10', () {
      // 1.0 * 10 * 2 = 20
      expect(rate(10), BigNumber.fromDouble(20.0));
    });

    test('cumulative 2x * 2x applied at Lv 25', () {
      // 1.0 * 25 * 2 * 2 = 100
      expect(rate(25), BigNumber.fromDouble(100.0));
    });

    test('all three milestones stack at Lv 50', () {
      // 1.0 * 50 * 2 * 2 * 3 = 600
      expect(rate(50), BigNumber.fromDouble(600.0));
    });
  });
}
