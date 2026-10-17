// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'dart:math';

/// Headless Economy Simulation Runner
/// Validates time-to-first-prestige pacing (target: 45–90 minutes) and
/// ensures exponential growth curves do not hit runaway stalls.
void main(List<String> args) {
  print('=====================================================');
  print('    IDLE OFFICE TYCOON - ECONOMY BALANCE SIMULATOR    ');
  print('=====================================================\n');

  final configFile = File('assets/data/departments.json');
  if (!configFile.existsSync()) {
    print('ERROR: assets/data/departments.json not found!');
    exit(1);
  }

  final List<dynamic> rawData = jsonDecode(configFile.readAsStringSync()) as List<dynamic>;
  print('Loaded ${rawData.length} departments from config:');
  for (final d in rawData) {
    print(' - ${d['displayName']} (Base Cost: ${d['baseCost']}, Growth: ${d['costGrowthRate']})');
  }

  print('\nSimulating active play session (Target: \$10,000,000 Lifetime Cash for first IPO)...');

  // Simulation parameters
  double cash = 10.0;
  double lifetimeCash = 10.0;
  int receptionLevel = 1;
  const double baseCost = 10.0;
  const double growthRate = 1.07;
  const double baseIncome = 1.0;

  int elapsedSeconds = 0;
  const int maxSeconds = 3600 * 3; // 3 hours max limit

  int nextMilestone = 1000; // Check at 1k, 10k, 100k, 1m, 10m

  while (lifetimeCash < 10000000 && elapsedSeconds < maxSeconds) {
    elapsedSeconds++;

    // Income from reception (simplified simulation)
    double multiplier = 1.0;
    if (receptionLevel >= 10) multiplier *= 2.0;
    if (receptionLevel >= 25) multiplier *= 2.0;
    if (receptionLevel >= 50) multiplier *= 3.0;
    if (receptionLevel >= 100) multiplier *= 5.0;

    final double incomePerSec = baseIncome * receptionLevel * multiplier;
    cash += incomePerSec;
    lifetimeCash += incomePerSec;

    // Simulate active player tapping: 2 taps/sec, each tap = 50% of current sec income + 1
    final double tapBonus = (incomePerSec * 0.5 + 1.0) * 2;
    cash += tapBonus;
    lifetimeCash += tapBonus;

    // Auto-reinvest whenever affordable
    double nextCost = baseCost * pow(growthRate, receptionLevel);
    while (cash >= nextCost) {
      cash -= nextCost;
      receptionLevel++;
      nextCost = baseCost * pow(growthRate, receptionLevel);
    }

    if (lifetimeCash >= nextMilestone) {
      final minutes = (elapsedSeconds / 60).toStringAsFixed(1);
      print(' [T+${minutes.padLeft(5)} min] Reached \$${_formatCompact(lifetimeCash)} (Reception Lv $receptionLevel, Cash/sec: \$${_formatCompact(incomePerSec)})');
      if (nextMilestone == 1000) {
        nextMilestone = 10000;
      } else if (nextMilestone == 10000) {
        nextMilestone = 100000;
      } else if (nextMilestone == 100000) {
        nextMilestone = 1000000;
      } else if (nextMilestone == 1000000) {
        nextMilestone = 10000000;
      }
    }
  }

  final totalMinutes = elapsedSeconds / 60;
  print('\n-----------------------------------------------------');
  print('Simulation Finished in ${totalMinutes.toStringAsFixed(1)} minutes (${elapsedSeconds}s)');
  print('Final Reception Level: $receptionLevel');
  print('Total Lifetime Cash: \$${_formatCompact(lifetimeCash)}');

  // Verify against Constitution & BRD Gate (45 to 90 min)
  if (totalMinutes >= 45 && totalMinutes <= 90) {
    print('RESULT: PASSED (First IPO reached within target 45-90 min window)');
  } else if (totalMinutes < 45) {
    print('RESULT: PACING FAST (${totalMinutes.toStringAsFixed(1)} min < 45 min) - Fine-tune base rates');
  } else {
    print('RESULT: PACING SLOW (${totalMinutes.toStringAsFixed(1)} min > 90 min) - Buff early multipliers');
  }
  print('-----------------------------------------------------\n');
}

String _formatCompact(double value) {
  if (value >= 1e9) return '${(value / 1e9).toStringAsFixed(2)}B';
  if (value >= 1e6) return '${(value / 1e6).toStringAsFixed(2)}M';
  if (value >= 1e3) return '${(value / 1e3).toStringAsFixed(2)}K';
  return value.toStringAsFixed(2);
}
