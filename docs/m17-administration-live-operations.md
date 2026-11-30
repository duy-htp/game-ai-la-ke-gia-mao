# M17 — Administration & Live Operations

Implementation source complete; **INTEGRATION / ACCEPTANCE DEFERRED**.
Không apply migration, tạo tài khoản quản trị thật, chạy suite, deploy hoặc commit.

## Kiến trúc và quyền

`apps/admin-web` là ứng dụng Vue 3 + Vite + TypeScript, Composition API, Pinia,
Vue Router và Supabase JS. Không có database phụ, Edge Function quản trị, service-role
trong browser hoặc mock production data. UI VI/EN, responsive desktop-first;
repository chỉ gọi bảy RPC admin được liệt kê cố định. Mỗi RPC privileged kiểm tra
membership từ DB, non-anonymous account, JWT AAL2 và granular permission.

| Nhóm quyền | Owner | Administrator | Content Manager | Moderator | Viewer |
|---|---|---|---|---|---|
| dashboard.read | Có | Có | Có | Có | Có |
| players.read | Có | Có | — | Có | — |
| content.read/write | Có | Có | Có | — | — |
| catalog.read/write | Có | Có | Có | — | — |
| catalog.price.write | Có | Có | — | — | — |
| economy.read | Có | Có | — | — | — |
| economy.adjust | Có | — | — | — | — |
| achievements.read/write | Có | Có | Có | — | — |
| moderation.read/write | Có | Có | — | Có | — |
| announcements.read/write | Có | Có | Có | — | — |
| configuration.read/write | Có | Có | — | — | — |
| audit.read | Có | Có | — | — | — |
| administrators.manage | Có | — | — | — | — |

Client không gửi actor UID; role/email domain/user metadata không cấp quyền. Route
checks và sidebar chỉ là UX. Server kiểm tra lại mỗi lần gọi, kể cả idempotent retry.
Revocation dùng advisory lock exclusive; operations đang chạy giữ shared lock đến
commit, sau khi revocation commit mọi request mới bị từ chối. Owner không tự sửa
membership; final active Owner có trigger bảo vệ. Role definitions không client-editable.
Permission refresh ở navigation/resume/token refresh; đổi UID/quyền làm invalid cache.
Dữ liệu đến muộn ở list/detail/mutation/CSV/MFA không được đưa sang context khác.

## Provisioning an toàn — chỉ thực hiện ở đợt M20 được duyệt

1. Trusted operator tạo tài khoản Auth riêng qua kênh quản trị tin cậy, xác minh
   email/ownership; không dùng tài khoản anonymous và không bật đăng ký admin công khai.
2. Kiểm tra UID trên Auth rồi provisioning Owner đầu tiên ngoài public app. Mẫu SQL
   dưới đây chứa placeholder, **không chạy trong M17**:

   ```sql
   begin;
   select pg_advisory_xact_lock(170017,1);
   insert into public.administrators(user_id,role,active)
   select id,'owner',true from auth.users
   where id='<VERIFIED_ADMIN_UUID>'::uuid and is_anonymous is false;
   commit;
   ```

3. Đăng nhập email/password tại admin app. AAL1 chỉ trả yêu cầu MFA, không trả quyền.
   Enroll TOTP, quét QR và xác thực bằng mã 6 số; các privileged RPC yêu cầu AAL2.
   QR chỉ ở bộ nhớ component, không log/lưu file. Không dùng QR/secret thật trong docs.
4. Owner dùng trang Administrators để cấp các role khác với reason và confirmation;
   đối tượng phải là Auth account đã được trusted operator tạo trước. Không tạo user
   trong web. Backup Owner, MFA recovery và operator access cần chốt ở M20.
5. Session browser dùng sessionStorage riêng `impostor-admin-auth`, không chung
   Flutter session. Logout scope local và xóa local cache. Không log password/JWT.

Bootstrap đầu tiên là thao tác trusted operator, cần external change record; các
membership changes sau đó qua RPC có audit. App không cung cấp MFA bypass hoặc
password reset/admin signup. [Supabase MFA API](https://supabase.com/docs/reference/javascript/auth-mfa-challengeandverify).

## Chức năng vận hành

Dashboard chọn tối đa 31 ngày UTC inclusive. Metrics: total profiles, new profiles/
completed matches theo ngày, current rooms theo phase, credits/debits theo nguồn,
rewarded grants, active Remove Ads entitlements, active words/catalog/unlocks và
pending reports. Không có online presence/revenue/retention/provider revenue; hiển
thị rõ unavailable. Total counts cần EXPLAIN/data-volume validation, không có SLA.

Player lists page50, offset≤10000; exact code hoặc display-name prefix≥2. Detail có
public profile, creation date, XP/stats/coins, equipped/owned cosmetics (200 gần nhất,
`inventory_truncated` nếu vượt), moderation gần nhất20 chỉ với moderation.read.
History coins có page50/source/date filters. Không auth metadata/token/friend graph,
impersonation, profile deletion/merge/edit tùy ý hoặc game roles/secret associations.

Content: list/search/category/difficulty/active, edit/create VI/EN, revision CAS,
normalized duplicate VI hoặc EN detection. Category mới phải draft inactive, thêm
words rồi activate. Không delete. Admin dùng gate exclusive, game content selection
và reservation dùng gate shared; M13 live-word guard vẫn bảo vệ words/guess choices
đang referenced. Active pool phải đủ4 unique labels; nếu có legacy duplicate cần
ít nhất7 cặp label globally unique để bảo đảm greedy reservation luôn có4 lựa chọn.
Không cho làm rỗng active category, category/difficulty cell vừa có dữ liệu, hoặc
filter của waiting room. Không tự đổi gameplay fallback/rules.

CSV UTF-8 ≤1MB, ≤200rows, header chính xác
`word_vi,word_en,category_id,difficulty,is_active`. Preview chạy cùng server validator
trong subtransaction rồi rollback; errors theo row (row0 là whole-pool health).
Apply revalidates và all-or-nothing, audit count; replay cùng request không import lần2.
Sequence có thể có gaps sau preview/rollback, không có content/audit record từ preview.
Không sửa legacy duplicate hàng loạt tự động; cần biên tập có kiểm soát.

Catalog quản lý metadata VI/EN, rarity/order/active, approved glyph/asset references;
không URL tùy ý. Tạo item hoặc đổi giá cần catalog.price.write. Non-price Content
Manager giữ nguyên price. Ownership/equipment/old receipts không đổi khi deactivate.
Price history là audit `save.catalog` lọc target; hiển thị before/after price.
Allowlist hiện tại 14 avatar glyphs, frame_gold/frame_violet,
title_detective/title_master; artwork/balancing cuối cùng deferred.

**Purchase protocol thay đổi:** `purchase_cosmetic(text,uuid,integer)` nhận
`p_expected_price`. Lock profile, kiểm tra receipt trước, lock catalog FOR SHARE rồi
so sánh expected price với authoritative price. Mismatch trả `price_changed`, không
charge/receipt; Flutter refresh rồi yêu cầu confirm mới. Retry thành công trả receipt
cũ dù giá đã đổi. Helper M15 rename, thu hồi execute public/anon/authenticated;
không còn public 2-argument endpoint. Giá client chỉ là precondition.

Economy Owner-only adjustment: exact player code, nonzero integer, reason5..500,
confirmation + UUID, default max±500 mỗi request, configurable1..1000. Không bulk,
không balance<0; lock profile; existing M15 profile trigger tạo ledger adjustment,
source_ref `admin:<actor>:<request>`. Audit+balance+ledger+receipt atomic. Không
thay XP/match rewards, SSV **+50 / 10 successful grants / 500coins UTCday**.
Giới hạn là per-request, không daily budget hoặc dual approval; cần quyết định riêng.

Achievements chỉ edit tên/mô tả/icon/order/is_active; không sửa metric/threshold,
thêm condition SQL hoặc revoke unlock. M16 reconciliation/unlock semantics giữ nguyên.

Reports: optional description≤500, 5categories; context server xác nhận accepted
friend, incoming request/trusted received notice, overlapping room membership hoặc
completed shared game. Outgoing request/block tự tạo không đủ. Không self/unrelated
report. Limit provisional10attempts/người/UTCday kể cả invalid/retry; same target+
category trong24h trả report cũ. Reporter chỉ xem id/category/status/date; không note.
Queue/note private chỉ moderation.read; pending→under_review/dismissed,
under_review→under_review/resolved/dismissed; terminal không reopen. Không ban/kick,
XP/coin penalty hoặc termination. Policy enforcement và retention chưa được duyệt.

Announcements: draft→publish/archive, VI/EN plain text, severity info/notice,
start/expiry, preview+confirmation, author và audit; archived immutable trong app.
Player RPC trả tối đa20 published eligible, không tạo notification từng người.
Flutter Home expansion cards refresh khi mount/resume/retry, ẩn khi expiry. Không
push/realtime global broadcast, HTML execution hoặc deep links. Publication mới
trong khi Home đứng yên đợi lần refresh/resume tiếp theo.

Typed config: announcements_visible boolean defaulttrue; catalog_featured_count
integer0..24 default6; adjustment_max integer1..1000 default500 (đổi giá trị này cần
thêm economy.adjust). Required CAS/reason/audit; database constraints validate.
M16 social_config chỉ đọc; không thay provisional limits hoặc game/security/SSV rules.

Audit append-only: actor/action/target/server timestamp/reason/request/before/after/
outcome; mutation + audit + idempotency receipt cùng transaction. Words chỉ structural
metadata, không raw word text/game mapping; moderation chỉ status/revision, không
report description/note. Announcements audit status/times/revision, nội dung xem tại
resource. Failed transaction rollback không lưu audit success; rejected login/security
telemetry và retention thuộc release policy M19/M20. Trusted DB operator vẫn là trust
boundary; application không update/delete audit và không retention auto-delete.

## Schema / API / compatibility

Ba migrations mới sau M16, **chưa apply**:

1. `20261204010000_admin_foundation.sql`: 8tables admin_role_permissions,
   administrators, admin_requests, admin_audit, operational_config,
   system_announcements, player_reports, report_attempts; FORCE RLS/revoked grants,
   auth/audit/owner guards, admin_revision4existingcatalog/contenttables,
   player announcements/report RPCs và checked purchase.
2. `20261204020000_admin_operations.sql`: content gate/wrappers, validated writes,
   imports, economy adjustments, CAS và idempotency.
3. `20261204030000_admin_queries.sql`: indexes, bounded projections, report targets,
   get_my_economy wrapper reads featured_count từ operational_config.

Admin RPCs: admin_session(), admin_dashboard(date,date),
admin_list(text,integer,jsonb), admin_player(text),
admin_save(text,text,bigint,jsonb,text,uuid), admin_adjust_coins(text,integer,text,uuid),
admin_import_words(jsonb,boolean,text,uuid).
Player RPCs thêm: get_live_announcements(), report_player(text,text,text),
get_my_reports(bigint), get_report_targets(). purchase_cosmetic cập nhật ở trên;
get_my_economy giữ signature, thêm featured_count.

SECURITY DEFINER search_path rỗng, schema-qualified business tables, grants từng RPC,
không broad table access. Không DDL sửa historical migrations M12–M16. Lock order:
membership gate→request gate→content/config/catalog/profile resources theo operation;
coin mutations cùng profile lock, content mutations cùng content gate. Không cần
service-role ở browser. Không admin Edge Function hoặc arbitrary SQL/RPC endpoint.

Bắt buộc coordinated backend/client upgrade M14 vẫn còn; M17 bổ sung breaking purchase
signature. Chỉ triển khai khi validation được mở: review/backup, migration rehearsal
đúng thứ tự trên disposable local rồi staging, refresh PostgREST schema cache, kiểm
tra quyền/helper revokes và active game invariants; rollout Flutter mới + admin bundle
cùng backend. Client cũ purchase2args phải được chặn/force upgrade theo kế hoạch
release, không mở lại helper unchecked để tương thích. Không thực hiện các bước này
trong M17.

## Test sources và validation hoãn

- DB admin_operations_test.sql: normal/metadata-spoof denial, AAL1/2, role matrix,
  final Owner/self-change/revocation, FORCE RLS/direct grant denial, CSV preview/
  duplicate/apply retry, audit immutable, content live guard, price conflict/receipt,
  bounded adjustment/ledger, reports/context/duplicates/rate cap/workflow, config CAS/
  range/unknown fields, announcement draft/published/expired/config visibility.
- concurrency/admin_races.py: adjustment+purchase, adjustment retries, price change
  vs confirmation, opposing Owner demotions, ledger conservation. Fixed local Docker
  container, random fixtures; retains immutable audit/fixtures. Dùng disposable local
  DB, pgTAP trước race, không dùng shared/production DB hoặc tắt audit để cleanup.
- Admin Vitest policy/auth/csv: granular routing, MFA, revocation, late response after
  logout, retry, allowlisted forms, malformed/oversized/formula CSV.
- Flutter economy_controller_test: expected price forwarded, conflict refresh + new
  explicit confirmation/request; existing network retry/stale session tests giữ.
- Flutter live_ops_test: VI/EN plaintext/expiry/retry, reports request/error/retry và
  announcement stale response. Existing social/economy suites cập nhật signature.
- Existing progression_economy_test.sql / economy_races.py cập nhật expected price,
  không bỏ assertions cũ.

**Tất cả test mới/cập nhật CHƯA CHẠY.** Flutter analyze/test, DB/concurrency/Deno,
admin test/build/typecheck, emulator/device/E2E đều hoãn. npm dependencies đã cài
với --ignore-scripts; format/localization generation không chứng minh compile hoặc
runtime correctness. M20 cần thêm adversarial grants/JWT tests, concurrent content
start/edit, large datasets/EXPLAIN, MFA enrollment/recovery, account switching,
small-screen/accessibility và migration rollback/rehearsal; xem deferred-validation.

## Chính sách còn cần chốt và M18

RBAC matrix, report cap10/day & duplicate24h, adjustment±500/max1000, dual approval,
audit/report retention, administrator lifecycle/MFA recovery, suspension policy,
asset approval và final price balancing cần product/security approval trước release.
Không production signing/provider setup trong mốc này.

M18 đề xuất UI/UX & Product Polish: thống nhất mobile/admin loading/error/empty,
accessibility, large text/keyboard/focus, onboarding/help, VI/EN editorial, responsive
layout và artwork. Không tự mở rộng game/auth/rewards hoặc chạy acceptance chưa duyệt.
