import 'dart:async';

const bool kAdsEnabled = bool.fromEnvironment('ENABLE_ADS', defaultValue: false);

enum SimulatedAdKind { rewarded, interstitial }

class SimulatedAdRequest {
  final SimulatedAdKind kind;
  final void Function(bool earned) onComplete;

  const SimulatedAdRequest({
    required this.kind,
    required this.onComplete,
  });
}

/// Manages AdMob policy compliance (Better Ads Standards):
/// - Never shows interstitials at app launch or mid-turn.
/// - Enforces minimum 3 completed games AND minimum 3 minutes cooldown.
/// - Uses preview simulation on Web/Debug and provides clean hooks for google_mobile_ads in release .aab.
class AdManager {
  AdManager._();
  static final AdManager instance = AdManager._();

  static const int minGamesBetweenInterstitials = 3;
  static const Duration minInterstitialCooldown = Duration(minutes: 3);

  // Replace with your live AdMob IDs before building release .aab
  static const String androidAppId = 'ca-app-pub-3940256099942544~3347511713';
  static const String androidBannerUnitId = 'ca-app-pub-3940256099942544/9214589741';
  static const String androidInterstitialUnitId = 'ca-app-pub-3940256099942544/1033173712';
  static const String androidRewardedUnitId = 'ca-app-pub-3940256099942544/5224354917';

  int _gamesSinceInterstitial = 0;
  DateTime? _lastInterstitialAt;
  void Function(SimulatedAdRequest)? _simHandler;

  void registerSimulator(void Function(SimulatedAdRequest)? handler) {
    _simHandler = handler;
  }

  Future<void> recordCompletedGameAndMaybeShowInterstitial() async {
    if (!kAdsEnabled) return;
    _gamesSinceInterstitial += 1;
    final now = DateTime.now();
    final cooldownPassed = _lastInterstitialAt == null ||
        now.difference(_lastInterstitialAt!) >= minInterstitialCooldown;

    if (_gamesSinceInterstitial < minGamesBetweenInterstitials || !cooldownPassed) {
      return;
    }

    _gamesSinceInterstitial = 0;
    _lastInterstitialAt = now;

    if (_simHandler != null) {
      final completer = Completer<void>();
      _simHandler!(
        SimulatedAdRequest(
          kind: SimulatedAdKind.interstitial,
          onComplete: (_) => completer.complete(),
        ),
      );
      return completer.future;
    }
  }

  Future<bool> showRewardedAd() async {
    if (!kAdsEnabled) return true;
    if (_simHandler != null) {
      final completer = Completer<bool>();
      _simHandler!(
        SimulatedAdRequest(
          kind: SimulatedAdKind.rewarded,
          onComplete: (earned) => completer.complete(earned),
        ),
      );
      return completer.future;
    }
    return true;
  }
}
