# M20.A — Baseline & configuration readiness

Ngày kiểm kê: 2026-12-02. **READY WITH REQUIRED ACTIONS** — chỉ hoàn tất kiểm kê M20.A;
không chứng nhận release-ready và không cho phép tự chạy M20.B.

## 1. Baseline và bảo toàn source

- Root/pwd: `/Users/duythanhphuongduy/Developer/game-ai-la-ke-gia-mao`; root có quyền ghi
  theo sandbox và `test -w .`; không tạo file thử, không dùng workspace Documents.
- Branch `develop`; HEAD `a6e233ffc2d25e2f372baccfb1c11175aad20717` (`a6e233f M19`).
- Trước M20.A: 357 tracked files, staged=0, unstaged=0, untracked=0; diff statistics=0.
  Đây là checkpoint đã commit sẵn, không phải commit do M20.A tạo.
- 21 migration, 31 tài liệu trong docs, 38 Flutter test files; inventory chi tiết bên dưới.
- Generated localization được track: `lib/l10n/app_localizations.dart`,
  `app_localizations_en.dart`, `app_localizations_vi.dart`; nguồn `app_en.arb`, `app_vi.arb`.
- Lockfiles: `pubspec.lock`, `apps/admin-web/package-lock.json`, hai `Package.resolved`
  trong Runner.xcworkspace và Runner.xcodeproj/project.xcworkspace (xcshareddata/swiftpm).
- Không thấy ignored implementation trong lib/, test/, supabase/migrations/,
  supabase/functions/, apps/admin-web/src/, docs/ khi kiểm kê Git ignored.
  Generated build/cache/node_modules/ephemeral không được coi là source bị mất.
- Cuối M20.A chỉ thêm báo cáo này và sửa acceptance-plan, deferred-validation, roadmap.
  Không thay runtime, migration, tests, lockfiles hoặc cấu hình riêng.

Bảo toàn trước B: ghi lại HEAD + `git status --short`, `git diff --stat`,
`git diff --cached --stat`, danh sách untracked và SHA-256 migration ở báo cáo này.
Checkpoint source M1–19 đã nằm ở HEAD; tài liệu M20.A chưa commit. Chưa tạo backup,
archive, stash, commit hoặc remote copy. Nếu chủ sản phẩm muốn backup, cần duyệt trước:
chỉ archive danh sách tracked và untracked implementation được review; loại
`config/*.local.json`, `.env*` (giữ example đã rà soát), OAuth.local.xcconfig,
key.properties, *.jks/*.keystore/*.p12/*.mobileprovision, .git credential/config,
.supabase/.temp, local DB volumes/dumps, logs, node_modules, .dart_tool, build,
Flutter ephemeral và mọi token/credential. Không coi archive code là backup dữ liệu.
Khôi phục an toàn: tạo bản sao kiểm tra ở thư mục mới từ checkpoint đã duyệt,
đối chiếu checksum/diff, đưa từng sửa đổi cần thiết trở lại bằng forward patch;
không reset/restore đè workspace đang làm. Cấu hình riêng được chủ sở hữu phục hồi
qua secret storage riêng, không copy vào source archive.

## 2. Toolchain và dependencies

| Thành phần | Bằng chứng thực tế | Kết luận |
|---|---|---|
| macOS / CPU / Git | 26.6.2 (25G83), arm64; Git 2.54.0 Apple Git-157 | PRESENT |
| Flutter / Dart | doctor: stable 3.47.5 / 3.13.4, no issues found | Phù hợp lock Dart >=3.13.4 <4 và Flutter >=3.47 |
| Xcode / Pods | 27.0 (27A266a); CocoaPods 1.17.0 | PRESENT; chưa build |
| Java | shell OpenJDK23.0.2; Flutter doctor dùng Android Studio JBR25.0.3 | Hai JDK khác nhau; pin JDK thực chạy khi C build |
| Android | SDK platforms34/36/37.0; build-tools36.0.0; platform-tools37.0.1 | Doctor licenses accepted |
| Native build | Gradle wrapper9.3.1; AGP9.1.0; Kotlin2.4.0; minSdk24; Java source/target17 | Chưa chứng minh Gradle/plugin compatibility bằng build |
| NDK / CMake | NDK28.2.13676358; CMake3.22.1 trong Android SDK, không trên PATH | PRESENT |
| Node / npm | v23.7.0 /11.17.0 | Engine Vite cho phép; README khuyên LTS22.12+; chưa đổi Node |
| Docker / Compose | daemon & CLI27.4.0; Compose2.31.0-desktop.2 | READY, stack local đang chạy; dữ liệu chưa được phép hủy |
| Supabase CLI | không trên PATH; cache npm có2.118.0 và2.121.0, --version chạy được | Chọn cố định2.121.0 cho B, không dùng latest không pin |
| Deno | không trên PATH; cache npm có2.9.6, V8 15.0.245.2, TS6.0.3 | READY qua executable hiện có; không cần cài |

Doctor ban đầu bị sandbox chặn ghi Flutter SDK cache; Docker socket bị chặn.
Đã chạy lại kiểm tra với quyền được công cụ chấp thuận và thành công. Supabase
--version cũng cần ghi metadata telemetry local, đã kiểm tra lại thành công.
Không sửa PATH/shell, không cài tool, không resolve deps/build/test.

Deno dùng `$HOME/.npm/_npx/05b6ef7b13673c57/node_modules/.bin/deno`.
Supabase2.121.0 dùng `$HOME/.npm/_npx/aa8e5c70f9d8d161/node_modules/.bin/supabase`.
Đường cache có thể bị dọn: kiểm tra executable/version lại đầu B. Có thể dùng biến
`M20_DENO`/`M20_SUPABASE` tạm cho shell, không sửa HOME/PATH cấu hình hệ thống.
.zshrc không nhắc Deno; không tìm thấy ~/.deno/bin/deno hoặc Homebrew bin/deno.
Nếu cache mất, đề nghị cài npm package pin version theo convention đã có, chỉ sau duyệt.

Flutter direct dependencies giữ constraints trong pubspec: Riverpod3.4.3,
go_router18.0.1, intl0.20.3, supabase_flutter2.17.2, shared_preferences2.5.5,
uuid4.6.0, google_mobile_ads9.1.0, purchases_flutter10.13.2, google_sign_in7.2.0.
Không nâng package. Admin lock thực tế: Vue3.5.46, Vite7.3.8, plugin-vue6.0.11,
TypeScript5.9.3, Vitest3.2.7; node_modules có sẵn nhưng chưa xác minh toàn bộ
installed tree khớp lock. Vite/plugin yêu cầu ^20.19.0 hoặc >=22.12.0,
Vitest ^18 hoặc ^20 hoặc >=22; Node hiện tại thỏa numeric engines.

iOS dùng Swift Package Manager (doctor bật, generated Package.swift hiện có),
deployment target15.0, Swift tools5.9; **không có Podfile/Podfile.lock không tự động là lỗi**.
Hai Swift lock có cùng pins: GoogleSignIn9.2.0, Google Mobile Ads13.10.0,
UMP3.1.0, Purchases iOS5.90.2/hybrid19.3.1, AppAuth2.1.0 cùng transitive packages.
Cần native compile/SDK disclosure ở C/F, không suy luận từ doctor.
Edge dùng local TS modules/Web APIs/Deno env/serve; cấu hình duy nhất
`supabase/functions/admob-ssv/deno.json` strict, task `deno test --allow-env *_test.ts`.
Chưa có Deno lock trong tracked source; chưa xác minh parity runtime local/cloud.

## 3. Environment và configuration matrix (không chứa giá trị)

PRESENT chỉ nghĩa tồn tại, không chứng minh provider/project/signing đúng.

| Nhóm | Hiện trạng | Việc cần trước release |
|---|---|---|
| Production Supabase URL/public key | PRESENT trong production.local.json | UNVERIFIED project ownership/provider config |
| Local Supabase | PRESENT Docker stack11 containers | UNVERIFIED disposable data/isolation; không dùng production JSON cho tests |
| Development/staging templates | PRESENT; placeholder public | Không phải môi trường đã provision |
| staging.local.json / development.local.json | MISSING | Tạo riêng khi được duyệt, không copy production credential |
| production.local.json | PRESENT, ignored,0600 | Giữ riêng; không in contents |
| OAuth.local.xcconfig | PRESENT, ignored,0600 | iOS scheme/provider correctness UNVERIFIED |
| Google web/iOS/reversed IDs | PRESENT trong local JSON | UNVERIFIED provider và native mapping |
| Google Android OAuth / SHA-1 debug & release | UNVERIFIED ngoài source | Dashboard/fingerprint acceptance cần chủ sở hữu |
| AdMob Android/iOS App IDs, rewarded/interstitial IDs | PRESENT | UNVERIFIED thật/test/ownership; không coi live-ready |
| SSV callback/allowlist, UMP configuration | UNVERIFIED server/dashboard | Cấu hình riêng từng environment + device evidence |
| RevenueCat public SDK key | MISSING (local field rỗng) | Android/iOS keys riêng, product/store setup |
| Remove Ads product / entitlement | PRESENT source identifiers | Store/RevenueCat binding UNVERIFIED |
| RC webhook auth/app allowlist/environment | UNVERIFIED server-only | Secret store và sandbox/production separation |
| Service-role key/database password | NOT APPLICABLE client config | Server-only presence UNVERIFIED; không đưa vào VITE/dart-define |
| Android key.properties/signing | MISSING; đường dẫn được ignore | Chủ sở hữu cấp signing + release OAuth SHA-1 |
| iOS production signing/provisioning | UNVERIFIED | Native/archive acceptance có duyệt |
| Admin .env | MISSING; ignored | Public VITE URL/key riêng; không service-role |
| Support contact/privacy/terms/deletion/store URLs | MISSING trong production.local.json | Có template/source draft; hosted correctness UNVERIFIED |
| Operator contact/support URL thực | MISSING bằng chứng | Chủ sản phẩm cung cấp và duyệt |

Không đọc/in linked-project value, không đổi linked project, không gọi remote DB/provider.
Server requirements từ entrypoints: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY,
ADMOB_REWARDED_AD_UNITS, REVENUECAT_WEBHOOK_AUTH, REVENUECAT_APP_IDS,
REVENUECAT_WEBHOOK_ENVIRONMENT; reconciliation còn cần ALLOW_DELETION_RECONCILIATION.
Đây là tên cấu hình, không phải bằng chứng secret đã provision.

## 4. Secret-handling review

Quét text trong toàn bộ357 tracked files (untracked source ban đầu=0) với mẫu
private-key PEM, provider-secret prefix, JWT dài, quoted password/client-secret/
service-role/access-refresh/webhook/signing literal: **0 pattern hits**.
Không phát hiện credential literal bị track theo phạm vi này; không phải security audit đầy đủ,
không scan toàn bộ Git history hoặc chứng minh secret không có ở dạng encode khác.
Public OAuth/client IDs, publishable Supabase/RevenueCat keys không tự động là secret.
production.local.json và OAuth.local.xcconfig ignored0600; key.properties path ignored,
file chưa có. Không rotate, copy, upload hoặc log nội dung private config.

## 5. Migration manifest và integrity

21 file, version không trùng. 12 file từ20261001010000 đến20261205020000 khớp
expected pending lịch sử. **Remote deployed baseline UNVERIFIED**; không gọi đây là
12 pending đã xác minh trên production. Không apply/reset. Tên timestamp tương lai
so với ngày kiểm kê được giữ nguyên; không rename migration để khớp ngày máy.
Mỗi file chỉ có một commit thay đổi trong Git history hiện có; không thấy sửa lại
migration lịch sử sau commit thêm. Đây không thay thế checksum của server đã deploy.
M11 20260928010000 giữ nguyên. Phụ thuộc là toàn bộ tiền tố migration theo thứ tự,
đặc biệt M19 phụ thuộc M12–17, không được áp dụng riêng.

### 20260924010000_create_profiles.sql

- Version `20260924010000`; M1; Profiles/identity.
- Tables trực tiếp: public.profiles.
- Functions tạo/thay: public.complete_profile, public.set_updated_at.
- Quyền/compatibility: complete_profile, timestamp trigger; owner RLS/grants.
- Backfill/thao tác cần chú ý: Không replay reward; initial profile schema.
- Dependencies: Auth/extensions Supabase baseline.
- Validation bắt buộc: Profile/auth FK, anon denial.
- SHA-256 `ca3db95b0046defd8a906871f76e4b2d40116239647e522f3c0e1f85d1683287`.

### 20260925010000_create_private_rooms.sql

- Version `20260925010000`; M2; Private rooms/membership.
- Tables trực tiếp: public.room_players, public.rooms.
- Functions tạo/thay: private.assert_profile, private.room_snapshot, public.create_room, public.get_current_room, public.join_room, public.leave_room.
- Quyền/compatibility: snapshot/create/join/leave; restricted room access.
- Backfill/thao tác cần chú ý: Schema rooms/member; không mass-delete.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Join capacity/host/locking.
- SHA-256 `6c560663ffc3da00f9bdfe3748f5ffd1d86282f1e67b572bc20f9b26a52f780d`.

### 20260925020000_create_realtime_lobby.sql

- Version `20260925020000`; M4; Realtime lobby/categories.
- Tables trực tiếp: public.categories, public.room_players, public.rooms.
- Functions tạo/thay: private.broadcast_room_changed, private.broadcast_room_row_changed, private.bump_room_after_membership_change, private.can_access_room_topic, private.clear_new_host_ready, private.room_snapshot, public.set_ready, public.update_room_settings.
- Quyền/compatibility: settings/ready/broadcast; realtime topic policies.
- Backfill/thao tác cần chú ý: Categories/settings defaults.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Realtime authorization/readiness.
- SHA-256 `d194fab513dbc9c1964ad088cd945fbe778b0b4ee462d2041ffe2abd34fa8a4d`.

### 20260925030000_create_secure_game_engine.sql

- Version `20260925030000`; M5; Secure game engine/words.
- Tables trực tiếp: public.game_players, public.games, public.rooms, public.words.
- Functions tạo/thay: private.game_snapshot, public.get_current_game, public.get_current_room, public.get_my_game_secret, public.leave_room, public.start_game.
- Quyền/compatibility: start/secret/snapshot; secret projection.
- Backfill/thao tác cần chú ý: Initial word/game schema.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Role secrecy/start race.
- SHA-256 `a84c88c0ad471b41d432e7b69027e5d27134ef4366bc0636b3cf3a68e59d17a1`.

### 20260925040000_create_authoritative_clue_round.sql

- Version `20260925040000`; M6; Clue rounds.
- Tables trực tiếp: public.clues, public.game_players, public.game_turns, public.games.
- Functions tạo/thay: private.broadcast_game_changed, private.clue_contains_phrase, private.complete_clue_turn, private.game_snapshot, private.normalize_game_phrase, private.start_clue_phase, public.acknowledge_role, public.advance_game_if_due, public.start_game, public.submit_clue.
- Quyền/compatibility: phase advance/submit clue; authorized RPC.
- Backfill/thao tác cần chú ý: Turn/clue schema.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Deadline/clue filtering.
- SHA-256 `f802ad1d9e92dc614db030c58307e28f6a73acde207945f55adbe1503f8165e7`.

### 20260926010000_create_secure_voting.sql

- Version `20260926010000`; M7; Voting.
- Tables trực tiếp: public.game_players, public.games, public.votes, public.voting_round_candidates, public.voting_rounds.
- Functions tạo/thay: private.complete_voting_round, private.game_snapshot, private.start_voting_round, public.advance_game_if_due, public.set_discussion_ready, public.submit_vote.
- Quyền/compatibility: submit_vote/discussion/advance; private votes.
- Backfill/thao tác cần chú ý: Voting schema.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Ties/eligibility/concurrency.
- SHA-256 `b4a96b8729a5821e7d85cb9a5d2da9d7a597a4728264f7abb6b88cff6decb4d9`.

### 20260926020000_complete_game_flow.sql

- Version `20260926020000`; M8; Game result/reward.
- Tables trực tiếp: public.final_guess_options, public.final_guesses, public.game_rewards, public.games, public.profiles.
- Functions tạo/thay: private.complete_voting_round, private.create_final_guess, private.game_snapshot, private.resolve_game_result, public.advance_game_if_due, public.get_current_game, public.leave_room, public.play_again, public.submit_final_guess.
- Quyền/compatibility: final_guess/play_again/resolve; secure result projection.
- Backfill/thao tác cần chú ý: Game reward/profile stats extensions.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Exactly-once rewards/history.
- SHA-256 `27fa888fc815af17dfc7466a568dd40e5a963a8ea4612f409bb5c03bb7b9aa45`.

### 20260927010000_profile_and_private_history.sql

- Version `20260927010000`; M10; Private profile/history.
- Tables trực tiếp: public.profiles.
- Functions tạo/thay: private.profile_snapshot, public.get_my_game_history, public.get_my_profile, public.update_my_profile.
- Quyền/compatibility: get/update profile/history; own-user RPC.
- Backfill/thao tác cần chú ý: Profile projection, không reward replay.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Privacy/pagination/profile preservation.
- SHA-256 `eecfe28a02a7a786623c0bed1b1d566dc0cb3a5f2d302d050f63c93745c90993`.

### 20260928010000_monetization_foundation.sql

- Version `20260928010000`; M11; Monetization foundation.
- Tables trực tiếp: public.ad_rewards, public.monetization_events, public.player_entitlements.
- Functions tạo/thay: public.get_my_monetization_state, public.process_verified_ad_reward, public.process_verified_entitlement_event.
- Quyền/compatibility: state/service reward/entitlement; service grants.
- Backfill/thao tác cần chú ý: Initial receipts/entitlements; historical3/day.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Historical baseline only; M12 supersedes3/day.
- SHA-256 `aff29b4bcc4e666c1c54a9fab14d431b34f4dc017b2d59454b825a6cd9eecfff`.

### 20261001010000_admob_ssv_hardening.sql

- Version `20261001010000`; M12; AdMob SSV hardening.
- Tables trực tiếp: public.ad_reward_challenges, public.ad_rewards.
- Functions tạo/thay: private.rewarded_daily_maximum, public.create_ad_reward_challenge, public.get_my_monetization_state, public.process_verified_ad_reward.
- Quyền/compatibility: challenge/state/service reward; protected challenges.
- Backfill/thao tác cần chú ý: Drop old reward(uuid,text,text); new6arg; cap10/day.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: 9/10/11, UTC retry,10th-slot race, no client grant.
- SHA-256 `b7bf12975bb1566642cbece655eb69066179dda58eb0203feb5c264cc745d050`.

### 20261129010000_entitlement_sources.sql

- Version `20261129010000`; M12; Entitlement sources.
- Tables trực tiếp: public.entitlement_sources.
- Functions tạo/thay: public.process_verified_entitlement_event.
- Quyền/compatibility: service entitlement; source ownership grants.
- Backfill/thao tác cần chú ý: Backfill sources từ entitlement hiện có; giữ original owner.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Refund/reversal/multi-source/idempotency.
- SHA-256 `64d826c014c049265d73b5c76ac82f66c75efa571b016d16a8b94cd791144fb7`.

### 20261130010000_word_content_management.sql

- Version `20261130010000`; M13; Word content management.
- Tables trực tiếp: public.categories, public.rooms, public.words.
- Functions tạo/thay: private.create_final_guess, private.guard_live_word_edit, private.pick_room_word, private.reserve_guess_options, private.room_snapshot, private.touch_content, public.start_game, public.update_room_content_settings.
- Quyền/compatibility: content settings/start/pool/final guess.
- Backfill/thao tác cần chú ý: Content metadata/defaults, protected live-word edits.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Pool availability/four choices/category difficulty.
- SHA-256 `fbc9f9e7e5588bdb6b4244780f84a668ab0e316a061693bff1a8811c51ee5ce3`.

### 20261130020000_vietnamese_word_library.sql

- Version `20261130020000`; M13; Vietnamese word library.
- Tables trực tiếp: categories, words (DML seed).
- Functions tạo/thay: Không có.
- Quyền/compatibility: Không RPC/grant mới.
- Backfill/thao tác cần chú ý: Seed categories/words; không grant reward.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Content duplicates/coverage/normalization.
- SHA-256 `616371d082a2433779bc2605463b2e4d5d373bd4fce6990b4cde397f4946bd21`.

### 20261201010000_room_settings_revision.sql

- Version `20261201010000`; M14; Room settings CAS.
- Tables trực tiếp: categories, words (DML seed).
- Functions tạo/thay: public.update_room_content_settings.
- Quyền/compatibility: Old settings moved private/revoked; old content RPC dropped.
- Backfill/thao tác cần chú ý: 7arg content RPC với expected revision+room UUID.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Stale room/revision; coordinated client upgrade.
- SHA-256 `aed9c160b830a770ea11fc560ae33133cff33a0f4dcd3a3fc3d57a718736a09e`.

### 20261202010000_progression_economy.sql

- Version `20261202010000`; M15; Progression/economy.
- Tables trực tiếp: public.coin_transactions, public.cosmetic_catalog, public.cosmetic_equipment, public.cosmetic_inventory, public.cosmetic_purchases.
- Functions tạo/thay: private.audit_coin_balance, private.clear_avatar_overlay, private.cosmetic_projection, private.game_snapshot, private.monotonic_profile_timestamp, private.profile_snapshot, private.resolve_game_result, private.room_snapshot, private.validate_cosmetic_catalog, public.equip_cosmetic, public.get_my_coin_history, public.get_my_economy, public.process_verified_ad_reward, public.purchase_cosmetic.
- Quyền/compatibility: economy/purchase/equip/history; RLS and coin trigger.
- Backfill/thao tác cần chú ý: Opening ledger backfill, catalog seed; không credit lại balances.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: M15 preservation harness, concurrent match/SSV/purchase.
- SHA-256 `9fad2f5df9c61bea4d416bbe4f7485b02530819d324eedbbdc4801583ae3b445`.

### 20261203010000_social_engagement.sql

- Version `20261203010000`; M16; Social/engagement.
- Tables trực tiếp: public.achievement_catalog, public.player_achievements, public.social_attempts, public.social_blocks, public.social_config, public.social_invites, public.social_notifications, public.social_profiles, public.social_relationships.
- Functions tạo/thay: private.achievement_progress, private.ensure_social, private.new_social_profile, private.preserve_player_code, private.public_player, private.reconcile_achievements, private.social_attempt, private.social_blocked, private.social_friend_count, private.social_friends, private.social_invalidate, private.social_lock_pair, private.social_notify, public.find_player, public.get_my_achievements, public.get_social_leaderboard, public.get_social_list, public.get_social_state, public.read_social_notifications, public.room_invitation_action, public.send_room_invitation, public.social_relationship_action, public.update_social_privacy.
- Quyền/compatibility: Social/privacy/relationship/invite/leaderboard RPC; FORCE RLS.
- Backfill/thao tác cần chú ý: Social codes/achievement initialization for existing profiles.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Optout/block/cross-UID/privacy/backfill.
- SHA-256 `2ff8c95a8875da68a02fb1f68840ed5d2e7f960bdd0d25348276b826a858f6a2`.

### 20261204010000_admin_foundation.sql

- Version `20261204010000`; M17; Admin foundation.
- Tables trực tiếp: public.admin_audit, public.admin_requests, public.admin_role_permissions, public.administrators, public.operational_config, public.player_reports, public.report_attempts, public.system_announcements.
- Functions tạo/thay: private.admin_begin, private.admin_finish, private.admin_revision, private.guard_owner, private.immutable_admin_audit, private.require_admin, public.admin_session, public.get_live_announcements, public.get_my_reports, public.purchase_cosmetic, public.report_player.
- Quyền/compatibility: RBAC/AAL2, audit/reports; checked purchase3arg.
- Backfill/thao tác cần chú ý: Permission/config seed; no first Owner auto-created; old purchase revoked.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Final Owner, old purchase denied, price conflict.
- SHA-256 `ab8db10a317ce4a6b5137fe8c610c0eb23cad2c3fca7e128cac72a57288fcea2`.

### 20261204020000_admin_operations.sql

- Version `20261204020000`; M17; Admin operations.
- Tables trực tiếp: categories, words (DML seed).
- Functions tạo/thay: private.admin_content_health, private.admin_word, private.pick_room_word, private.reserve_guess_options, public.admin_adjust_coins, public.admin_import_words, public.admin_save.
- Quyền/compatibility: save/adjust/import; permission/audit/revision.
- Backfill/thao tác cần chú ý: Wrap pool functions; runtime data edits only on authorized calls.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Import/content start races; balance audit; idempotency.
- SHA-256 `8ffe9d05158de81d4cefd81880ed4da95e7f6421ff9c998d166cab80abac6bd6`.

### 20261204030000_admin_queries.sql

- Version `20261204030000`; M17; Admin queries.
- Tables trực tiếp: categories, words (DML seed).
- Functions tạo/thay: public.admin_dashboard, public.admin_list, public.admin_player, public.get_my_economy, public.get_report_targets.
- Quyền/compatibility: dashboard/list/player/report targets/economy projection.
- Backfill/thao tác cần chú ý: Rename original economy projection; no bulk player rewrite.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Pagination/projection permissions/large data.
- SHA-256 `32acaa15385f66b61d7973099ee07a711cbd3012681e833ae1f0a48e7fb3facc`.

### 20261205010000_account_lifecycle.sql

- Version `20261205010000`; M19; Account lifecycle.
- Tables trực tiếp: public.account_deletions, public.ad_rewards, public.deletion_verifications, public.profiles.
- Functions tạo/thay: private.account_available, private.assert_account_access, private.cleanup_deleted_personal_data, private.keep_deleted_profile, private.prevent_deleted_social_insert, private.profile_identity_guard, public.account_deletion_status, public.claim_account_deletion, public.finish_account_deletion, public.prepare_account_deletion, public.process_verified_ad_reward, public.process_verified_entitlement_event, public.reconcile_deleted_game, public.request_account_deletion.
- Quyền/compatibility: All authenticated RPC wrappers + restrictive RLS; service finish/claim/reconcile.
- Backfill/thao tác cần chú ý: Drop profile-auth FK; runtime irreversible deletion/scrub; tombstones retain receipts.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Old JWT/direct access, dependencies, every-phase deletion/races/late callbacks.
- SHA-256 `ebfb857b1fbf1105eed213d14ab96c2ff087e8c8b1f61d4b5da554fd115b6c1f`.

### 20261205020000_release_configuration.sql

- Version `20261205020000`; M19; Release configuration.
- Tables trực tiếp: public.operational_config.
- Functions tạo/thay: public.admin_update_release_configuration, public.get_release_configuration.
- Quyền/compatibility: public read projection; AAL2 configuration.write audited mutation.
- Backfill/thao tác cần chú ý: Extend operational_config defaults; no forced upgrade by default.
- Dependencies: toàn bộ migration trước đó trong manifest.
- Validation bắt buộc: Revision/idempotency/numeric build/window/support gate.
- SHA-256 `4464b90cda4a7d37ccd3e0dc45addf7ebc75a807e2baa777fd0d058148d27d50`.

## 6. Compatibility và sequencing

- M14: `update_room_settings(integer,text,integer,integer)` chuyển private,
  authenticated mất EXECUTE. `update_room_content_settings(integer,text,integer,integer,integer)`
  bị drop; thay bằng `(integer,text,integer,integer,integer,bigint,uuid)`.
  Flutter `supabase_room_repository.dart` gửi `p_expected_revision`, `p_expected_room_id`.
  Client cũ thất bại; không có fallback ghi bỏ CAS. Membership đổi revision cũng có thể
  yêu cầu refresh. Cần client/backend coordinated rollout, không chỉ deploy SQL.
- M17: `purchase_cosmetic(text,uuid)` đổi tên unchecked và revoke; public mới
  `(text,uuid,integer)` yêu cầu `p_expected_price`. Flutter economy repository gửi
  giá đã xác nhận; receipt retry không trừ lần nữa. Đây là expected-price protection,
  không có tham số catalog-version trong purchase RPC. Admin edits dùng revision riêng.
  Client cũ không mua được; không được mở lại endpoint unchecked để tương thích.
- M19: lifecycle wrapper giữ tên/chữ ký/defaults public, đổi original OID sang private,
  kiểm tra live Auth/tombstone và khóa account; thêm restrictive policy public/realtime.
  Cần catalog/dependency/volatility/grant tests, không giả định đổi schema là trong suốt.
  prepare/request/status/claim/finish/reconcile deletion là contract mới; Edge lấy verified UID.
- `admin_update_release_configuration(jsonb,bigint,text,uuid)` giữ AAL2,
  configuration.write/revision/audit/idempotency. Admin ReleaseConfiguration view
  gọi qua repository; không browser service-role.
- get_release_configuration đọc public-safe; Flutter so build số, unknown/unavailable
  fail-open, maintenance dùng UTC window. ReleaseGate không chặn khi đang có joined room,
  support/deletion vẫn mở. Đây là UX, không phải server kill switch cho client cũ.
- Rollout tương lai: rehearsal cả chain → xác minh backup/recovery → duyệt maintenance/
  upgrade window → schema + Edge tương ứng → client/admin đã xác nhận → smoke có duyệt.
  Client cũ không biết M19 gate không thể bị ép nâng cấp chỉ nhờ gate mới. Phải chốt
  population/client distribution và cửa sổ hỗ trợ cũ trước production. Không rollout ở A.

## 7. Acceptance inventory và commands (CHƯA CHẠY)

Đếm file, không đếm test cases và không suy ra PASS:

| Nhóm | Inventory | Phạm vi |
|---|---|---|
| Flutter | 38 *_test.dart | Auth/session/recovery, monetization, room/game, economy, social, presentation/release |
| Integration Flutter | Không có integration_test/ | Native/provider/device acceptance cần bổ sung/thực chạy |
| DB/pgTAP |18 SQL files supabase/tests/database|M1–19; lifecycle, admin, SSV, entitlement, content/CAS, economy/social |
| Migration preservation |1 SQL supabase/tests/migrations/m15_balance_preservation.sql|Chạy tại schema M14, có \ir M15 trong transaction rồi rollback |
| Concurrency |9 scripts supabase/tests/concurrency|6 shell +3 Python; room/start/clue/vote/result/monetization/economy/social/admin |
| Edge |4 *_test.ts|SSV verification/RPC, RC handler, account-deletion handler |
| Admin |5 test TS files|auth/RBAC/presentation/release; Vitest |
| Release validator |tool/release/prepare_test.py|Config negative tests; không chạy A |
| Native checks |Flutter monetization_native_config_test/ios_release_config_test|Source assertions; không thay native build |
| Manual |device-testing, google-auth-setup, admob-ssv, M20 acceptance plan|Android/iOS/provider/recovery/accessibility/privacy/performance |

Commands ở phase tương ứng, sau kiểm tra isolation. Không dùng production.local.json:

```sh
# M20.B — only after separate authorization and disposable target verification
M20_SUPABASE="$HOME/.npm/_npx/aa8e5c70f9d8d161/node_modules/.bin/supabase"
M20_DENO="$HOME/.npm/_npx/05b6ef7b13673c57/node_modules/.bin/deno"
"$M20_SUPABASE" test db
bash supabase/tests/concurrency/room_join_race.sh
bash supabase/tests/concurrency/game_start_race.sh
bash supabase/tests/concurrency/clue_round_races.sh
bash supabase/tests/concurrency/voting_races.sh
bash supabase/tests/concurrency/result_reward_races.sh
bash supabase/tests/concurrency/monetization_races.sh
python3 supabase/tests/concurrency/economy_races.py
python3 supabase/tests/concurrency/social_races.py
python3 supabase/tests/concurrency/admin_races.py
"$M20_DENO" test --allow-env supabase/functions/admob-ssv/
"$M20_DENO" test --allow-env supabase/functions/revenuecat-webhook/
"$M20_DENO" test --allow-env supabase/functions/account-deletion/
"$M20_DENO" check supabase/functions/admob-ssv/index.ts supabase/functions/revenuecat-webhook/index.ts supabase/functions/account-deletion/index.ts
# C — after backend gates, not A/B by default
flutter analyze
flutter test
npm --prefix apps/admin-web test
npm --prefix apps/admin-web run build
python3 -m unittest discover -s tool/release -p '*_test.py'
```

Admin build script chạy `vue-tsc --noEmit && vite build`, chưa chạy riêng typecheck.
Không tự dùng `npx --yes latest`, không regenerate locks để che lỗi.
M15 preservation phải chạy từ đường file gốc có relative \ir đúng, trên DB M14 riêng,
ví dụ `psql "$M20_LOCAL_DB_URL" -X -v ON_ERROR_STOP=1 -f supabase/tests/migrations/m15_balance_preservation.sql`;
chỉ URL loopback/fixture credential, không in URL. Không chạy script này sau full M19.

Coverage gaps: chưa có full-chain upgrade preservation harness cho M16/M17/M19;
chưa có đủ every-phase active-game deletion + concurrent deletion/SSV/match/purchase/admin/
RC races; thiếu catalog wrapper dependency/default/volatility assertions toàn bộ RPC;
thiếu network kill/retry/restore rehearsal, real native/provider acceptance, current-tree
localization/device/accessibility/performance evidence. Giữ assertions cũ khi sửa fixtures.

## 8. Risk register

| Phân loại | Rủi ro / bằng chứng | Gate xử lý |
|---|---|---|
| CONFIRMED DEFECT (documentation) | Roadmap/deferred còn nói M19 chưa duyệt/M20 chưa bắt đầu; pending list thiếu5 file | Sửa trạng thái hiện tại trong A; giữ historical reports |
| POTENTIAL RISK (test targeting) | Race scripts gắn cứng supabase_db_game-ai-la-ke-gia-mao; stack này đang tồn tại, chưa xác minh disposable | Trước B phải duyệt target hoặc sửa harness để chọn target local đã kiểm tra; tuyệt đối không chạy nhầm |
| POTENTIAL RISK | M19 wrappers thay schema/OID/name, restrictive RLS có thể làm fixture/SQL dependencies cũ lỗi | B catalog/RLS/full regression |
| MISSING EVIDENCE | Remote migration baseline/checksums và preservation actual player data | B approved schema-only evidence + synthetic/sanitized upgrade |
| POTENTIAL RISK | M14 CAS và M17 price RPC breaking old client | B/C/D sequencing và product upgrade window |
| POTENTIAL RISK | M15 balance trigger + match/SSV/purchase/admin đồng thời | B ledger equality, exactly once, no negative/lost updates |
| POTENTIAL RISK | RC original-owner/multi-source entitlement + deletion callback/refund | B ownership/no-transfer/late callback assertions; D sandbox |
| POTENTIAL RISK | M16 blocks/relationships/invites/optout private projection | B cross-UID adversarial/races, D two-account |
| POTENTIAL RISK | M17 MFA/RBAC/revocation/final Owner serialized locks | B opposing edits/revoke/audit, D MFA recovery |
| POTENTIAL RISK | M19 stale JWT/direct RLS và active-game deletion; global/account lock ordering | B every-phase/old-token/deadlock/partial Auth failure |
| MISSING EVIDENCE | Lifecycle cleanup/reconcile scheduler vận hành chưa provision | F/G operational owner, durable retry/alerts |
| POTENTIAL RISK | Recovery/session-generation đổi account/room với response cũ | C unit/widget, D network/account switching |
| MISSING EVIDENCE | VI/EN generated parity, native plugins/JDK/SDK compile | C analyzer/tests/native build; không doctor=build PASS |
| PRODUCT DECISION | Session-possession safeguard, retention/purge/backup, restore sau deletion | F product/security/legal approval |
| EXTERNAL DEPENDENCY | OAuth iOS, SSV/RC/UMP, signing/store, hosted support/legal | D–G owner provisioning |

Test targeting là giới hạn chọn môi trường trong harness, không khẳng định script đã
làm hỏng dữ liệu hoặc business logic có lỗi. Không sửa test/runtime trong A; ghi issue trước B.

## 9. Release blockers và quyết định chủ sản phẩm

| Mức | Blocker | Chủ sở hữu / điều kiện |
|---|---|---|
| P0 | Comprehensive backend/client validation; migration fresh/upgrade/restore; deployed baseline và production compatibility | Engineering + release owner, B/C/G evidence |
| P0 | Authoritative coin/SSV10-day cap, concurrent mutations; RC ownership; stale JWT/deletion/reconciliation | B/D security/data integrity evidence |
| P0 | Retention/purge/backup và purchase restoration sau deletion; equivalent identity safeguard | Product/security/legal phải duyệt |
| P0 | Moderation enforcement names/clues, admin MFA recovery/final Owner, support escalation/on-call | Product/operations/security |
| P1 | Google iOS native acceptance; AdMob live SSV; UMP; RC sandbox/store products/webhook + production config | Owner/provider setup rồi D/E |
| P1 | Support contact, hosted privacy/terms/external deletion URL, operator identity | Product/legal/hosting owner |
| P1 | SDK privacy disclosures và ATT applicability | Privacy decision + actual SDK behavior evidence; không giả định ATT luôn cần |
| P1 | Android signing/release OAuth SHA-1; iOS signing/provisioning | Signing owner |
| P1 | Final catalog pricing, final artwork/store screenshots, iOS Flutter template icon | Product/design approval trước listing |
| P1 | Accessibility/physical Android+iOS acceptance | C/E measured device evidence |
| P2 | Performance profiling/budgets, operational dashboards/SLA refinement | Engineering/operations; escalate nếu phát hiện critical failure |
| P3 | Silent audio adapter/approved licensed audio | Optional polish; không phải mandatory store blocker nếu product không yêu cầu |

Không thể đóng blocker ngoài hệ thống bằng việc field có giá trị. Historical Android Google
E2E và146 Flutter tests là bằng chứng lịch sử, không chứng minh current combined source.

## 10. M20.B kế hoạch có gate — KHÔNG THỰC THI

1. Duyệt bắt đầu B; ghi lại HEAD/diff/untracked/checksums. Không cần tạo commit để kiểm kê,
   nhưng nếu muốn checkpoint/backup mới phải duyệt riêng; không archive secrets.
2. Kiểm tra Docker context/port/mount/volume của target mà không dump env secrets.
   Xác minh local-only, ownership và dữ liệu được phép bỏ. Stack đang chạy không mặc nhiên disposable.
   Nếu không được phép dùng stack hiện tại, tạo stack isolated khác và cập nhật các harness
   fixed-target bằng forward changes có kiểm tra local guard. Không tự stop/remove stack hiện tại.
3. Pin CLI2.121.0/Deno2.9.6, xác minh Docker daemon và local credentials mới cho fixture.
   Không dùng linked project hoặc production config. Không gọi remote push/status có credential output.
4. Thu evidence được duyệt về deployed versions/checksums/schema/grants, không tải user data
   khi chưa có phép. Nếu chưa có baseline, fresh-chain vẫn có thể chuẩn bị riêng nhưng
   không được gọi upgrade rehearsal PASS.
5. Fresh disposable project copy chỉ gồm config/migrations/tests đã review. Sau xác nhận target,
   `"$M20_SUPABASE" start` trong thư mục isolated; `"$M20_SUPABASE" db reset --local`
   là thao tác HỦY DỮ LIỆU LOCAL cần approval rõ cho đúng target trước chạy. Không remote push.
   Không dùng reset để sửa lỗi trên dữ liệu cần giữ. Ghi version/order/log sanitize.
6. Upgrade rehearsal riêng: materialize migration prefix tới deployed baseline trong DB fixture;
   seed synthetic UID/profile/balance/receipt/history/audit. Tại M14 chạy preservation SQL M15
   như mục7 (rollback test), rồi apply forward migrations bằng
   `"$M20_SUPABASE" migration up --local` từ approved isolated project. Không chỉnh deployed M11.
   Ghi before/after UID/balance/source receipts/XP/avatar/membership/audit invariants.
7. Compare schema/functions/signatures/defaults/grants/RLS/FORCE RLS/private bypass/backfills;
   verify first-owner absence, no reward replay, no duplicate code/receipt, auth tombstone policy.
8. Chạy18 DB files qua `test db`; ghi actual assertion counts/results và failures, không giảm test.
9. Chạy9 concurrency scripts sau target review; mở rộng M19 deletion/callback/active-game races.
   Kiểm tra SSV9=450/remaining1;10=500/remaining0;11=+0; race cuối chỉ một grant;
   rejected persisted retry ngày sau vẫn+0; event mới hợp lệ+50. Scripts tạo/xóa fixture,
   một số giữ audit; coi toàn bộ là mutation chỉ trong disposable DB được duyệt.
10. Chạy4 Edge test files + check entrypoints theo mục7, không network provider/live SSV.
    Xác minh raw canonical query/ECDSA/key cache/rotation/idempotency và partial Auth failure.
11. Điều tra lỗi có bằng chứng, fix forward source/migration chưa deploy hoặc migration mới
    theo baseline xác minh; không rewrite migration đã deploy, không nới RLS để test xanh.
12. Rerun affected suites, sau đó toàn bộ backend DB/concurrency/Edge regression. Không tự qua C.
13. Báo cáo reproducible: SHA/diff/tool versions, isolated target metadata, migration hashes,
    command/exit/assertions, sanitized fixtures, failures/fixes/limits và status B; xin gate kế tiếp.

## 11. Commands thực chạy ở A và giới hạn bằng chứng

Đã chạy: pwd; git rev-parse --show-toplevel; git branch --show-current;
git log -1 --oneline; git rev-parse HEAD; git status --short; test -w .;
git ls-files (tracked/ignored), git log -- migration paths; git diff --check;
rg/cat/sed và Python pathlib/json/hashlib để đọc manifest/source/docs, thống kê,
redacted pattern scan, permission/ignore checks (`git check-ignore`).
Tool checks: sw_vers, uname -m, git --version, command -v, xcodebuild -version,
xcode-select -p, node/npm --version, docker/compose --version, pod --version,
java -version; thử supabase/deno/cmake PATH; cached Deno/Supabase --version;
flutter doctor -v; docker info --format server version; docker ps --format names.
Không chạy analyze/tests/build/DB SQL/remote/provider command. Docker read-only checks
không chứa env/credential. Không có installation, migration application, deployment hoặc Git mutation.

Đã đối chiếu tài liệu M14–19, account-deletion, release-runbook, store-readiness,
monetization-setup, admob-ssv, device-testing và admin README với source/manifest.
Historical reports giữ nguyên; các câu 'chưa commit' là trạng thái thời điểm viết, không
phải trạng thái HEAD hiện nay. Hướng dẫn M12 'only M12 pending' không dùng cho rollout
hiện tại; manifest21/expected12 ở đây và remote evidence mới phải là gate B.

Kết luận: **READY WITH REQUIRED ACTIONS**. Toolchain có thể phục vụ phase tiếp theo;
trước chạy B bắt buộc được duyệt, xác minh disposable target/harness và deployed baseline
cho upgrade rehearsal. Private staging/provider/signing/legal/product decisions còn mở
cho release; không dùng chúng làm lý do bỏ kiểm thử local. Dừng sau M20.A.

## Phụ lục — inventory đường dẫn source kiểm thử

### Flutter

- `test/app/app_test.dart`
- `test/core/config/app_config_test.dart`
- `test/core/errors/error_message_mapper_test.dart`
- `test/core/logging/log_redactor_test.dart`
- `test/core/presentation/presentation_test.dart`
- `test/core/recovery/recovery_controller_test.dart`
- `test/features/auth/application/app_session_controller_test.dart`
- `test/features/auth/data/supabase_auth_repository_test.dart`
- `test/features/economy/economy_controller_test.dart`
- `test/features/economy/economy_screen_test.dart`
- `test/features/economy/equipped_cosmetics_test.dart`
- `test/features/game/application/game_controller_test.dart`
- `test/features/game/domain/game_models_test.dart`
- `test/features/game/presentation/role_reveal_screen_test.dart`
- `test/features/home/presentation/home_screen_test.dart`
- `test/features/live_ops/live_ops_test.dart`
- `test/features/monetization/google_mobile_ads_service_test.dart`
- `test/features/monetization/ios_release_config_test.dart`
- `test/features/monetization/monetization_controller_test.dart`
- `test/features/monetization/monetization_native_config_test.dart`
- `test/features/monetization/revenuecat_purchase_service_test.dart`
- `test/features/profile/application/profile_controllers_test.dart`
- `test/features/profile/domain/profile_input_validator_test.dart`
- `test/features/profile/domain/profile_models_test.dart`
- `test/features/profile/presentation/onboarding_screen_test.dart`
- `test/features/release/configuration_test.dart`
- `test/features/release/release_test.dart`
- `test/features/release/support_screen_test.dart`
- `test/features/room/application/room_controller_test.dart`
- `test/features/room/application/room_realtime_controller_test.dart`
- `test/features/room/data/room_repository_error_mapper_test.dart`
- `test/features/room/domain/lobby_content_settings_test.dart`
- `test/features/room/domain/room_code_test.dart`
- `test/features/room/domain/room_invitation_test.dart`
- `test/features/room/domain/room_snapshot_test.dart`
- `test/features/room/presentation/room_screens_test.dart`
- `test/features/social/social_controller_test.dart`
- `test/features/social/social_screen_test.dart`

### DB / pgTAP

- `supabase/tests/database/account_lifecycle_test.sql`
- `supabase/tests/database/admin_operations_test.sql`
- `supabase/tests/database/admob_ssv_test.sql`
- `supabase/tests/database/clue_round_test.sql`
- `supabase/tests/database/complete_game_test.sql`
- `supabase/tests/database/entitlement_sources_test.sql`
- `supabase/tests/database/game_distribution_test.sql`
- `supabase/tests/database/monetization_test.sql`
- `supabase/tests/database/profile_history_test.sql`
- `supabase/tests/database/profiles_rls_test.sql`
- `supabase/tests/database/progression_economy_test.sql`
- `supabase/tests/database/realtime_lobby_test.sql`
- `supabase/tests/database/room_settings_revision_test.sql`
- `supabase/tests/database/rooms_rls_test.sql`
- `supabase/tests/database/secure_game_engine_test.sql`
- `supabase/tests/database/secure_voting_test.sql`
- `supabase/tests/database/social_engagement_test.sql`
- `supabase/tests/database/word_content_test.sql`

### Concurrency

- `supabase/tests/concurrency/admin_races.py`
- `supabase/tests/concurrency/clue_round_races.sh`
- `supabase/tests/concurrency/economy_races.py`
- `supabase/tests/concurrency/game_start_race.sh`
- `supabase/tests/concurrency/monetization_races.sh`
- `supabase/tests/concurrency/result_reward_races.sh`
- `supabase/tests/concurrency/room_join_race.sh`
- `supabase/tests/concurrency/social_races.py`
- `supabase/tests/concurrency/voting_races.sh`

### Edge

- `supabase/functions/account-deletion/handler_test.ts`
- `supabase/functions/admob-ssv/rpc_test.ts`
- `supabase/functions/admob-ssv/verification_test.ts`
- `supabase/functions/revenuecat-webhook/handler_test.ts`

### Admin

- `apps/admin-web/tests/auth.spec.ts`
- `apps/admin-web/tests/csv.spec.ts`
- `apps/admin-web/tests/policy.spec.ts`
- `apps/admin-web/tests/presentation.spec.ts`
- `apps/admin-web/tests/release.spec.ts`

### Public configuration templates

- `config/development.example.json`
- `config/production.example.json`
- `config/staging.example.json`

### Documentation snapshot trước M20.A

- `docs/account-deletion.md`
- `docs/admob-ssv.md`
- `docs/architecture.md`
- `docs/database.md`
- `docs/deferred-validation.md`
- `docs/device-testing.md`
- `docs/game-state-machine.md`
- `docs/google-auth-setup.md`
- `docs/legal/community.en.md`
- `docs/legal/community.vi.md`
- `docs/legal/privacy.en.md`
- `docs/legal/privacy.vi.md`
- `docs/legal/terms.en.md`
- `docs/legal/terms.vi.md`
- `docs/m12-m13-handoff.md`
- `docs/m14-room-gameplay.md`
- `docs/m15-progression-economy.md`
- `docs/m16-social-engagement.md`
- `docs/m17-administration-live-operations.md`
- `docs/m18-ui-ux-product-polish.md`
- `docs/m19-release-foundation.md`
- `docs/m20-acceptance-plan.md`
- `docs/monetization-setup.md`
- `docs/product-completion-roadmap.md`
- `docs/release-runbook.md`
- `docs/setup.md`
- `docs/store-readiness.md`
- `docs/store/metadata.en.md`
- `docs/store/metadata.vi.md`
- `docs/testing.md`
- `docs/word-content.md`
