import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/department.dart';
import 'package:idle_office_tycoon/domain/models/department_config.dart';

/// Domain entity representing a department manager.
///
/// Hiring a manager automates passive revenue collection for the department it
/// owns. Until a manager is hired, a department must be operated manually
/// (active tapping), except for the founder's own starter desk.
class Manager {
  final String departmentId;
  final String name;
  final BigNumber hireCost;
  final bool isHired;

  const Manager({
    required this.departmentId,
    required this.name,
    required this.hireCost,
    this.isHired = false,
  });

  /// A hired manager enables the department's automation (passive collection).
  bool get automatesIncome => isHired;

  /// Builds a hireable manager from data-driven [DepartmentConfig] values so no
  /// manager cost or name is ever hard-coded (Principle I: Data-Driven Economy).
  factory Manager.fromConfig(DepartmentConfig config, {bool isHired = false}) {
    return Manager(
      departmentId: config.id,
      name: config.managerName,
      hireCost: config.managerHireCost,
      isHired: isHired,
    );
  }

  Manager copyWith({bool? isHired}) {
    return Manager(
      departmentId: departmentId,
      name: name,
      hireCost: hireCost,
      isHired: isHired ?? this.isHired,
    );
  }

  Map<String, dynamic> toJson() => {
    'departmentId': departmentId,
    'name': name,
    'hireCost': hireCost.toJson(),
    'isHired': isHired,
  };

  factory Manager.fromJson(Map<String, dynamic> json) {
    return Manager(
      departmentId: json['departmentId'] as String,
      name: json['name'] as String,
      hireCost: BigNumber.fromString(json['hireCost'] as String? ?? '0'),
      isHired: json['isHired'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Manager &&
      other.departmentId == departmentId &&
      other.isHired == isHired;

  @override
  int get hashCode => Object.hash(departmentId, isHired);
}

/// Pure automation rule for the idle simulation tick.
///
/// A department passively generates income on every tick only when it is
/// unlocked, has at least one worker (level > 0) AND is automated by a hired
/// manager. The founder's starter desk is the sole exception: it is always
/// self-operated so the core idle loop works before any manager is affordable.
class ManagerAutomation {
  /// Returns true when [state] should accrue passive income during a tick.
  static bool generatesPassively(
    DepartmentState state, {
    required String starterId,
  }) {
    if (!state.isUnlocked || state.level <= 0) return false;
    return state.hasManager || state.id == starterId;
  }

  /// Returns true when a manager can be meaningfully hired for [state]:
  /// the department is unlocked but not yet automated.
  static bool canHireManager(DepartmentState state) {
    return state.isUnlocked && !state.hasManager;
  }
}
