# Deferred validation register

## Chính sách

Feature Completion First được chủ sản phẩm phê duyệt. Từ M13 viết tests nhưng
không chạy comprehensive suites hoặc E2E/provider/staging/production. Không làm
M12 audit lại. Không ghi deferred là PASS. Không disable/weaken tests.

M12: **FEATURE COMPLETE — INTEGRATION AND ACCEPTANCE DEFERRED**.
M13: **IMPLEMENTED — VALIDATION DEFERRED**; chưa là release certification.
M14: **IMPLEMENTED — VALIDATION DEFERRED**; chưa compile native hoặc chạy E2E.
M15: **IMPLEMENTED — VALIDATION DEFERRED**; economy migration/tests chưa thực thi.
M16: **IMPLEMENTED — VALIDATION DEFERRED**; social migration/tests chưa thực thi.

## Kết quả M12 đã có (bằng chứng lịch sử, không chạy lại ở M13)

- Google Auth Android manual: guest linking cùng UID, restart, returning Google
  đúng profile, fresh state không tạo guest tự động, explicit guest onboarding PASS.
- Flutter analyze PASS; Flutter tests 154/154 PASS.
- DB local 345 assertions / 12 files PASS; monetization concurrency PASS.
- Edge/Deno 20 tests PASS; lint/check PASS.
- Gradle debug dry-run PASS; missing/test AdMob ID và missing signing bị chặn đúng.
- git diff --check PASS ở checkpoint M12. Không chứng minh signed/device build.

## Migration và deployment pending

Danh sách lịch sử theo thứ tự; remote deployed baseline hiện UNVERIFIED (M20.A):
1. `20261001010000_admob_ssv_hardening.sql` — đã chạy local M12.
2. `20261129010000_entitlement_sources.sql` — đã chạy local M12.
3. `20261130010000_word_content_management.sql` — M13, chưa chạy kể cả local.
4. `20261130020000_vietnamese_word_library.sql` — M13, chưa chạy kể cả local.
5. `20261201010000_room_settings_revision.sql` — M14, chưa apply; yêu cầu client mới (room ID + revision), không hỗ trợ signature cũ.
6. `20261202010000_progression_economy.sql` — M15, chưa apply; opening audit cần transaction/profile lock, giữ toàn bộ balances/XP/avatar.

7. `20261203010000_social_engagement.sql` — M16, chưa apply; public codes/achievements backfill, social RPC và private realtime.

8. `20261204010000_admin_foundation.sql` — M17.
9. `20261204020000_admin_operations.sql` — M17.
10. `20261204030000_admin_queries.sql` — M17.
11. `20261205010000_account_lifecycle.sql` — M19.
12. `20261205020000_release_configuration.sql` — M19.

Expected pending12 được xác nhận tồn tại trong source, chưa xác minh server.
Pending Edge Functions theo source: `admob-ssv`, `revenuecat-webhook`, `account-deletion`.
Không sửa/deploy lại M11. M13 không cần Edge Function mới. Flutter M13 dùng
`update_room_content_settings`; backend migration phải sẵn sàng trước client rollout.
Tại checkpoint M13, old `update_room_settings` còn hoạt động. M14 chuyển RPC đó
sang private/revoke và thay content RPC bằng7args; client cũ không còn được ghi settings.

## M12 integration còn hoãn

- AdMob apps/units/allowlist, reward 50 coins, live SSV callbacks/retry/rotation.
- RevenueCat apps/public SDK keys, webhook auth/app/environment; store product
  non-consumable và entitlement, restore behavior giữ UID gốc; sandbox accounts.
- Store purchase/cancel/restore/refund/reversal, independent purchase sources,
  duplicate/out-of-order, TRANSFER quy trình xử lý vận hành.
- UMP privacy messages và privacy options; ATT nếu áp dụng, privacy declarations.
- Android keystore/Play signing/OAuth release SHA-1; iOS signing/provisioning.
- Physical-device multiplayer recovery, offline/resume/restart, provider E2E.
- Không dựng staging hoặc thực hiện các bước trên ở M13.

## M13 tests đã viết, CHƯA CHẠY

- `supabase/tests/database/word_content_test.sql`: role/grants, host-only settings,
  random default, settings/difficulty persistence (caller nâng cấp theo M14), filtering, ready reset, reserved four
  choices, hidden snapshots, live-content edit guard, retirement, recent/fallback,
  empty pool và insufficient distractors.
- Cập nhật `secure_game_engine_test.sql`: >=300 distinct Vietnamese words thay
  cho exact 100 seed M5. Đây là tăng acceptance mục tiêu, không bỏ kiểm thử bảo mật.
- Cập nhật `realtime_lobby_test.sql`: 13 category sau mở rộng, giữ security checks.
- `lobby_content_settings_test.dart`: defaults, equality với difficulty.
- `room_screens_test.dart`: category từ server + difficulty save, load error/retry.
- `room_snapshot_test.dart`: new difficulty và backward-compatible missing field.
- Chưa chạy Flutter analyze/test, DB/concurrency/Deno hoặc simulator/device E2E.
- Chỉ sinh localization và format Dart để hoàn thiện source; không coi là PASS tests.

## Giới hạn và quyết định còn mở

- Nội dung VI/EN là cấu trúc song ngữ hiện hữu; chưa có locale thứ ba hoặc chọn
  language riêng mỗi phòng. Hai nhãn phải tương ứng cùng một khái niệm.
- 248 seed mới +100 cũ dự kiến 348 trên baseline; migration skip trùng toàn pool
  không overwrite. Số thực tế sau migration và chất lượng/ngữ nghĩa bản dịch cần review.
- Difficulty là biên tập ban đầu, không đo bằng telemetry; một số category cũ
  chưa có hard words. Chọn tổ hợp rỗng sẽ được báo thiếu nội dung, không đổi filter.
- Random chọn đều trong eligible words; category nhiều từ có xác suất lớn hơn.
- Cửa sổ tránh lặp 10 ván và fallback nới recent filter là mặc định có thể đổi.
- Reserved choices có thể chứa word bị deactivate sau start để ván không kẹt;
  không cho sửa text/category/difficulty đang được ván active tham chiếu.
- Không có admin UI/API cho player. Trusted content edits cần transaction,
  kiểm tra live-game guard và review; workflow admin đã có source M17, validation vẫn hoãn.
- M12 polling có giới hạn; outage vượt retry window provider cần vận hành xử lý.
- M13 còn cần concurrency review cho content maintenance đồng thời start game.

## M14 tests đã viết/cập nhật, CHƯA CHẠY

- `room_invitation_test.dart`: normalized clipboard, native share VI/EN, platform error.
- `room_controller_test.dart`: duplicate join, pending guard, stale response sau leave,
  expected revision truyền xuống repository.
- `game_controller_test.dart`: duplicate start, late start sau leave, game refresh
  trước replay không hồi sinh game đã clear.
- `room_screens_test.dart`: dirty draft conflict/reload, disabled save, leave confirm/cancel.
- `error_message_mapper_test.dart`: lỗi M14 an toàn, localize VI/EN.
- `room_settings_revision_test.sql`: 13 assertions cho CAS revision + room ID,
  stale/no revision rejection, legacy public path removal, private helper denial,
  host/member permission, difficulty persistence và readiness reset.
- `realtime_lobby_test.sql` và `word_content_test.sql`: callers nâng cấp theo RPC mới,
  giữ authorization và content assertions.
- Tests cũ về normalize/create/join/start idempotency/replay/deadlines/recovery được giữ.
- Chỉ gen-l10n và dart format đã thực thi. Không ghi PASS cho bất kỳ test deferred nào.

Acceptance M14 còn phải chạy:
- [ ] Flutter analyze/unit/widget, bao gồm role secret dispose/game transition.
- [ ] DB migration/grants/schema cache, CAS race hai host requests cùng revision:
  chỉ một settings khác được ghi; request còn lại stale, không partial reset ready.
- [ ] Client cũ bị từ chối an toàn; rollout đồng bộ client/backend.
- [ ] Native compile Android/iOS; share/cancel/no-handler và iPad popover.
- [ ] Full loop nhiều thiết bị qua mọi phase, replay nhiều ván/settings/recent words.
- [ ] Network loss/resume/restart, late responses và realtime unsubscribe sau leave.
- [ ] Result rewards chỉ server, không duplicate ledger; host/member/outsider secret isolation.
- [ ] Leave host/member/active-game vẫn đúng luật server hiện hữu; VI/EN small-screen UI.
- [ ] Chạy lại toàn bộ suites M12/M13/M14 khi đến đợt validation được duyệt.

Chi tiết/giới hạn/tương thích: [M14 room gameplay](m14-room-gameplay.md).

## M15 tests đã viết/cập nhật, CHƯA CHẠY

- DB `progression_economy_test.sql`: opening/balance, seed pricing/free avatars,
  purchase/retry/conflict/insufficient, catalog active, owner grants, slots/default,
  owner history/cursors, same-UID identity upgrade, SSV +50/10, audit/no-negative.
- `complete_game_test.sql`: thêm audit mapping và conservation cho match rewards,
  giữ XP/coins/idempotency assertions hiện hữu.
- `tests/migrations/m15_balance_preservation.sql`: rehearsal transactional trên
  LOCAL disposable M14 database; bảo toàn mọi balance/XP/avatar, không replay rewards.
- `tests/concurrency/economy_races.py`: local purchases race, duplicate retry,
  purchase + SSV và ledger conservation. Không chạy live SSV/provider.
- Flutter `economy_controller_test.dart`: pending duplicate, retry ID, authoritative
  balance, scope/session/cross-account guards, paginated history, retry/error.
- `economy_screen_test.dart`: VI/EN server prices, confirm trước RPC, lỗi không success.
- `equipped_cosmetics_test.dart`: optional snapshot field/fallback và progression.
- Không chạy Flutter analyze/test, DB/concurrency/Deno, emulator/device/provider E2E.
  Chỉ sinh localization/format source; không xem đó là acceptance PASS.

Acceptance M15 còn hoãn:
- [ ] Baseline migration rehearsal và balance/XP/avatar preservation toàn bộ profiles.
- [ ] Apply migrations M12→M15 atomically trong LOCAL được duyệt; M14 client compatibility.
- [ ] Toàn bộ Flutter/DB suites và economy concurrency, rollback/deadlock/timeout.
- [ ] Reward match/ad ledgers đồng bộ coin audit, retry/daily limit không double-credit.
- [ ] Owner/cross-account/RLS grants, catalog pricing/retirement, inventory permanence.
- [ ] Equip/default/free-avatar compatibility; public snapshot không lộ private inventory.
- [ ] UI VI/EN nhỏ màn hình, progress/stats, confirm/insufficient, pagination và stale scope.
- [ ] Guest→Google same-UID inventory/ledger và returning Google trên thiết bị khi mở E2E.
- [ ] Chốt provisional prices/artwork và price-change confirmation policy.
- [ ] Provider/signing/consent/device blockers M12 vẫn phải đóng ở đợt acceptance chung.

Chi tiết: [M15 progression/economy](m15-progression-economy.md).

## M19

M19 đã triển khai source trong HEAD `a6e233f`; xem mục M19 chi tiết bên dưới.
Tests vẫn CHƯA CHẠY; không coi source checkpoint là acceptance.

## M20 integration checklist

- [ ] Review/apply migrations đúng thứ tự trong môi trường được duyệt; không reset dữ liệu.
- [ ] Flutter analyze và toàn bộ unit/widget tests.
- [ ] Toàn bộ DB pgTAP, concurrency multiplayer/economy/content.
- [ ] Deno crypto/webhook tests; gateway auth/allowlist thật.
- [ ] Count/editorial content review, duplicate VI/EN, difficulty/category coverage.
- [ ] Room filters/random/replay, active-word edits, insufficient pool rollback.
- [ ] Secret/role/word-pool/final-choice access trên mọi phase và user không tham gia.
- [ ] Google returning login, guest linking cùng UID theo acceptance được duyệt.
- [ ] UMP/ATT, AdMob live SSV, RevenueCat/store sandbox và production config.
- [ ] Physical-device iOS/Android, recovery/restart/network/lifecycle.
- [ ] Signing/package/store privacy và release approval.
- [ ] Staging rehearsal và production rollout chỉ sau phê duyệt.

Kiểm tra vệ sinh diff M14: `git diff --check` đã chạy, không có lỗi whitespace.
Đây không phải kết quả analyze/test hoặc chứng nhận build.

## M16 tests đã viết, CHƯA CHẠY

Chi tiết kiến trúc/defaults/giới hạn: [M16](m16-social-engagement.md).

- `supabase/tests/database/social_engagement_test.sql`: mã, privacy, grants/RLS,
  friend authorization/duplicate/crossed/limits, counters, block/unblock, invite
  host/friend/TTL/cooldown/phase/capacity/room conflict, leaderboard eligibility/
  ties/own-rank/blocked, achievements idempotency/history/no reward, notices và UID.
- `supabase/tests/concurrency/social_races.py`: local-only; crossed requests,
  accept vs block, duplicate invite accept, final room seat vs ordinary join,
  friend slot200/pending slot20 races, concurrent achievement reconciliation/dedup.
- `test/features/social/social_controller_test.dart`: loading/state/lookup errors,
  cursor/filter/own-rank, stale page/room/session, duplicate mutation, Realtime refetch.
- `test/features/social/social_screen_test.dart`: VI/EN loading/error/retry/empty,
  public code, achievement progress/unlock giữ nguyên dù progress giảm.

Acceptance vẫn hoãn, chưa đánh dấu PASS:
- [ ] Apply toàn bộ migrations local theo thứ tự, rồi chạy pgTAP và races M12–M16.
- [ ] Flutter analyze/full tests; không suy luận compile từ dart format/gen-l10n.
- [ ] Hai account kiểm tra private social channel/notifications, không spoof broadcast.
- [ ] Guest→Google cùng UID giữ toàn bộ graph/code/preferences/unlocks; account switch
  loại bỏ responses/subscriptions cũ. Không mở rộng auth hoặc thêm merge.
- [ ] Host gửi/recipient accept/decline/cancel; TTL, cooldown, opt-out/block/room phase
  thay đổi sau gửi, leave/join/accept đồng thời, app đang ở phòng khác không auto-leave.
- [ ] Small-screen/large-text VI/EN, native copy/share, unread badge, modal đóng khi game
  start; loading/retry/offline/resume/restart/reconnect.
- [ ] Leaderboard nhiều trang/ties/own-rank, privacy, EXPLAIN + data volume, offset drift.
- [ ] Historical backfill/re-run và reconciliation sau match/purchase/friend accept;
  không duplicate rewards, notifications hoặc ledger mutations.
- [ ] Chốt defaults: 200 friends, 20 pending/20 request attempts/day, 60 searches/day,
  30 invite attempts/day, 200 management attempts/day, TTL300s/cooldown60s, rate≥20games;
  bốn privacy flags false và friends-board opt-in riêng; 10 achievement thresholds.
- [ ] Migration/backfill lock duration/rehearsal, retention/audit policy và coordinated
  M14→M16 backend/client rollout. Không apply staging/production trong M16.

Không chạy Flutter analyze/test, DB/concurrency/Deno, emulator/device/manual/provider
E2E trong implementation M16. Chỉ sinh localization, format và kiểm tra whitespace.
Không deploy/commit/push. M17 sau đó đã được duyệt và triển khai source; xem checklist bên dưới.


## M17 tests đã viết, CHƯA CHẠY

Chi tiết: [M17 administration/live operations](m17-administration-live-operations.md).
Không kết luận PASS từ việc cài dependency, format hoặc gen-l10n.

- DB: `supabase/tests/database/admin_operations_test.sql` (auth/MFA/RBAC/revocation,
  final Owner, audit, CSV/content/live game, purchase price/receipt, adjustments,
  reports/moderation/announcements/config). Existing economy DB tests giữ assertions,
  bổ sung expected-price argument.
- Concurrency: `supabase/tests/concurrency/admin_races.py` (local-only), adjustment+
  purchase/retry, price edit/purchase race, opposing Owner changes, ledger conservation.
  Fixtures/audit giữ lại có chủ đích; dùng disposable local DB, chạy pgTAP trước races.
- Admin: `apps/admin-web/tests/{auth,policy,csv}.spec.ts` cho MFA/revocation/session,
  route permissions, safe forms và bounded CSV/error handling.
- Flutter: `test/features/live_ops/live_ops_test.dart`, cập nhật economy controller
  tests và repository fakes cho expected-price conflict/refresh/new confirmation.

Checklist khi mở validation:
- [ ] Review/apply3 migrations M17 sau M16, không sửa lịch sử; rehearsal trên snapshot.
- [ ] Flutter analyze/full tests; admin npm test/build (vue-tsc included).
- [ ] pgTAP toàn bộ M12–M17 và concurrency, Deno regression suites.
- [ ] Không lộ secrets trong admin dist/env/logs; CSP/HTTPS/headers, route bypass/RPC
  trực tiếp, AAL1/2, revoked JWT/membership, no self-escalation và concurrent final Owner.
- [ ] Price change giữa confirm và purchase, receipt replay sau đổi giá/deactivate,
  adjustment+purchase+reward đồng thời, ledger/audit exact once và failed reason rollback.
- [ ] Word edit/deactivate/import đồng thời start/final guess; existing active games và
  reserved options giữ nguyên; unsafe category/difficulty/pool bị chặn; CSV rollback.
- [ ] Reports arbitrary/unrelated/self denial, trusted contexts, concurrent duplicate,
  daily limit24h boundary, privacy/internal notes, no automatic penalty.
- [ ] Announcements draft/schedule/expire/archive/visibility/VIEN, plaintext, account
  switch/resume/error, no per-player fanout; report modal closes on session/game change.
- [ ] Config type/range/CAS/permissions, no M16 limit/SSV/game rule changes.
- [ ] Admin stale-response isolation on route/user/logout/revocation, MFA QR lifecycle,
  network retry, page50/offset bounds, desktop/mobile/keyboard/large-text accessibility.
- [ ] EXPLAIN/large-data dashboard/content/reports/ledger, index costs, retention policy.
- [ ] Trusted Owner/MFA backup/recovery, report/adjustment caps/dual approval policy.
- [ ] M14 coordinated upgrade + M17 purchase3args: block incompatible clients, refresh
  schema cache, rehearse staging and approve release separately. Không deploy trong M17.

Chưa chạy Flutter analyze/test, DB/concurrency/Deno, admin build/test/typecheck hoặc
emulator/device/E2E. Không apply migrations, tạo admin thật, deploy, commit hay push.


## M18 — UI/UX tests viết, CHƯA CHẠY

[Kiến trúc, assets và giới hạn](m18-ui-ux-product-polish.md).
Không migration mới, không apply bất kỳ migration cũ nào.

- `test/core/presentation/presentation_test.dart`: device settings persistence/order/
  failure/retry/onboarding flag, sound/haptic disabled, dedup/provider/lifecycle,
  result one-shot, reduced motion/disposal, VI/EN help320px large text, countdown.
- `test/features/game/presentation/role_reveal_screen_test.dart`: bổ sung accessible
  reveal/hidden secret semantics/background hide, giữ tests cũ.
- `apps/admin-web/tests/presentation.spec.ts`: modal keyboard focus/permission states.

Checklist M20 (chưa thực hiện):
- [ ] Flutter analyze/full tests và admin test/build/typecheck; DB/concurrency/Deno
  regression M12–M17 giữ nguyên, không bỏ vì M18 presentation-only.
- [ ] VI/EN walkthrough tất cả screens, onboarding skip/complete/replay và restart.
- [ ] Device Settings persistence/failure/retry; locale switch không reset session.
- [ ] Reduced motion OS/local, text scale200%+,320px/tablet/safe areas/keyboard,
  VoiceOver/TalkBack/focus order/touch targets/contrast; admin keyboard/modal/table.
- [ ] Secret boundaries mỗi phase/account/game, lifecycle/app switcher snapshots,
  Android back/iOS navigation và explicit leave/recovery khi mất mạng.
- [ ] Countdown drift/server updates/reconnect; stale confirmation không submit
  sang phase/round/game/account khác; repeated realtime không replay cue/rewards.
- [ ] Physical-device haptics unsupported/disabled; provider UI không bị audio/rung
  ngắt. Sound hiện Noop; sau duyệt assets mới kiểm mixing/lifecycle/disposal thực.
- [ ] Result replay/refresh/restart không tạo reward mới/animation giả, purchase
  expected-price/idempotency giữ nguyên; ads/consent/Remove Ads regression.
- [ ] Admin revoked/MFA/session-expired/denied states không mất guard khi đổi locale.
- [ ] Profiling low-end device/FPS/memory/rebuild/timers; chưa có measured claims.
- [ ] Duyệt branding/store icon/art/sound license, motion/haptic defaults, first-play
  UX; M19 nối APP_VERSION chính xác với build metadata.

Chỉ dependency/localization/format/whitespace được chạy; tất cả acceptance hoãn.
Không bắt đầu M19, deploy, commit/push hoặc thay provider config trong M18.

## M19 — Release foundation: tests written, NOT RUN

- `tool/release/prepare_test.py`: development, missing-field and placeholder rejection (NOT RUN).

- `supabase/tests/database/account_lifecycle_test.sql`: guest/nonanonymous confirmation,
  cross-account denial, duplicate request, old-JWT RPC/direct RLS rejection, active membership,
  profile scrub, SSV +0, Auth removal partial boundary, retained RC refund ownership, Owner/MFA.
- `supabase/functions/account-deletion/handler_test.ts`: missing auth, verified UID vs body,
  missing request, partial failure with sanitized response.
- `test/features/release/release_test.dart`: numeric build boundaries, unknown config, UTC
  maintenance window, bounded typed local diagnostic snapshot.
- `test/features/release/support_screen_test.dart`: unauthenticated support VI/EN, narrow layout
  and 200% text, actual metadata provider override.
- `apps/admin-web/tests/release.spec.ts`: M17 permissions remain applicable to release config.

M20 must additionally cover:
- [ ] Complete migration chain, upgrade preservation, Auth FK detachment, function OID/default
  grants and wrappers, direct/RPC/realtime revocation; all existing suites unchanged.
- [ ] Recent-session expiry/replay/UID switch, revoked Auth session, lost guest session, Google
  identity, cancel/submit/status/timeout/retry, lease expiry and concurrent Edge/worker deletion.
- [ ] Cross-account social mutations vs deletion, multiple simultaneous deletions, provider and
  match rewards vs deletion; lifecycle barrier lock order/latency/deadlocks/throughput.
- [ ] Every active phase and abandoned all-offline game, existing timer progression, final guess,
  exact-once rewards, leave/host cleanup, clue scrub and balance extinguishment/ledger parity.
- [ ] Auth removed but DB finalize unavailable; worker resumption/fairness, backup re-deletion,
  identity cannot be resurrected, public code never reused, RC source never reassigned.
- [ ] Late/duplicate/conflicting SSV and RC refund/update callbacks after deletion, 9/10/11 daily
  regression and UTC retries; no service-role leakage or secret/query/body logging.
- [ ] Required/optional/unknown versions per platform, actual numeric native build metadata,
  maintenance windows/revision/audit/MFA/conflict, no active-game interruption, support accessible
  above gate, keyboard/back/focus/large-text and recovery after transient network errors.
- [ ] Production config negative tests, test-ad/debug signing rejection, permissions/privacy
  manifests/ATT decision, admin HTTPS/CSP/session/revoke, public URLs/verified support process.
- [ ] Diagnose with token/word/PII canaries; ring bound, no automatic sharing, correct categories.
- [ ] Final retention/legal/community enforcement, operator/contact/audience, purchase restoration
  after deletion, assets/audio and store disclosure decisions.

Full dependency order, expected outcomes/evidence/severity/status:
[docs/m20-acceptance-plan.md](m20-acceptance-plan.md). All entries NOT RUN or BLOCKED.
No analyze/full tests/DB/concurrency/Deno/admin build/typecheck/device/provider/release build ran
in M19. No deployment, migration application, production data change, commit or push.

## M20.A — kiểm kê hoàn tất, suites vẫn deferred

[Baseline/readiness](m20-a-baseline-readiness.md): READY WITH REQUIRED ACTIONS.
Doctor thành công, cached Deno/Supabase sẵn có, Docker local đang chạy.
Chưa cho phép reset/apply/tests; phải xác minh disposable target vì race harness
gắn cứng container hiện hữu. Remote migration baseline chưa xác minh.
38 Flutter test files,18 DB SQL,9 race scripts,4 Edge test files,5 admin test files;
đây là số file, không phải test PASS. M20.B chỉ bắt đầu sau approval riêng.

## M20.B checkpoint 2026-12-03 — BLOCKED

[Backend evidence](m20-b-backend-validation.md): isolated project m20b-q0hp07rs;
18/21 migration chạy, file19 admin_queries lỗi cú pháp,20–21 chưa chạy.
Chờ duyệt sửa migration có deployment status chưa xác minh; chưa sửa migration.
Prefix18:16 DB suites/521 assertions và9 race suites PASS; không phải full schema M19.
Edge25 tests/check/lint PASS sau sửa lint mock. Remote migration history timeout.
Upgrade/data preservation/full backend regression chưa hoàn tất; M20.C NOT STARTED.
