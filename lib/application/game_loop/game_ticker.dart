import 'dart:async';

typedef TickCallback = void Function(double dt);

/// High-frequency decoupled simulation tick loop running at 10 Hz (100ms intervals).
/// Completely headless-friendly, supporting manual stepping for deterministic testing.
class GameTicker {
  final int intervalMs;
  Timer? _timer;
  bool _isRunning = false;
  final List<TickCallback> _listeners = [];

  GameTicker({this.intervalMs = 100});

  bool get isRunning => _isRunning;

  void addListener(TickCallback callback) {
    _listeners.add(callback);
  }

  void removeListener(TickCallback callback) {
    _listeners.remove(callback);
  }

  void start() {
    if (_isRunning) return;
    _isRunning = true;
    final dt = intervalMs / 1000.0;
    _timer = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
      _dispatchTick(dt);
    });
  }

  void pause() {
    _isRunning = false;
    _timer?.cancel();
    _timer = null;
  }

  /// Manually step the simulation by [dt] seconds (for headless tests & fast-forward)
  void manualTick(double dt) {
    _dispatchTick(dt);
  }

  void _dispatchTick(double dt) {
    for (final listener in List.of(_listeners)) {
      listener(dt);
    }
  }

  void dispose() {
    pause();
    _listeners.clear();
  }
}
