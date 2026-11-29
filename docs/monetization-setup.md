# Monetization external setup

M11 implements the authority boundary, UI, adapters and local test path. No live
provider configuration has been claimed or committed. M12 mobile development uses official Google test ad units; missing purchase
configuration leaves purchases unavailable.

## Product and identity

- Non-consumable product ID: `ai_la_ke_gia_mao_remove_ads`.
- RevenueCat entitlement ID: `remove_ads`.
- RevenueCat App User ID must be the authenticated Supabase `auth.uid()`, never
  username/avatar. Guest identity linking preserves that UID; no account data
  transfer or deletion is part of this implementation.
- Remove Ads suppresses interstitial/display ads only. Optional rewarded ads
  remain available by explicit user choice.

## AdMob checklist (pending)

- Create separate Android and iOS AdMob apps.
- Create one interstitial and one rewarded unit per platform.
- Configure provider-approved test IDs/test devices for development/staging.
- Supply `ADMOB_ANDROID_APP_ID`, `ADMOB_IOS_APP_ID`, platform interstitial and
  rewarded IDs through environment configuration.
- Add native app IDs only after receiving real values; do not fabricate them.
- Configure rewarded server-side verification to a trusted endpoint that calls
  `process_verified_ad_reward` with a unique verified event ID.
- Validate load/show/dismiss/reload, background callbacks and non-personalized
  consent behavior on physical devices.

## Store and RevenueCat checklist (pending)

- Create the same non-consumable product in App Store Connect and Google Play.
- Create RevenueCat iOS/Android apps, import products, attach both to the
  `remove_ads` entitlement and configure sandbox accounts.
- Supply only provider-designated public mobile SDK keys through
  `REVENUECAT_PUBLIC_SDK_KEY`; never ship secret/store credentials.
- Ads and purchase availability are validated independently. A missing
  `REVENUECAT_PUBLIC_SDK_KEY` leaves purchase/product/restore unavailable but
  does not disable otherwise valid production Ads configuration.
- Deploy `revenuecat-webhook`, set `REVENUECAT_WEBHOOK_AUTH`, and configure the
  RevenueCat Authorization header. Supabase injects service-role credentials
  server-side; they must never enter Flutter.
- Test purchase, cancellation, restore, reinstall/restore, refund/revoke,
  duplicate and out-of-order webhook delivery.

## Privacy and readiness

Only stable game user ID, product/entitlement identifiers and minimal provider
event metadata cross the monetization boundary. Keywords, roles, clues, votes,
receipts and full webhook payloads are not logged. Raw receipts are not stored
in Flutter. Consent/ATT/store compliance and production SSV remain M12 device
and provider-console validation work, not completed compliance claims.

| Path | Development | Provider sandbox | Production |
|---|---|---|---|
| Ads | Fake/unavailable adapter | Test ad units | Pending IDs/consent review |
| Purchase | Deterministic fake/unavailable adapter | Store + RevenueCat sandbox | Pending console approval |
| Entitlement | Local verified-event RPC tests | Signed/authenticated webhook | Pending deployment |
| Reward | Local service-role verifier tests | Provider SSV | Pending endpoint setup |

## M12 native verification record — 2026-09-28

- Toolchain audit: Flutter 3.47.5, Dart 3.13.4, Xcode 27.0,
  CocoaPods 1.17.0, Android SDK 36.0.0 and CMake 3.22.1. `flutter
  doctor -v` reported no issues.
- Android: Pixel 8 Android 16/API 36 ARM64 emulator. Debug APK built,
  installed and launched against local Supabase. Google Mobile Ads logged that
  both requests came from a test device. The official rewarded test ad loaded
  and displayed. After the SDK reported reward completion, the profile remained
  at 0 coins and 3/3 remaining (historical M11 limit, superseded by M12 10/day)
  because no trusted SSV event reached the backend;
  this confirms the client callback does not mint currency.
- iOS: iPhone 18 Pro/iOS 27 simulator. The app built and launched against local
  Supabase from a clean temporary checkout. The repository's current location
  is managed by macOS File Provider, which adds `com.apple.FinderInfo` and
  `com.apple.fileprovider.fpfs#P` to the generated `Flutter.framework` directory
  and makes ad-hoc simulator codesign fail. A clean `/private/tmp` build passes;
  no signing or macOS security mechanism was disabled.
- RevenueCat remained intentionally unavailable because no provider public SDK
  key or store product exists in local configuration. No purchase, restore or
  entitlement claim was made.

Still blocked on external setup: production AdMob app/unit IDs, rewarded SSV
endpoint configuration, RevenueCat public mobile keys/project, App Store Connect
and Google Play non-consumable products, provider webhook secret/deployment,
sandbox tester accounts and production signing. These values must not be added
until created in their respective provider consoles.

Production Android builds require `ADMOB_ANDROID_APP_ID` as a Gradle property;
production iOS Release/archive builds require `ADMOB_IOS_APP_ID` as an Xcode
build setting. Both native boundaries reject missing configuration, and iOS
also rejects Google's official test App ID. Dart receives the rewarded and
interstitial IDs through the corresponding `--dart-define` values. Non-production
builds continue to force Google's official test App IDs and ad-unit IDs.


## M12 rewarded SSV — current rule

+50 coins per verified eligible reward; maximum **10 successful grants per user
per UTC processing day**, hence **500 rewarded coins/day**. Only `granted` ledger
entries count. A persisted `daily_limit_reached` transaction stays rejected on
next-day retry; a new valid event may grant then.

Implementation and deployment runbook: `docs/admob-ssv.md`. The new migration
replaces both state/grant functions, preserving the deployed M11 migration.
Flutter obtains an authenticated opaque challenge (60 minutes), awaits native
SSV options, then shows the ad. Client completion never grants coins; up to six
state/profile reads at two-second intervals reconcile delayed server callbacks.
Backend state supplies the maximum/used/remaining/eligibility values.

## M12 completion follow-up

UMP gates native ad requests and exposes required privacy options in Profile.
RevenueCat webhook now scopes app/environment/product and handles non-consumable
refund/reversal explicitly. Configure `REVENUECAT_APP_IDS` and
`REVENUECAT_WEBHOOK_ENVIRONMENT` alongside the server-only webhook auth secret.
Keep purchases with their original RevenueCat App User ID; TRANSFER is rejected
for operational review. Apply the new entitlement-sources migration after SSV;
refund of one source must not revoke another active purchase. See
`docs/m12-m13-handoff.md` for release blockers and M13 preparation.

Reference semantics: https://www.revenuecat.com/docs/integrations/webhooks/event-types-and-fields
Consent integration: https://developers.google.com/admob/flutter/privacy
