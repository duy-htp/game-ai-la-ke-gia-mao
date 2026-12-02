# Product completion roadmap

## Chiến lược được phê duyệt

Feature Completion First. Hoàn thiện implementation trước, tích hợp và acceptance
ở M20. Viết test cùng tính năng nhưng hoãn chạy full Flutter analyze/test, DB,
concurrency, Deno, emulator/device/E2E; không deploy hoặc cấu hình provider.
M12: **FEATURE COMPLETE — INTEGRATION AND ACCEPTANCE DEFERRED**.
Đây không phải production-ready hoặc release-ready.

## Đối chiếu M1–M12

| Mốc | Implementation hiện có | Phần cần giữ lại/tái sử dụng |
|---|---|---|
| M1–M3 | Flutter nền tảng, localization, guest/profile và private room | Router, repositories, typed errors, RLS |
| M4 | Realtime lobby, host/settings/readiness | Category metadata, room revision, reset ready |
| M5 | Server start, random roles, secret/public snapshots, bilingual words | Không đưa chọn từ/role về client |
| M6–M8 | Clue/discussion/voting/final guess/result/rewards/play again | Four opaque choices; ledger authoritative |
| M9 | Resume/reconnect/refetch, generation/revision recovery | Không viết lại recovery |
| M10 | Profile, stats, private paginated history | Không sao chép progression/history |
| M11 | Monetization authority/adapter foundation | Deployed migration bất biến |
| M12 | Google/Guest Auth, SSV +50/10/500, UMP, RevenueCat, signing guards | Feature complete; integration/acceptance hoãn |

## M13 — Game Content & Word Management (được phê duyệt)

Đã triển khai source, chưa thực thi validation/migration:
- Tái sử dụng categories/words với VI/EN, difficulty 1–3, active flag, created_at;
  thêm updated_at, selection indexes và room difficulty nullable (random).
- Danh sách category từ server; host chọn category/difficulty, random mặc định;
  member read-only, thay đổi setting reset ready. Timer/impostor defaults giữ nguyên.
- Chọn từ active trong category active, filter strict. Ưu tiên chưa xuất hiện trong
  10 ván gần nhất của cùng room. Nếu toàn bộ pool đã dùng, cho lặp trong đúng filter;
  không tự chuyển category/difficulty. Không có từ thì trả lỗi thân thiện.
- Reserve bốn lựa chọn Final Guess lúc start; ưu tiên cùng category/difficulty,
  fallback sang active pool khác để đủ distractors. Label VI và EN phải khác nhau.
  Không đủ bốn thì transaction start rollback. Giữ opaque choice ID và phase gating.
- Chặn sửa nội dung word đang dùng trong ván; có thể deactivate, vẫn giữ choices
  đã reserve. Nội dung không bị expose qua authenticated SELECT/RPC.
- Thêm 248 mục VI/EN, giữ 100 mục trước: mục tiêu thư viện 348 mục trên baseline
  chưa tùy biến. Migration skip trùng VI/EN, không overwrite nội dung hiện có.
- Metadata category được phép đọc; không có player-facing content admin API.

Acceptance khi mở validation: filter/random đúng, readiness/revision đúng,
recent avoidance/fallback đúng, active/dedup đúng, four choices hợp lệ, secret
không lộ trước phase, host/member permissions, UI VI/EN/loading/retry, >=300 từ.

DB: `20261130010000_word_content_management.sql` và
`20261130020000_vietnamese_word_library.sql`. Phụ thuộc schema M4–M8;
triển khai sau các migration M12 theo lịch sử, Flutter mới cần RPC mới.

Quyết định nhỏ có thể đảo ngược: cửa sổ 10 ván, random difficulty=null, phân loại
editorial 1/2/3, fallback chỉ nới recent exclusion. Không đổi XP/coins/timer/roles.
VI/EN tiếp tục là hai cột hiện có: không thêm language picker hoặc locale mới.

## M14 — Room & Gameplay Completion

Đã triển khai source, validation deferred. Chi tiết: [M14](m14-room-gameplay.md).
Copy/share native VI/EN; lobby lỗi/retry và settings conflict; CAS theo room ID +
revision phía server; chặn duplicate/late responses; secret scoped theo game;
result bản thân/voting, replay isolation và leave confirmation. Giữ nguyên engine,
rules, recovery, rewards và auth. Migration mới:
`20261201010000_room_settings_revision.sql`, chưa apply; client cũ không tương thích
RPC settings mới. Test viết/cập nhật chưa chạy; không coi là release-ready.

## M15 — Progression & Economy

Đã triển khai source, validation deferred. Chi tiết: [M15](m15-progression-economy.md).
Giữ profiles.coins và reward/XP rules; audit ledger với opening balances, không
replay lịch sử. Catalog avatar/frame/title giá server; purchase atomic/idempotent,
inventory permanent theo UID, equip/default và public equipped-only projection.
Profile progression, shop/inventory/history VI/EN, server-only balance update.
Migration mới `20261202010000_progression_economy.sql`, chưa apply; M14 coordinated
upgrade vẫn giữ. Giá/artwork provisional, không pay-to-win hoặc paid coin packages.

## M16 — Social & Player Engagement

Đã triển khai source, **VALIDATION DEFERRED**. Chi tiết: [M16](m16-social-engagement.md).
Public code 8 ký tự, exact discovery, friend requests/canonical pair, block/privacy,
waiting-room host invitations qua join_room, private persistent notifications,
leaderboards XP/wins/rate và 10 achievements từ stats/inventory hiện hữu. UI VI/EN
Home/Profile/Lobby; session/page generation guards. Không thay reward/economy/auth.
Migration mới `20261203010000_social_engagement.sql`, chưa apply. Defaults/limits
provisional; không phải release acceptance. M14 coordinated upgrade vẫn bắt buộc.

## M17 — Administration & Live Operations

Đã triển khai source, **VALIDATION DEFERRED**. Chi tiết: [M17](m17-administration-live-operations.md).
Admin Vue3/TypeScript riêng, MFA/RBAC DB, dashboard, players/content/catalog/economy/
achievements/moderation/announcements/config/audit. Owner-only bounded adjustments;
Flutter reports/announcements; expected-price purchase precondition bảo vệ giá đã
confirm và receipt retry. Ba migrations `20261204010000`–`20261204030000` chưa apply.
Không sửa auth/game/reward rules. Tests viết chưa chạy; M14 coordinated upgrade còn
bắt buộc và bổ sung purchase RPC3args. Không deploy/commit/push.

## M18 — UI/UX & Product Polish

Đã triển khai source, **VALIDATION DEFERRED**. [Chi tiết M18](m18-ui-ux-product-polish.md).
Giữ navy/purple/gold identity, theme/components, Home hierarchy, device Settings,
first-play Help VI/EN, gameplay hints/selection/countdown, best-effort privacy shield,
optional haptics và Noop sound adapter (chưa có audio assets). Responsive gutters,
reduced motion, result decoration dedup và admin accessibility consistency.
Không migration/business-rule changes. Tests viết chưa chạy; M14/M17 coordinated
upgrade vẫn giữ nguyên. Không deploy/commit/push.

## M19 source hoàn tất; M20 validation theo từng gate

| Mốc | Scope đề xuất / phần đã có | Phần thiếu cần chốt | Phụ thuộc / DB dự kiến | Acceptance đề xuất |
|---|---|---|---|---|
| M19 Release Foundation | Lifecycle, release config, support, legal/store/runbooks source | Validation và quyết định phát hành còn chặn | M12/M18 + 2 migration M19 | Source checkpoint, chưa deploy |
| M20 Full Integration, Acceptance & Release | Kế hoạch validation tập trung | Chạy lại toàn bộ tests và provider/device E2E, rehearsal rồi release được duyệt | Tất cả mốc trước | Chỉ đánh dấu PASS theo bằng chứng thực chạy |

Cần chủ sản phẩm duyệt trước phát hành: luật host kick/rejoin/room expiry,
progression và tiêu coins, social/privacy, admin quyền, locale mới/category premium.
Không triển khai Apple/Facebook hay thay đổi monetization theo roadmap đề xuất.

M19 đã triển khai nguồn. M20.A đã được phê duyệt và kiểm kê; M20.B trở đi cần gate riêng.
Validation M12–M18 vẫn hoãn; implementation không đồng nghĩa acceptance.

## M19 — Release Foundation (source checkpoint)

Đã bổ sung nguồn xóa tài khoản, release configuration/version/maintenance, support và
chẩn đoán giới hạn, nền tảng packaging, legal/store drafts và runbooks.
Hai migration mới 20261205010000/20261205020000, chưa áp dụng.
[Chi tiết và giới hạn](m19-release-foundation.md), [kế hoạch M20](m20-acceptance-plan.md).
Không coi checkpoint này là đã validate hoặc production-ready. Legal/retention, moderation,
SDK disclosures/ATT, provider/signing, assets và toàn bộ acceptance còn chặn phát hành.
M20.A: READY WITH REQUIRED ACTIONS; B–G NOT STARTED. Xem [baseline M20.A](m20-a-baseline-readiness.md).

## Chuyển sang Validation & Release

M1–M19 feature scope được đóng băng. M20.A chỉ kiểm kê, không chạy full suites.
Baseline `develop` / `a6e233f M19` sạch trước khi sửa tài liệu; không mất implementation.
Không tự chuyển B, apply migration hoặc deploy. Historical PASS không thay acceptance hiện tại.

## M20.B checkpoint 2026-12-03 — BLOCKED

[Backend evidence](m20-b-backend-validation.md): isolated project m20b-q0hp07rs;
18/21 migration chạy, file19 admin_queries lỗi cú pháp,20–21 chưa chạy.
Chờ duyệt sửa migration có deployment status chưa xác minh; chưa sửa migration.
Prefix18:16 DB suites/521 assertions và9 race suites PASS; không phải full schema M19.
Edge25 tests/check/lint PASS sau sửa lint mock. Remote migration history timeout.
Upgrade/data preservation/full backend regression chưa hoàn tất; M20.C NOT STARTED.
