import 'package:idle_office_tycoon/domain/models/big_number.dart';

class ShareholderPerkConfig {
  final String id;
  final String title;
  final String description;
  final int shareCost;
  final String effectType; // globalIncome, offlineCapHours, costDiscount, tapPower
  final double effectValue;

  const ShareholderPerkConfig({
    required this.id,
    required this.title,
    required this.description,
    required this.shareCost,
    required this.effectType,
    required this.effectValue,
  });

  factory ShareholderPerkConfig.fromJson(Map<String, dynamic> json) {
    return ShareholderPerkConfig(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      shareCost: json['shareCost'] as int,
      effectType: json['effectType'] as String,
      effectValue: (json['effectValue'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'shareCost': shareCost,
    'effectType': effectType,
    'effectValue': effectValue,
  };
}

class PrestigeFormulaConfig {
  final BigNumber baseDivisor;
  final double baseFactor;
  final double exponent;
  final double bonusPerShare;

  const PrestigeFormulaConfig({
    required this.baseDivisor,
    required this.baseFactor,
    required this.exponent,
    required this.bonusPerShare,
  });

  factory PrestigeFormulaConfig.fromJson(Map<String, dynamic> json) {
    return PrestigeFormulaConfig(
      baseDivisor: BigNumber.fromString(json['baseDivisor'] as String),
      baseFactor: (json['baseFactor'] as num).toDouble(),
      exponent: (json['exponent'] as num).toDouble(),
      bonusPerShare: (json['bonusPerShare'] as num).toDouble(),
    );
  }
}

class PrestigeConfig {
  final PrestigeFormulaConfig formula;
  final List<ShareholderPerkConfig> perks;

  const PrestigeConfig({
    required this.formula,
    required this.perks,
  });

  factory PrestigeConfig.fromJson(Map<String, dynamic> json) {
    return PrestigeConfig(
      formula: PrestigeFormulaConfig.fromJson(json['formula'] as Map<String, dynamic>),
      perks: (json['perks'] as List<dynamic>)
          .map((p) => ShareholderPerkConfig.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }
}
