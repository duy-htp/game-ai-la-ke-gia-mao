import 'package:flutter_riverpod/flutter_riverpod.dart';

enum RewardedAdOutcome { completed, closedEarly, unavailable, failed }

abstract interface class AdsService {
  Future<void> initialize();
  Future<void> identify(String authenticatedUserId);
  Future<bool> showInterstitial();
  Future<RewardedAdOutcome> showRewarded(String challenge);
  Future<void> dispose();
}

class UnavailableAdsService implements AdsService {
  const UnavailableAdsService();
  @override
  Future<void> initialize() async {}
  @override
  Future<void> identify(String authenticatedUserId) async {}
  @override
  Future<bool> showInterstitial() async => false;
  @override
  Future<RewardedAdOutcome> showRewarded(String challenge) async =>
      RewardedAdOutcome.unavailable;
  @override
  Future<void> dispose() async {}
}

final adsServiceProvider = Provider<AdsService>(
  (ref) => const UnavailableAdsService(),
);

abstract interface class AdsPrivacyControls {
  Future<bool> privacyOptionsRequired();
  Future<bool> showPrivacyOptions();
}

final adsPrivacyRequiredProvider = FutureProvider<bool>((ref) async {
  final ads = ref.watch(adsServiceProvider);
  if (ads is! AdsPrivacyControls) return false;
  try {
    return await (ads as AdsPrivacyControls).privacyOptionsRequired();
  } catch (_) {
    return false;
  }
});
