import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';

abstract interface class AdsConsent {
  Future<void> gather();
  Future<bool> canRequestAds();
  Future<bool> privacyOptionsRequired();
  Future<void> showPrivacyOptions();
}

class GoogleAdsConsent implements AdsConsent {
  Future<void>? _gathering;

  @override
  Future<void> gather() => _gathering ??= _gather();

  Future<void> _gather() async {
    final complete = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) {
        if (!complete.isCompleted) complete.complete();
      }),
      (_) {
        // UMP may retain usable consent from a previous session. The caller
        // still checks canRequestAds; errors never imply permission.
        if (!complete.isCompleted) complete.complete();
      },
    );
    await complete.future;
  }

  @override
  Future<bool> canRequestAds() => ConsentInformation.instance.canRequestAds();

  @override
  Future<bool> privacyOptionsRequired() async =>
      await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
      PrivacyOptionsRequirementStatus.required;

  @override
  Future<void> showPrivacyOptions() async {
    final complete = Completer<void>();
    ConsentForm.showPrivacyOptionsForm((error) {
      if (error == null) {
        complete.complete();
      } else {
        complete.completeError(StateError('privacy_options_unavailable'));
      }
    });
    await complete.future;
  }
}
