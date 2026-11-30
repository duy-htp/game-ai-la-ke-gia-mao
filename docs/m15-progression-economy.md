# M15 — Progression & Economy

Trạng thái: IMPLEMENTED — VALIDATION DEFERRED. Source/tests đã viết; chưa apply
migration, build native, chạy analyze/test/DB/concurrency/provider E2E hoặc deploy.
M14 client/backend coordinated upgrade vẫn bắt buộc.

## Progression giữ nguyên

Dùng profiles.xp/level và các thống kê games_played/games_won/normal_wins/
impostor_wins/correct_votes từ server. Hiển thị tổng XP, progress 500 XP/cấp theo
quy tắc hiện hữu, XP còn thiếu, số trận thua = played − won và win rate.
Không suy luận từ trang lịch sử trận (có phân trang), không thêm cơ chế cấp XP.

Giữ nguyên match rewards: coins 10 mỗi trận +10 nếu thắng; XP tính theo các
nhánh hiện hữu trong resolve_game_result. Không đổi scoring/timers/victory.
SSV vẫn +50, 10 successful grants mỗi UTC processing day, tối đa 500; giữ nguyên
challenge/signature/allowlist/idempotency/daily rejection. RevenueCat Remove Ads,
UMP và auth không đổi. Không có IAP coins, paid advantage, daily login hay battle pass.

## Một số dư và audit ledger

profiles.coins vẫn là số dư authoritative DUY NHẤT. Không có wallet thứ hai.
Các đường ghi đang có và đường M15:
1. complete_profile: tạo profile số dư ban đầu 0 theo logic cũ.
2. private.resolve_game_result: game_rewards chặn duplicate; credit coins match.
3. process_verified_ad_reward: M12 service-role-only, ad_rewards và challenge
   chặn duplicate; chỉ status granted mới +50.
4. purchase_cosmetic: debit coins để sở hữu cosmetic.
5. Trusted direct SQL adjustment nếu vận hành thực hiện: không có admin adjustment
   RPC hoặc client grant endpoint được thêm. Trigger ghi là adjustment.

coin_transactions chỉ audit thay đổi thực trên profiles, không tự cấp/trừ tiền:
- opening, match, rewarded_ad, purchase, adjustment; integer delta, balance_after,
  server clock timestamp, source_ref, unique(player_id,source_ref), bigint ID.
- source_ref match:<game_rewards.id>, rewarded_ad:<provider_event_id>,
  purchase:<request_id>, adjustment:<server UUID>; opening có ID cố định theo UID.
- Các hàm reward hiện hữu được CREATE OR REPLACE với cùng logic/amount/permission,
  chỉ thêm context audit trước UPDATE. Trigger tiêu thụ context trong transaction.
- Audit INSERT lỗi thì toàn bộ balance/reward/purchase transaction rollback.
- Trigger ghi cả trusted adjustment tương lai; không log token/challenge/credentials.
- Không tự ý DELETE/UPDATE audit rows. Privileged SQL vẫn là trusted boundary,
  M17 cần audit/operator workflow riêng nếu bổ sung công cụ quản trị.

Migration khóa profiles trong transaction, chụp mỗi số dư thành opening row,
không sửa coins/XP/avatar, không replay game_rewards/ad_rewards và không bịa
lịch sử trước mốc đó. Profile mới cũng có opening row (kể cả zero).
Tổng opening + delta bằng số dư hiện tại, nếu privileged operator không can thiệp
vào ledger hoặc disable trigger. Đây là audit phục vụ đối soát, không ví thứ hai.

History RPC owner-only, cursor ID giảm dần, 20/page mặc định, max 50. ID được cấp
trong profile row lock nên pagination của một owner ổn định; refresh để thấy giao
dịch mới. Response chỉ trả row của auth.uid(); không nhận player ID.

## Catalog và giá tạm thời

| ID | Loại | Coins |
|---|---|---:|
| avatar_01 … avatar_12 | Avatar miễn phí hiện hữu | 0 |
| avatar_robot | Avatar Robot | 300 |
| avatar_astronaut | Avatar Phi hành gia | 1.200 |
| frame_gold | Khung vàng | 500 |
| frame_violet | Khung tím | 2.000 |
| title_detective | Danh hiệu Thám tử | 500 |
| title_master | Danh hiệu Bậc thầy suy luận | 3.000 |

Giá seed tạm thời trong phạm vi được duyệt, không phải economic balancing cuối.
Flutter không hard-code giá. Catalog có name/description VI/EN, asset_ref,
rarity, active, order, timestamps; giá/update do trusted server quản lý.
ID/kind/free eligibility bất biến sau tạo để ownership không đổi nghĩa.
Inactive không mua mới; owned vẫn hiện inventory và được equip.
Free avatars không mất quyền sử dụng, không phải mua lại.

Assets: Unicode/system emoji, code-drawn borders và text titles; không tải artwork
ngoài. Đây là placeholder/presentation resources cho M18; glyph có thể khác giữa
thiết bị. Frame mới ngoài hai asset IDs hiện tại dùng fallback tím, cần mapping
renderer trước khi thêm artwork mới trong catalog.

## Purchase và concurrency

purchase_cosmetic(p_item_id text,p_request_id uuid):
- Chỉ nhận item/request IDs, derive owner từ auth.uid().
- Khóa profile FOR UPDATE, kiểm tra receipt theo (UID,request); rồi catalog FOR SHARE.
- Request đã thành công: same item trả receipt cũ + economy hiện tại, kể cả item
  đã inactive/đổi giá; khác item trả purchase_request_conflict.
- Request mới: validate item/active, kiểm tra ownership và giá server, đủ coins.
  Debit, ownership, receipt và audit commit cùng transaction.
- Đã sở hữu + request mới: charged=0, giữ nguyên ownership/balance. Free item cũng
  không charge. Zero-change receipt không tạo debit audit giả.
- Request thất bại rollback hoàn toàn, có thể thử lại cùng ID.
- Giá lấy tại processing time, đúng thông báo confirmation; giá hiển thị không
  phải quote khóa giá. Price change/reconfirmation policy có thể chốt sau.
- Profile lock tương thích match UPDATE và SSV profile lock; purchase không lock
  challenge/game/room. Các giao dịch mua không thể cùng chi một số dư.
- Không thêm lock room trong equip để tránh đảo thứ tự room→profile của gameplay.
  M17 batch administration phải giữ thứ tự profile→catalog, tránh catalog→profile
  trong cùng transaction khi cạnh tranh purchases.

## Inventory và equipment

Inventory unique (UID,item), acquired_at/source, RPC-only owner access.
Equipment unique (UID,slot), FK tới inventory cho paid items. RPC kiểm tra kind
và sở hữu. Không trả private inventory của user khác. Google linking giữ UID
nên inventory/ledger không di chuyển; không merge/copy tài khoản.

Paid avatar là overlay, profile.avatar_id vẫn giữ free avatar hợp lệ để client
cũ dùng fallback. Equip free avatar cập nhật avatar_id và xóa paid overlay.
Restore default avatar xóa overlay để dùng free avatar đã chọn trước đó;
frame/title default = không trang bị. Đổi free avatar qua profile editor cũ cũng
xóa overlay; sửa username không xóa cosmetics. Equip/unequip không mất coins.

Private profile/room/game snapshot wrappers chỉ bổ sung cosmetics đang equip
(id/asset_ref/title VI/EN), giữ public/secret separation và thứ tự members/players.
Client cũ bỏ qua field mới. Room hiển thị avatar/frame/title từ snapshot; không
broadcast room revision chỉ vì equip (UI shop nằm ngoài active room); client khác
thấy cosmetic mới ở lần refetch snapshot tiếp theo.

Profile updated_at được giữ monotonic theo row lock; Flutter bỏ profile response
cũ hơn, tránh reward refresh cũ ghi đè balance sau debit. Equip cũng touch profile
timestamp. Không thay đổi Google identity/session rules.

## Flutter

- Profile: total/remaining XP, losses, shop/inventory/history links.
- Home: shop shortcut hoạt động.
- /shop, /inventory, /coin-history dùng chung EconomyScreen với category filters,
  previews, server price/balance, owned/equipped, confirm purchase, loading/busy,
  errors/retry/empty state; inventory equip/default; history credit/debit/page.
- Không optimistic debit. Sau mutation dùng economy/profile response server,
  reload history. Success chỉ sau confirmed RPC.
- Request IDs giữ qua uncertain retry; duplicate ownership bảo vệ cả khi reopen.
- Controller scope UID + session generation, auto-dispose, discard old response;
  history request generation chống page cũ ghi đè refresh mới.
- Thiếu coins có nút về Profile để chủ động dùng rewarded ad M12; không tự chạy ad.
- Không thêm package/native dependency hay provider configuration.

## Migration, tables, RPCs

Mới: 20261202010000_progression_economy.sql.
Sau M12 SSV/entitlement → M13 content/library → M14 room revision.
Các migration lịch sử giữ nguyên. File mới phải chạy atomically trong transaction.

Tables: cosmetic_catalog, cosmetic_inventory, cosmetic_equipment,
cosmetic_purchases, coin_transactions.
RPC: get_my_economy(), purchase_cosmetic(text,uuid), equip_cosmetic(text,text),
get_my_coin_history(integer,bigint).
RLS + FORCE RLS tất cả bảng; no client direct grants/writes; projection qua
authenticated SECURITY DEFINER với search_path rỗng và owner derived từ auth.
Private helpers revoked. Existing reward RPC grants giữ nguyên.
Catalog/inventory không expose credential hoặc private reward payload.

## Tests viết/cập nhật — CHƯA CHẠY

- progression_economy_test.sql: balance/opening, seed price/free avatars, client
  grants, purchase/insufficient/duplicate/retry/conflict/missing/inactive, ownership,
  slots/default, owner history/pages, same-UID upgrade, real local SSV RPC,
  no-negative, audit conservation, frame/title equip.
- complete_game_test.sql: thêm assertions match reward→audit mapping và balance sum,
  giữ các assertions XP/coins/idempotency trước đó.
- tests/migrations/m15_balance_preservation.sql: transaction rehearsal trên DB LOCAL
  disposable ở M14; chụp toàn bộ balances/XP/avatars, apply M15 và kiểm tra opening,
  no replay rồi rollback. Không chạy trên DB đã có M15.
- tests/concurrency/economy_races.py: local Docker only, hai purchases cạnh tranh
  số dư, retry + already-owned, purchase đồng thời verified ad, duplicate SSV,
  audit conservation; cleanup chỉ UUID fixtures của run.
- Flutter economy_controller_test: retry ID, no optimistic success, duplicate busy,
  delayed response/session change, cross-account response, history pages, load retry.
- economy_screen_test: VI/EN server price, confirmation-before-request,
  insufficient/error không báo success.
- equipped_cosmetics_test: backward-compatible snapshot, projection/localization,
  progression fields dùng authoritative profile.

Không chạy các tests trên, Flutter analyze/test, DB/concurrency/Deno, device/provider
E2E. Chỉ gen-l10n, dart format và kiểm tra whitespace diff để hoàn thiện source.

## Giới hạn và quyết định còn mở

Chưa chứng minh migration/build/race/device/provider acceptance. Các blocker
provider/signing M12 và validation M13/M14 vẫn còn. Không coi là release-ready.
Cần duyệt giá cuối, artwork/rarity presentation và policy giá thay đổi giữa xem/mua.
Không có resale/refund/trading/gifting, shop bằng tiền thật hay lợi thế gameplay.
Không cần quyết định mới để hoàn tất implementation provisional hiện tại.

M16 đề xuất: Social & Player Engagement sau khi chốt friend/invite/block/privacy/
moderation và anti-spam rules; tái sử dụng private room invitations M14.
Không tự triển khai M16.

## Danh mục file thay đổi M15

- `docs/deferred-validation.md`
- `docs/m15-progression-economy.md`
- `docs/product-completion-roadmap.md`
- `lib/app/bootstrap.dart`
- `lib/core/router/app_router.dart`
- `lib/core/router/route_names.dart`
- `lib/features/auth/application/app_session_controller.dart`
- `lib/features/economy/application/economy_controller.dart`
- `lib/features/economy/data/supabase_economy_repository.dart`
- `lib/features/economy/domain/economy.dart`
- `lib/features/economy/domain/economy_repository.dart`
- `lib/features/economy/domain/equipped_cosmetics.dart`
- `lib/features/economy/presentation/economy_screen.dart`
- `lib/features/game/domain/game_snapshot.dart`
- `lib/features/home/presentation/home_screen.dart`
- `lib/features/profile/domain/player_profile.dart`
- `lib/features/profile/presentation/avatar_badge.dart`
- `lib/features/profile/presentation/profile_screen.dart`
- `lib/features/room/domain/room_snapshot.dart`
- `lib/features/room/presentation/room_screen.dart`
- `lib/l10n/app_en.arb`
- `lib/l10n/app_localizations.dart`
- `lib/l10n/app_localizations_en.dart`
- `lib/l10n/app_localizations_vi.dart`
- `lib/l10n/app_vi.arb`
- `supabase/migrations/20261202010000_progression_economy.sql`
- `supabase/tests/concurrency/economy_races.py`
- `supabase/tests/database/complete_game_test.sql`
- `supabase/tests/database/progression_economy_test.sql`
- `supabase/tests/migrations/m15_balance_preservation.sql`
- `test/features/economy/economy_controller_test.dart`
- `test/features/economy/economy_screen_test.dart`
- `test/features/economy/equipped_cosmetics_test.dart`

`git diff --check` đã chạy, không có lỗi whitespace; không thay thế analyze/test.
