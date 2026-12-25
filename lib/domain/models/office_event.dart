import 'package:idle_office_tycoon/domain/models/big_number.dart';

/// A single probabilistic outcome of an event choice (FR-042 choice trees).
/// `weight` entries sharing a choice are normalised against their sum: only
/// positive-outcome weights are authored, the remainder is the "backfire"
/// branch which applies no reward (the risk fee is still paid).
class EventOutcome {
  final String label;
  final double weight;
  final int gemDelta;
  final BigNumber cashDelta;

  const EventOutcome({
    required this.label,
    required this.weight,
    this.gemDelta = 0,
    this.cashDelta = BigNumber.zero,
  });

  factory EventOutcome.fromJson(Map<String, dynamic> json) {
    return EventOutcome(
      label: json['label'] as String,
      weight: (json['weight'] as num).toDouble(),
      gemDelta: (json['gemDelta'] as num?)?.toInt() ?? 0,
      cashDelta:
          BigNumber.fromString(json['cashDelta'] as String? ?? '0'),
    );
  }
}

/// One branch of a corporate event: a conservative or risky decision.
class EventChoice {
  final String label;
  final String flavor;
  final int gemCost;
  final bool isRisky;
  final List<EventOutcome> outcomes;

  const EventChoice({
    required this.label,
    required this.flavor,
    this.gemCost = 0,
    this.isRisky = false,
    this.outcomes = const [],
  });

  factory EventChoice.fromJson(Map<String, dynamic> json) {
    return EventChoice(
      label: json['label'] as String,
      flavor: json['flavor'] as String,
      gemCost: (json['gemCost'] as num?)?.toInt() ?? 0,
      isRisky: json['isRisky'] as bool? ?? false,
      outcomes: ((json['outcomes'] as List<dynamic>?) ?? [])
          .map((o) => EventOutcome.fromJson(o as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Total authored positive weight; the scheduler treats the probability of
  /// any gain as `sum(weights) / 100` (percentage-style data for readability).
  double get totalPositiveWeight =>
      outcomes.fold(0.0, (acc, o) => acc + o.weight);
}

/// A dynamic corporate event parsed from `assets/data/events.json`.
class OfficeEventConfig {
  final String id;
  final String title;
  final String description;
  final List<EventChoice> choices;

  /// Event only fires once the player has reached this many IPOs (0 = always).
  final int minIpoCount;

  /// Relative trigger probability used by the scheduler's weighted pick.
  final double triggerWeight;

  const OfficeEventConfig({
    required this.id,
    required this.title,
    required this.description,
    required this.choices,
    this.minIpoCount = 0,
    this.triggerWeight = 1.0,
  });

  factory OfficeEventConfig.fromJson(Map<String, dynamic> json) {
    return OfficeEventConfig(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      minIpoCount: (json['minIpoCount'] as num?)?.toInt() ?? 0,
      triggerWeight: (json['triggerWeight'] as num?)?.toDouble() ?? 1.0,
      choices: ((json['choices'] as List<dynamic>?) ?? [])
          .map((c) => EventChoice.fromJson(c as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// The resolved result of a player's event choice (for UI feedback).
class EventResolution {
  final String outcomeLabel;
  final int gemDelta;
  final BigNumber cashDelta;
  final bool wasGain;

  const EventResolution({
    required this.outcomeLabel,
    required this.gemDelta,
    required this.cashDelta,
    required this.wasGain,
  });
}
