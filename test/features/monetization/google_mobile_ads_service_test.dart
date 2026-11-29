import 'dart:async';

import 'package:ai_la_ke_gia_mao/features/monetization/data/google_ads_consent.dart';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// Use the SDK's method-channel test seam; no actual native ad requests.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:ai_la_ke_gia_mao/features/monetization/data/google_mobile_ads_service.dart';
import 'package:ai_la_ke_gia_mao/features/monetization/data/monetization_native_config.dart';
import 'package:ai_la_ke_gia_mao/features/monetization/domain/ads_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'consent denial prevents native initialization, loading and showing',
    () async {
      final consent = FakeConsent()..allowed = false;
      var calls = 0;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(instanceManager.channel, (_) async {
        calls++;
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(instanceManager.channel, null),
      );
      final service = GoogleMobileAdsService(
        const MonetizationNativeConfig(
          interstitialAdUnitId: 'test',
          rewardedAdUnitId: 'test',
          usesGoogleTestAds: true,
        ),
        consent: consent,
      );
      await service.initialize();
      expect(await service.showInterstitial(), false);
      expect(
        await service.showRewarded('a' * 64),
        RewardedAdOutcome.unavailable,
      );
      expect(calls, 0);
      expect(consent.gathered, true);
      await service.dispose();
    },
  );
  for (final failOptions in [false, true]) {
    test('await challenge options before show, failure=$failOptions', () async {
      final configured = Completer<void>();
      final loaded = Completer<RewardedAd>();
      var showCalls = 0;
      ServerSideVerificationOptions? options;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(instanceManager.channel, (call) async {
        if (call.method == 'MobileAds#initialize') {
          return InitializationStatus({});
        }
        if (call.method == 'loadRewardedAd' && !loaded.isCompleted) {
          final ad =
              instanceManager.adFor(call.arguments['adId'])! as RewardedAd;
          ad.rewardedAdLoadCallback.onAdLoaded(ad);
          loaded.complete(ad);
        }
        if (call.method == 'setServerSideVerificationOptions') {
          options = call.arguments['serverSideVerificationOptions'];
          await configured.future;
          if (failOptions) throw PlatformException(code: 'options_failed');
        }
        if (call.method == 'showAdWithoutView') showCalls++;
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(instanceManager.channel, null),
      );
      final consent = FakeConsent();
      final service = GoogleMobileAdsService(
        const MonetizationNativeConfig(
          interstitialAdUnitId: 'test-interstitial',
          rewardedAdUnitId: 'test-rewarded',
          usesGoogleTestAds: true,
        ),
        consent: consent,
      );
      await service.initialize();
      final ad = await loaded.future;
      consent.allowed = false;
      expect(
        await service.showRewarded('a' * 64),
        RewardedAdOutcome.unavailable,
      );
      expect(showCalls, 0);
      consent.allowed = true;
      final pending = service.showRewarded('a' * 64);
      await Future<void>.delayed(Duration.zero);
      expect(options?.customData, 'a' * 64);
      expect(options?.userId, isNull);
      expect(showCalls, 0);
      configured.complete();
      await Future<void>.delayed(Duration.zero);
      if (failOptions) {
        expect(await pending, RewardedAdOutcome.failed);
        expect(showCalls, 0);
      } else {
        expect(showCalls, 1);
        ad.fullScreenContentCallback!.onAdDismissedFullScreenContent!(ad);
        expect(await pending, RewardedAdOutcome.closedEarly);
      }
      await service.dispose();
    });
  }
}

class FakeConsent implements AdsConsent {
  bool allowed = true;
  bool gathered = false;
  @override
  Future<void> gather() async {
    gathered = true;
  }

  @override
  Future<bool> canRequestAds() async => allowed;
  @override
  Future<bool> privacyOptionsRequired() async => true;
  @override
  Future<void> showPrivacyOptions() async {
    allowed = false;
  }
}
