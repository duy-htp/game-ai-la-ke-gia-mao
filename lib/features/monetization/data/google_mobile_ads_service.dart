import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../domain/ads_service.dart';
import 'monetization_native_config.dart';
import 'google_ads_consent.dart';

class GoogleMobileAdsService implements AdsService, AdsPrivacyControls {
  GoogleMobileAdsService(this._config, {AdsConsent? consent})
    : _consent = consent ?? GoogleAdsConsent();
  final AdsConsent _consent;
  bool _disposed = false;
  int _generation = 0;
  Future<void>? _initializing;
  final MonetizationNativeConfig _config;
  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;
  bool _loadingInterstitial = false;
  bool _loadingRewarded = false;
  bool _showing = false;

  @override
  Future<void> initialize() => _initializing ??= _initialize();

  Future<void> _initialize() async {
    await _consent.gather();
    if (_disposed || !await _consent.canRequestAds()) return;
    await MobileAds.instance.initialize();
    unawaited(_loadInterstitial());
    unawaited(_loadRewarded());
  }

  @override
  Future<void> identify(String authenticatedUserId) async {
    // Reward recipient binding is supplied by a one-time server challenge at show.
  }

  Future<void> _loadInterstitial() async {
    if (_disposed || !await _consent.canRequestAds()) return;
    if (_loadingInterstitial || _interstitial != null) return;
    final generation = _generation;
    _loadingInterstitial = true;
    final completer = Completer<void>();
    await InterstitialAd.load(
      adUnitId: _config.interstitialAdUnitId,
      request: const AdRequest(nonPersonalizedAds: true),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          if (_disposed || generation != _generation) {
            ad.dispose();
          } else {
            _interstitial = ad;
          }
          _loadingInterstitial = false;
          completer.complete();
        },
        onAdFailedToLoad: (_) {
          _loadingInterstitial = false;
          completer.complete();
        },
      ),
    );
    return completer.future;
  }

  Future<void> _loadRewarded() async {
    if (_disposed || !await _consent.canRequestAds()) return;
    if (_loadingRewarded || _rewarded != null) return;
    final generation = _generation;
    _loadingRewarded = true;
    final completer = Completer<void>();
    await RewardedAd.load(
      adUnitId: _config.rewardedAdUnitId,
      request: const AdRequest(nonPersonalizedAds: true),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) async {
          if (_disposed || generation != _generation) {
            ad.dispose();
          } else {
            _rewarded = ad;
          }
          _loadingRewarded = false;
          completer.complete();
        },
        onAdFailedToLoad: (_) {
          _loadingRewarded = false;
          completer.complete();
        },
      ),
    );
    return completer.future;
  }

  @override
  Future<bool> showInterstitial() async {
    if (_disposed || _showing || !await _consent.canRequestAds()) return false;
    final ad = _interstitial;
    if (ad == null) {
      unawaited(_loadInterstitial());
      return false;
    }
    _interstitial = null;
    _showing = true;
    final completer = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (value) {
        value.dispose();
        _showing = false;
        unawaited(_loadInterstitial());
        if (!completer.isCompleted) completer.complete(true);
      },
      onAdFailedToShowFullScreenContent: (value, _) {
        value.dispose();
        _showing = false;
        unawaited(_loadInterstitial());
        if (!completer.isCompleted) completer.complete(false);
      },
    );
    try {
      await ad.show();
    } catch (_) {
      ad.dispose();
      _showing = false;
      unawaited(_loadInterstitial());
      if (!completer.isCompleted) completer.complete(false);
    }
    return completer.future;
  }

  @override
  Future<RewardedAdOutcome> showRewarded(String challenge) async {
    if (_disposed ||
        _showing ||
        !await _consent.canRequestAds() ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(challenge)) {
      return RewardedAdOutcome.unavailable;
    }
    final ad = _rewarded;
    if (ad == null) {
      unawaited(_loadRewarded());
      return RewardedAdOutcome.unavailable;
    }
    _rewarded = null;
    _showing = true;
    var earned = false;
    final completer = Completer<RewardedAdOutcome>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (value) {
        value.dispose();
        _showing = false;
        unawaited(_loadRewarded());
        if (!completer.isCompleted) {
          completer.complete(
            earned
                ? RewardedAdOutcome.completed
                : RewardedAdOutcome.closedEarly,
          );
        }
      },
      onAdFailedToShowFullScreenContent: (value, _) {
        value.dispose();
        _showing = false;
        unawaited(_loadRewarded());
        if (!completer.isCompleted) {
          completer.complete(RewardedAdOutcome.failed);
        }
      },
    );
    try {
      await ad.setServerSideOptions(
        ServerSideVerificationOptions(customData: challenge),
      );
      await ad.show(onUserEarnedReward: (_, _) => earned = true);
    } catch (_) {
      ad.dispose();
      _showing = false;
      unawaited(_loadRewarded());
      if (!completer.isCompleted) {
        completer.complete(RewardedAdOutcome.failed);
      }
    }
    return completer.future;
  }

  @override
  Future<bool> privacyOptionsRequired() async {
    await _consent.gather();
    return _consent.privacyOptionsRequired();
  }

  @override
  Future<bool> showPrivacyOptions() async {
    if (_disposed || _showing) return false;
    _showing = true;
    _generation++;
    _interstitial?.dispose();
    _rewarded?.dispose();
    _interstitial = null;
    _rewarded = null;
    try {
      await _consent.showPrivacyOptions();
      _initializing = null;
      await initialize();
      return true;
    } catch (_) {
      return false;
    } finally {
      _showing = false;
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _generation++;
    _interstitial?.dispose();
    _rewarded?.dispose();
    _interstitial = null;
    _rewarded = null;
  }
}
