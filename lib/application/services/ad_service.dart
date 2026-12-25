import 'dart:async';

/// Result of a rewarded-ad request (User Story 6, FR-050).
enum AdResult {
  /// Player earned the reward (watched to completion).
  earned,

  /// Player skipped or dismissed before completion — no reward.
  skipped,

  /// Ad network had nothing to serve or the SDK failed — no reward.
  failed,
}

/// Abstract contract for a rewarded-video ad provider.
///
/// The game never depends on a concrete SDK directly (Constitution Principle I:
/// testable without platform services). Production wiring targets
/// `google_mobile_ads`; tests and the debug/offline fallback inject a mock that
/// resolves immediately. Ethical principle: calling [showRewarded] is 100%
/// opt-in by the player; there are no forced interstitials.
abstract class IAdService {
  /// Shows a rewarded video; resolves with [AdResult.earned] only when the
  /// viewer completes. The future must never hang indefinitely.
  Future<AdResult> showRewarded({String placementId = 'default'});

  /// True when the ad SDK is loaded and ready to serve. UI can dim/disable the
  /// "Watch Ad" button when false.
  bool get isReady;
}

/// Offline/test fallback that always reports "ready" and simulates a successful
/// completion after an optional artificial delay. No network or SDK needed.
class MockAdService implements IAdService {
  final Duration simulatedLatency;
  final AdResult forcedResult;

  const MockAdService({
    this.simulatedLatency = Duration.zero,
    this.forcedResult = AdResult.earned,
  });

  @override
  bool get isReady => true;

  @override
  Future<AdResult> showRewarded({String placementId = 'default'}) async {
    if (simulatedLatency > Duration.zero) {
      await Future<void>.delayed(simulatedLatency);
    }
    return forcedResult;
  }
}

/// Riverpod-facing provider factory placeholder: the real binding to
/// `google_mobile_ads` is registered at app bootstrap (main.dart) once the
/// platform plugin is linked. Until then every consumer falls through to
/// [MockAdService], keeping the app fully playable without an SDK.
const IAdService defaultAdService = MockAdService();
