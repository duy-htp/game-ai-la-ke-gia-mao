import 'dart:io';

import '../../../core/config/app_config.dart';

class MonetizationNativeConfig {
  const MonetizationNativeConfig({
    required this.interstitialAdUnitId,
    required this.rewardedAdUnitId,
    required this.usesGoogleTestAds,
  });

  static const androidTestAppId = 'ca-app-pub-3940256099942544~3347511713';
  static const iosTestAppId = 'ca-app-pub-3940256099942544~1458002511';
  static const androidTestInterstitial =
      'ca-app-pub-3940256099942544/1033173712';
  static const iosTestInterstitial = 'ca-app-pub-3940256099942544/4411468910';
  static const androidTestRewarded = 'ca-app-pub-3940256099942544/5224354917';
  static const iosTestRewarded = 'ca-app-pub-3940256099942544/1712485313';

  factory MonetizationNativeConfig.forCurrentPlatform(AppConfig config) {
    final isAndroid = Platform.isAndroid;
    if (!isAndroid && !Platform.isIOS) {
      throw UnsupportedError('Mobile monetization requires Android or iOS');
    }
    return MonetizationNativeConfig.forPlatform(config, isAndroid: isAndroid);
  }

  factory MonetizationNativeConfig.forPlatform(
    AppConfig config, {
    required bool isAndroid,
  }) {
    if (!config.isProduction) {
      return MonetizationNativeConfig(
        interstitialAdUnitId: isAndroid
            ? androidTestInterstitial
            : iosTestInterstitial,
        rewardedAdUnitId: isAndroid ? androidTestRewarded : iosTestRewarded,
        usesGoogleTestAds: true,
      );
    }
    final interstitial = isAndroid
        ? config.admobAndroidInterstitialId
        : config.admobIosInterstitialId;
    final rewarded = isAndroid
        ? config.admobAndroidRewardedId
        : config.admobIosRewardedId;
    if (interstitial.isEmpty ||
        rewarded.isEmpty ||
        interstitial.startsWith('ca-app-pub-3940256099942544/') ||
        rewarded.startsWith('ca-app-pub-3940256099942544/')) {
      throw StateError('Production Ads configuration is incomplete');
    }
    return MonetizationNativeConfig(
      interstitialAdUnitId: interstitial,
      rewardedAdUnitId: rewarded,
      usesGoogleTestAds: false,
    );
  }

  final String interstitialAdUnitId;
  final String rewardedAdUnitId;
  final bool usesGoogleTestAds;
}
