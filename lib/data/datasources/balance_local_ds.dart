import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:idle_office_tycoon/domain/models/achievement.dart';
import 'package:idle_office_tycoon/domain/models/department_config.dart';
import 'package:idle_office_tycoon/domain/models/office_event.dart';
import 'package:idle_office_tycoon/domain/models/prestige_config.dart';
import 'package:idle_office_tycoon/domain/models/upgrade_config.dart';

abstract class IBalanceLocalDataSource {
  Future<List<DepartmentConfig>> loadDepartments();
  Future<List<UpgradeConfig>> loadUpgrades();
  Future<PrestigeConfig> loadPrestigeConfig();
  Future<List<AchievementConfig>> loadAchievements();
  Future<List<OfficeEventConfig>> loadEvents();
}

class BalanceLocalDataSource implements IBalanceLocalDataSource {
  final String basePath;

  const BalanceLocalDataSource({this.basePath = 'assets/data'});

  Future<String> _readJsonString(String fileName) async {
    final assetPath = '$basePath/$fileName';
    try {
      // First try rootBundle (Flutter runtime)
      return await rootBundle.loadString(assetPath);
    } catch (_) {
      // Fallback to direct file read (for test/CLI execution)
      final file = File(assetPath);
      if (await file.exists()) {
        return await file.readAsString();
      }
      throw FileSystemException('Could not load balance asset', assetPath);
    }
  }

  @override
  Future<List<DepartmentConfig>> loadDepartments() async {
    final raw = await _readJsonString('departments.json');
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((item) => DepartmentConfig.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<UpgradeConfig>> loadUpgrades() async {
    final raw = await _readJsonString('upgrades.json');
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((item) => UpgradeConfig.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<PrestigeConfig> loadPrestigeConfig() async {
    final raw = await _readJsonString('prestige.json');
    final Map<String, dynamic> map = jsonDecode(raw) as Map<String, dynamic>;
    return PrestigeConfig.fromJson(map);
  }

  @override
  Future<List<AchievementConfig>> loadAchievements() async {
    final raw = await _readJsonString('achievements.json');
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((item) => AchievementConfig.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<OfficeEventConfig>> loadEvents() async {
    final raw = await _readJsonString('events.json');
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((item) => OfficeEventConfig.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
