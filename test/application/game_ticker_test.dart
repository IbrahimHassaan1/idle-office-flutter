import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/application/game_loop/game_ticker.dart';

void main() {
  group('GameTicker Lifecycle & Determinism', () {
    test('initializes in stopped state', () {
      final ticker = GameTicker();
      expect(ticker.isRunning, isFalse);
    });

    test('manual tick dispatches delta time to listeners', () {
      final ticker = GameTicker();
      double accumulatedDt = 0.0;
      int tickCount = 0;

      ticker.addListener((dt) {
        accumulatedDt += dt;
        tickCount++;
      });

      ticker.manualTick(0.1);
      ticker.manualTick(0.1);
      ticker.manualTick(0.2);

      expect(tickCount, equals(3));
      expect(accumulatedDt, closeTo(0.4, 1e-6));
    });

    test('start and pause controls running state', () {
      final ticker = GameTicker();
      ticker.start();
      expect(ticker.isRunning, isTrue);

      ticker.pause();
      expect(ticker.isRunning, isFalse);

      ticker.dispose();
    });
  });
}
