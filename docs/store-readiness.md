# M19 — Store readiness (DRAFT / NOT RUN)

VI/EN copy: `docs/store/metadata.*.md`; privacy, terms, community drafts:
`docs/legal/`. Public deletion source: `apps/public-release/`. Nothing hosted/submitted.
No public matchmaking, voice/chat, external push, completed audio, extra game modes,
subscriptions or paid coins are advertised. Remove Ads wording must match final provider acceptance.

## Official requirements and limits

Reference inventory, checked at source-preparation time, **verify again in M20**:
- [Google user data](https://support.google.com/googleplay/android-developer/answer/10144311)
- [Google deletion requirements](https://support.google.com/googleplay/android-developer/answer/13327111)
- [Apple review guidelines](https://developer.apple.com/app-store/review/guidelines/)
- [Apple deletion guidance](https://developer.apple.com/support/offering-account-deletion-in-your-app/)
- [Play listing](https://support.google.com/googleplay/android-developer/answer/9859152)
- [App Store app information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/)

Working character budgets requiring current Console confirmation: Play name30,
short80, full4000; Apple name30/subtitle30, description4000, promotional170, keywords100,
release notes4000. Validate actual localized strings, character counting, screenshot
sizes, age/content ratings, SDK target/API requirements and privacy-manifest requirements
at submission time. These are planning budgets, not certification of current eligibility.
Apple/Google policies require more than freezing an account: retained personal data,
external request flow and deletion completeness must pass final review. User-generated
names/clues require moderation enforcement, not merely a reports queue.

## Source-grounded disclosure worksheet

| Application / backend category | Linked to identity? | Purpose / storage | Draft Play / Apple mapping | Unknowns / evidence required |
|---|---|---|---|---|
| Supabase guest/Google UID, sessions, identity metadata | Yes | Auth and session persistence | User IDs; possible email/name if provider supplies them | Inspect configured scopes/Auth fields; provider retention and subprocessors |
| Display name/avatar/public code | Yes | Profiles/social lookup | Personal info/user IDs/user content | Name may be pseudonym; cannot claim anonymous |
| Room/membership/clues/votes/results/stats | Yes | Authoritative game engine/history | App activity / gameplay / user content | Retention, visibility, safety review |
| Friends/blocks/requests/invitations/notices | Yes | Social graph and preference controls | App activity / social relationships | Default opt-outs; deletion both ends |
| Reports/internal review/audit | Yes | Moderation/security/admin accountability | User content / app activity | Approved retention, reviewer access, old name snapshots |
| Coins/cosmetic receipts/SSV IDs | Yes | Game transactions and deduplication | Purchase/activity classification to confirm | Virtual vs real purchase definitions in current forms |
| Remove Ads transaction references/entitlement | Yes | RevenueCat/store verification and refunds | Purchase history | Current SDK collection/default diagnostics, restoration policy |
| AdMob / UMP | Potentially | Advertising/consent/SSV | Advertising identifiers/device data/activity: UNKNOWN until SDK audit | Consent region/settings, mediation, IDFA/AAID, tracking flags, ATT |
| Local presentation preferences | Device-local | Language/motion/haptics/intro | Not uploaded by this app | OS backups, SharedPreferences privacy manifest |
| Typed local diagnostics (max50) | No UID stored by feature | Device memory; explicit manual copy | Diagnostics only if user shares | Server/CDN/Auth/provider logs are a separate inventory |
| Support request contents | Depends on user | Manual channel not yet configured | Support/user content | Operator/contact, consent/process, retention, access |

Draft mappings are not selections to submit. Inventory exact pinned SDK versions in
pubspec.lock/Package.resolved, merged manifests and built privacy manifests during M20.
Transport: production URLs require HTTPS; do not claim end-to-end encryption or certify
at-rest controls without provider/environment evidence. Backups may retain deleted data;
approved restoration suppression/re-deletion procedure is required.

## Android / iOS packaging inventory

Both identifiers remain `com.duyhtp.ailakegiamao`. Label is AI LÀ KẺ GIẢ MẠO?.
Version name/build come from Flutter package metadata; M19 native channel reads actual
Android PackageInfo / iOS Bundle values. Minimum-supported comparisons use numeric builds;
iOS release build policy must use monotonically increasing integer CFBundleVersion.

Android source manifest explicitly requests INTERNET, uses MAIN/LAUNCHER and PROCESS_TEXT
query. Inventory merged SDK AD_ID/network/etc declarations in M20; no blanket claim of no
other permissions. No microphone/camera/contacts/location permission added. Release Gradle
requires real AdMob App ID and private signing properties/keystore, never debug fallback.
`android/key.properties.example` has placeholders; private file/keystore ignored.

Info.plist declares Google reversed-client URL scheme, AdMob identifier, version placeholders,
portrait support. No new usage descriptions or permissions invented. Repository has no app-owned
PrivacyInfo.xcprivacy yet; inspect SDK manifests and required-reason API usage before creating a
truthful final manifest. ATT applicability depends on actual tracking/advertising configuration:
not automatically required or unnecessary. No ATT prompt currently implemented by M19; if tracking
requires ATT, approved UX/native configuration and physical-device verification block release.
Existing UMP remains unchanged. Signing/provisioning, team, certificates, archive/export and
store IDs are owner-provided; no certificates created or builds run.

## Branding inventory

| Asset | Current source | Release status |
|---|---|---|
| Palette/logo presentation | M18 PartyBrand, navy/purple/gold tokens | Source present; final branding approval needed |
| iOS app icon | Assets.xcassets/AppIcon.appiconset | Inspected1024 image is Flutter placeholder — BLOCKED replacement |
| Android launcher | mipmap PNGs | Existing files, final branded/adaptive icon audit needed |
| Android adaptive icon | No dedicated foreground/background source found | BLOCKED original approved artwork |
| Native splash | launch_background.xml / LaunchScreen storyboard | Existing platform foundation; final branded treatment pending |
| Avatars/cosmetics/achievements | Existing code/catalog asset references and icons | Inventory usage/license/final artwork approval in M20 |
| Store screenshots | None captured in M19 | NOT RUN; actual release-candidate screens only |
| Play feature graphic/promos | No approved release artwork | BLOCKED |
| Audio | M18 NoopSoundEffects | Silent; no production sound claim; approved/licensed assets absent |

Capture M20 screenshots on actual Android/iOS builds in both languages, safe fixture identities,
small/large devices as required. Cover home/private lobby, non-secret gameplay illustration with
consenting fixture accounts, profile/cosmetics and controls. Avoid actual credentials, user reports,
private role/word leakage or staged images presented as running-app screenshots. Record device,
build, locale, dimensions and asset license/approval evidence. Do not download unlicensed art.

## Publication blockers

Operator/legal review, real contacts/hosted Privacy/Terms/deletion/support URLs, deletion retention
and verified external support procedure, audience/age rating, enforceable UGC moderation, SDK
privacy/ATT/consent decisions, release signing/OAuth SHA-1, store products/webhooks/SSV configuration,
original branded icons/graphics/screenshots and complete M20 evidence. No store submission in M19.
