import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/services/offline_simulator.dart';

/// User Story 3 tests: offline time-delta calculation, 8-hour capping and
/// time-tamper detection/rollback. All cases run headlessly with fixed clocks.
void main() {
  final base = DateTime.utc(2026, 1, 1, 12);
  final BigNumber rate = BigNumber.fromDouble(60.0); // 60 cash / second

  group('OfflineSimulator - normal progression', () {
    test('credits full earnings for a 10 minute absence', () {
      final s = OfflineSimulator.simulate(
        savedAtUtc: base,
        resumedAtUtc: base.add(const Duration(minutes: 10)),
        incomeRatePerSecond: rate,
      );
      // 60/s * 600s = 36,000
      expect(s.cappedDuration, const Duration(minutes: 10));
      expect(s.baseEarnedCash, BigNumber.fromDouble(36000.0));
      expect(s.finalEarnedCash, BigNumber.fromDouble(36000.0));
      expect(s.isEmpty, isFalse);
    });

    test('exactly 8 hours is credited in full', () {
      final s = OfflineSimulator.simulate(
        savedAtUtc: base,
        resumedAtUtc: base.add(const Duration(hours: 8)),
        incomeRatePerSecond: rate,
      );
      expect(s.cappedDuration, const Duration(hours: 8));
      // 60/s * 28,800s = 1,728,000
      expect(s.baseEarnedCash, BigNumber.fromDouble(1728000.0));
    });
  });

  group('OfflineSimulator - 8-hour cap', () {
    test('a 24 hour absence is capped to exactly 8 hours of credit', () {
      final s = OfflineSimulator.simulate(
        savedAtUtc: base,
        resumedAtUtc: base.add(const Duration(hours: 24)),
        incomeRatePerSecond: rate,
      );
      expect(s.elapsedDuration, const Duration(hours: 24));
      expect(s.cappedDuration, const Duration(hours: 8));
      expect(s.baseEarnedCash, BigNumber.fromDouble(1728000.0));
    });
  });

  group('OfflineSimulator - time tamper / rollback', () {
    test('negative delta (clock rolled back) clamps to zero earnings', () {
      final s = OfflineSimulator.simulate(
        savedAtUtc: base,
        resumedAtUtc: base.subtract(const Duration(hours: 1)),
        incomeRatePerSecond: rate,
      );
      expect(s.cappedDuration, Duration.zero);
      expect(s.finalEarnedCash.isZero, isTrue);
      expect(s.isEmpty, isTrue);
    });

    test('forward clock hack credits only monotonic elapsed time', () {
      // Wall clock advanced 24h but device uptime advanced only 60 seconds.
      final s = OfflineSimulator.simulate(
        savedAtUtc: base,
        resumedAtUtc: base.add(const Duration(hours: 24)),
        incomeRatePerSecond: rate,
        savedDeviceUptimeMs: 100000,
        resumedDeviceUptimeMs: 100000 + 60000,
      );
      expect(s.cappedDuration, const Duration(seconds: 60));
      // 60/s * 60s = 3,600 (not the 24h the hacked clock claims)
      expect(s.baseEarnedCash, BigNumber.fromDouble(3600.0));
    });

    test('detectClockTamper flags a forward clock hack', () {
      final tampered = OfflineSimulator.detectClockTamper(
        savedAtUtc: base,
        resumedAtUtc: base.add(const Duration(hours: 24)),
        savedDeviceUptimeMs: 100000,
        resumedDeviceUptimeMs: 160000, // only 60s of real uptime
      );
      expect(tampered, isTrue);
    });

    test('detectClockTamper flags a backward clock roll', () {
      final tampered = OfflineSimulator.detectClockTamper(
        savedAtUtc: base,
        resumedAtUtc: base.subtract(const Duration(minutes: 5)),
        savedDeviceUptimeMs: 100000,
        resumedDeviceUptimeMs: 100000,
      );
      expect(tampered, isTrue);
    });

    test('consistent wall clock and monotonic uptime are not flagged', () {
      final honest = OfflineSimulator.detectClockTamper(
        savedAtUtc: base,
        resumedAtUtc: base.add(const Duration(minutes: 10)),
        savedDeviceUptimeMs: 100000,
        resumedDeviceUptimeMs: 100000 + 600000,
      );
      expect(honest, isFalse);
    });
  });

  group('OfflineSimulator - custom cap', () {
    test('respects a smaller explicit offline cap', () {
      final s = OfflineSimulator.simulate(
        savedAtUtc: base,
        resumedAtUtc: base.add(const Duration(hours: 3)),
        incomeRatePerSecond: rate,
        offlineCap: const Duration(hours: 1),
      );
      expect(s.cappedDuration, const Duration(hours: 1));
      // 60/s * 3600s = 216,000
      expect(s.baseEarnedCash, BigNumber.fromDouble(216000.0));
    });
  });
}
