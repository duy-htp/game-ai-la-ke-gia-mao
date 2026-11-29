import 'package:ai_la_ke_gia_mao/core/config/app_config.dart';
import 'package:ai_la_ke_gia_mao/core/config/app_environment.dart';
import 'package:ai_la_ke_gia_mao/features/monetization/data/monetization_native_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MonetizationNativeConfig', () {
    test('development always uses official Android test ad units', () {
      const config = AppConfig(
        environment: AppEnvironment.development,
        admobAndroidInterstitialId: 'production-interstitial',
        admobAndroidRewardedId: 'production-rewarded',
      );

      final native = MonetizationNativeConfig.forPlatform(
        config,
        isAndroid: true,
      );

      expect(native.usesGoogleTestAds, isTrue);
      expect(
        native.interstitialAdUnitId,
        MonetizationNativeConfig.androidTestInterstitial,
      );
      expect(
        native.rewardedAdUnitId,
        MonetizationNativeConfig.androidTestRewarded,
      );
    });

    test('development always uses official iOS test ad units', () {
      const config = AppConfig(environment: AppEnvironment.staging);

      final native = MonetizationNativeConfig.forPlatform(
        config,
        isAndroid: false,
      );

      expect(native.usesGoogleTestAds, isTrue);
      expect(
        native.interstitialAdUnitId,
        MonetizationNativeConfig.iosTestInterstitial,
      );
      expect(native.rewardedAdUnitId, MonetizationNativeConfig.iosTestRewarded);
    });

    test('production rejects missing rewarded and interstitial IDs', () {
      const config = AppConfig(environment: AppEnvironment.production);

      expect(
        () => MonetizationNativeConfig.forPlatform(config, isAndroid: true),
        throwsStateError,
      );
    });

    test('production rejects official Google test unit IDs', () {
      const config = AppConfig(
        environment: AppEnvironment.production,
        admobIosInterstitialId: MonetizationNativeConfig.iosTestInterstitial,
        admobIosRewardedId: MonetizationNativeConfig.iosTestRewarded,
      );

      expect(
        () => MonetizationNativeConfig.forPlatform(config, isAndroid: false),
        throwsStateError,
      );
    });

    test('production Ads are valid without a RevenueCat key', () {
      const config = AppConfig(
        environment: AppEnvironment.production,
        admobAndroidInterstitialId: 'android-interstitial',
        admobAndroidRewardedId: 'android-rewarded',
      );

      final native = MonetizationNativeConfig.forPlatform(
        config,
        isAndroid: true,
      );

      expect(native.usesGoogleTestAds, isFalse);
      expect(native.interstitialAdUnitId, 'android-interstitial');
      expect(native.rewardedAdUnitId, 'android-rewarded');
    });

    test('production rejects a missing rewarded ID', () {
      const config = AppConfig(
        environment: AppEnvironment.production,
        admobAndroidInterstitialId: 'android-interstitial',
      );

      expect(
        () => MonetizationNativeConfig.forPlatform(config, isAndroid: true),
        throwsStateError,
      );
    });

    test('production rejects a missing interstitial ID', () {
      const config = AppConfig(
        environment: AppEnvironment.production,
        admobAndroidRewardedId: 'android-rewarded',
      );

      expect(
        () => MonetizationNativeConfig.forPlatform(config, isAndroid: true),
        throwsStateError,
      );
    });
  });
}
