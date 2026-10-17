import 'package:idle_office_tycoon/domain/models/big_number.dart';

class UpgradeConfig {
  final String id;
  final String title;
  final String description;
  final String? targetDepartmentId; // null = global multiplier
  final BigNumber cost;
  final double multiplier;
  final int requiredDepartmentLevel;

  const UpgradeConfig({
    required this.id,
    required this.title,
    required this.description,
    this.targetDepartmentId,
    required this.cost,
    required this.multiplier,
    required this.requiredDepartmentLevel,
  });

  factory UpgradeConfig.fromJson(Map<String, dynamic> json) {
    return UpgradeConfig(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      targetDepartmentId: json['targetDepartmentId'] as String?,
      cost: BigNumber.fromString(json['cost'] as String),
      multiplier: (json['multiplier'] as num).toDouble(),
      requiredDepartmentLevel: json['requiredDepartmentLevel'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'targetDepartmentId': targetDepartmentId,
    'cost': cost.toJson(),
    'multiplier': multiplier,
    'requiredDepartmentLevel': requiredDepartmentLevel,
  };
}
