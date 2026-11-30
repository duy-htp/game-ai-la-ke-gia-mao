# M16 — Social & Player Engagement

**IMPLEMENTED — VALIDATION DEFERRED.** Source và test đã viết; chưa chạy analyze,
Flutter/DB/concurrency suites hoặc E2E. Chưa apply migration, deploy, commit/push.
Feature Completion First; không thay thế bằng chứng acceptance ở M20.

## Kiến trúc và phạm vi

Flutter dùng SocialRepository → Supabase RPC, SocialController (Riverpod) và
SocialScreen VI/EN. Mọi actor lấy từ auth.uid(); không có actor UID do client chọn.
Tái sử dụng profile/statistics, EquippedCosmetics/AvatarBadge M15, session context
Generation M14, room join/membership/locking hiện có, clipboard/native share M14.
Không sửa Google Auth, XP/reward engine, coins ledger hoặc entitlement.

Màn hình tại `/social`, vào từ Home/Profile. Có tabs bạn bè, tìm mã, yêu cầu đến/đi,
lời mời phòng, thông báo, leaderboard, achievements, privacy và blocked list.
Lobby mở dialog riêng, host có friend picker đã lọc bạn cho phép nhận lời mời.
Không nới redirect gameplay hoặc tự leave/join phòng. Dialog đóng khi session,
room ID hoặc game thay đổi. Loading/error/retry, phân trang và badge unread có sẵn.

## Migration và quyền

Migration mới `20261203010000_social_engagement.sql`, sau M15; không sửa migration cũ.
Chín bảng: social_config, social_profiles, social_relationships, social_blocks,
social_attempts, social_invites, achievement_catalog, player_achievements,
social_notifications. Tất cả ENABLE + FORCE RLS; không cấp SELECT/write trực tiếp
cho anon/authenticated. Sequences cũng bị thu hồi quyền. Policies owner/participant
là lớp bảo vệ bổ sung; ứng dụng chỉ dùng authorized projections qua RPC.

RPC authenticated, SECURITY DEFINER với search_path rỗng:

- get_social_state; update_social_privacy.
- find_player; social_relationship_action.
- send_room_invitation; room_invitation_action.
- get_social_list (friends/invite_friends/incoming/outgoing/blocked/invitations/notifications).
- read_social_notifications; get_my_achievements; get_social_leaderboard.

Internal functions bị revoke khỏi public/anon/authenticated. Không có arbitrary
notification/unlock/progress-write RPC. Các endpoint chỉ trả error code an toàn;
Flutter localize whitelist, không render raw SQL/network errors, không log credentials.

## Mã người chơi và discovery

Mã 8 ký tự A–Z/0–9, random bytes từ pgcrypto; rejection sampling tránh modulo bias.
Unique index + retry collision; trigger cấp mã cho profile mới. Backfill profile
cũ dùng ensure_social idempotent. Trigger chặn đổi player_id/player_code.
Guest link Google cùng UID giữ nguyên toàn bộ social records, không merge/copy.

Chỉ exact search trim/uppercase, không fuzzy hoặc danh sách tìm kiếm username.
Mỗi search tính attempt kể cả sai mã. Self/missing/blocked/private trả cùng
player_unavailable. Người chưa là bạn phải bật allow_requests để xuất hiện qua
lookup; bạn đã kết nối vẫn tìm được nhau. Public projection chỉ code, display
name, avatar, level, equipped cosmetics; không UID/email/phone/OAuth/presence/history.
Copy/share dùng mã public, không deep link tự nhận lời mời.

## Quan hệ và khóa

Một canonical pair a < b, unique(a,b). Lifecycle pending → accepted hoặc closed;
re-request dùng generation mới cho notification event key. Crossed requests trả
incoming_pending, phải nhận thủ công; request lặp không tự accept. Chỉ recipient
accept/decline, requester cancel. Remove idempotent, không khôi phục tự động.

Mutations khóa hai social_profiles theo UUID tăng dần; tất cả quan hệ chung một
người được serialize để kiểm tra friend/pending cap. Không khóa profile economy
hoặc cập nhật stats trong social transactions. Block ghi own block, đóng pair,
hủy pending invites hai chiều và đánh dấu notices liên quan đã đọc trong cùng
transaction. Either-direction block chặn request/invite/discovery/leaderboard.
Unblock chỉ gỡ block của actor, không restore friend hoặc tác động block bên kia.
Block không kick người đang cùng phòng và không thay đổi gameplay.

## Mặc định sản phẩm provisional

Tất cả dưới đây là cấu hình DB, cần duyệt cân bằng cuối; Flutter không quyết định cap.

| Cấu hình | Giá trị ban đầu |
|---|---:|
| Bạn bè/người | 200 |
| Pending outgoing | 20 |
| Friend-request attempts / UTC day | 20 |
| Exact discovery attempts / UTC day | 60 |
| Invitation-send attempts / UTC day | 30 |
| Relationship management attempts / UTC day | 200 |
| Invitation TTL | 300 giây |
| Cùng sender/recipient/room cooldown | 60 giây |
| Completed matches để rank win rate | 20 |

Counter theo server processing UTC day, atomic UPSERT; các thất bại nghiệp vụ trả
JSON error thay vì RAISE để counter không rollback. Cả retry/request trùng đều tính
attempt; cancel/recreate không lách cap. Malformed action/authentication lỗi bị
reject trước counter. Management cap áp dụng accept/decline/cancel/remove/block/
unblock, ngăn dùng các endpoint đó làm oracle dò mã không giới hạn. Các transport
failure/transaction rollback thực sự không thể đảm bảo ghi counter.

Allow requests, friend invites, global board đều mặc định false. Thêm friends_board
opt-in riêng, cũng false; bạn vẫn hiện trong friend list nhưng chỉ tham gia bảng
bạn bè khi bật. UI cho phép điều chỉnh bốn cờ, không online/last-seen/location.

## Room invitation

Host của waiting room, accepted friend + recipient opt-in + không block mới gửi
được. Không gửi room code hoặc snapshot bí mật trong invite list/notification.
Send khóa room → sorted social pair → invitation; accept khóa recipient membership
advisory → room → sorted pair → invitation, tương thích join_room. Accept kiểm tra
lại TTL, host/phase, friendship/block/privacy rồi gọi join_room; join kiểm tra room
capacity và one-active-room constraint. Không reserve seat, không tự leave phòng.
Existing-room error hướng dẫn người chơi rời phòng bằng flow cũ.

Accept retry chỉ trả room nếu invite đã accepted và actor vẫn ở đúng phòng; không
hồi sinh membership sau leave. Cancel chỉ sender, decline/accept chỉ recipient.
Expired được tính khi đọc và persist khi xử lý; không cần cron. Send lại sau cooldown
hủy pending cũ cùng pair/room. Phòng chuyển phase/host hoặc mất eligibility làm
invite unavailable lúc accept; không có kick/ban/host-transfer rule mới.

## Leaderboards

XP, wins và win rate dùng authoritative profiles; rate = wins/completed matches,
chỉ đủ min games từ config. Scope global opt-in hoặc accepted friends + own profile
với friends_board opt-in; lọc block hai chiều. Rank server với `rank()` theo value:
đồng điểm cùng hạng, hạng sau có khoảng trống; hiển thị tie theo public code tăng dần.
Own rank lấy từ toàn bộ eligible scope trước pagination. Mỗi trang mặc định20/max50,
offset tối đa10000. Quan hệ/notices/invites dùng descending ID cursor20/max50.
Có thể có một trang cuối rỗng nếu tổng bản ghi đúng bội số page size.

Indexes cho stats/scope và graph; query rank không tải toàn bộ profiles về Flutter.
Hiệu năng thực tế và EXPLAIN trên dữ liệu lớn vẫn deferred: ranking/own-rank cần
xét eligible cohort; offset paging không phải snapshot giữa nhiều request, có thể
xê dịch khi stats/privacy thay đổi. Refetch đầu trang khi refresh/realtime.
Không Elo, seasons, resets, prizes hoặc private match history.

## Achievements

Catalog có stable ID, VI/EN name/description, icon_ref, metric, threshold,
is_active, display_order. UI hiện locked/unlocked, progress, description và ngày.

| ID | Điều kiện provisional |
|---|---|
| first_game | 1 trận hoàn thành |
| first_victory | 1 thắng |
| junior_detective | 10 normal wins |
| master_impostor | 10 impostor wins |
| sharp_eyes | 50 correct votes |
| veteran | 100 trận |
| rising_star | level10 |
| legend | level50 |
| collector | 5 cosmetic_inventory coin purchases |
| social_player | 10 accepted friends |

Cả 10 điều kiện có dữ liệu authoritative hiện hữu, không fabricate lịch sử.
Reconcile INSERT ON CONFLICT theo (player,achievement); unlock vĩnh viễn dù giảm
friend count/equipment thay đổi, inactive definition vẫn hiện nếu đã unlock.
Friend acceptance reconcile cả hai bên trong transaction. Match/level/purchase
không bị bọc lại hoặc cấp reward lại: get_social_state/get_my_achievements đối soát
stats/ownership khi client tải lại. Client nghe profile update, private realtime,
resume và manual refresh. Vì vậy thành tựu stats có eventual consistency: có thể
chưa unlock cho đến lần reconciliation kế tiếp khi app offline. Không có progress
input từ client. Backfill các profile đủ điều kiện, notify=false để tránh historical
spam; ngày unlock là lúc backfill, không giả ngày đạt lịch sử. Không XP/coins/items.

## Notifications và recovery

Persistent owner-only notices cho incoming request, accepted, invite, achievement.
Unique(recipient,event_key); request key có generation, invite key có invite ID,
achievement key có stable ID. Actor được chiếu public tối thiểu, không private payload.
Unread count, mark-one/all, pagination; tap dẫn tới tab tương ứng. Blocked actor
notices được ẩn; không external push.

Private Realtime topic social:<own UID>, SELECT broadcast chỉ đúng auth.uid();
không client broadcast INSERT. Payload rỗng social_changed chỉ invalidation. Client
300ms debounce → authoritative RPC refetch, refetch khi subscribed/reconnected,
resume/manual. Broadcast thất bại không rollback persistent state; resume/reconnect
khôi phục. Nếu channel outage khi app vẫn foreground, dùng refresh; chưa có periodic
poll hoặc push. UID/epoch/context generation và page request counter bỏ late results;
subscription/timer cũ hủy khi đổi account. Không tự hiển thị dữ liệu account cũ.

## Test đã viết, chưa thực thi

- `supabase/tests/database/social_engagement_test.sql`: code/immutability/backfill,
  grants/RLS/privacy/projection, authorization/crossed/duplicate requests, caps/attempts,
  notification ownership/dedup/paging, block lifecycle, host/invite/cooldown/expiry/
  capacity/conflict/phase, leaderboard eligibility/ties/filtering, achievements/
  backfill/idempotency/no coins, same-UID continuity.
- `supabase/tests/concurrency/social_races.py`: local Docker only; synchronized starts
  crossed requests, accept/block, duplicate invitation acceptance, hai independent invites và ordinary join tranh
  final seat, two accepts for friend slot200, pending slot20 race, simultaneous achievement
  reconcile. Unique random fixtures; cleanup chỉ fixtures của lần test khi chạy.
- `test/features/social/social_controller_test.dart`: normalized lookup/error,
  cursor/filters/own-rank, tab race, room/session boundary, duplicate taps, invalidation.
- `test/features/social/social_screen_test.dart`: VI/EN loading/error/retry/empty,
  own code và permanent achievement presentation.

Chưa chạy các file trên. Formatting/localization generation và diff whitespace
hygiene không chứng minh compile, SQL correctness, security hoặc acceptance PASS.
Checklist còn phải xác nhận Realtime authorization qua hai account, invite/leave
đồng thời, pagination lớn/EXPLAIN, private modal trên thiết bị, expiry trong lúc app
đang mở, copy/share native, switching/linking UID, resume/offline và UI layout nhỏ.

## Tương thích và phần ngoài phạm vi

Phải rollout backend M13→M14→M15→M16 theo thứ tự trước Flutter có RPC mới, giữ yêu cầu
M14 coordinated client/backend upgrade. Migration này chưa apply kể cả local.
Backfill lấy write locks/scan profile population; cần rehearsal thời gian trên bản
sao trước rollout, không chạy startup backfill ở client. Không có Edge Function mới.
Không schema rollback tự động; kế hoạch deployment/rehearsal cần duyệt riêng.

Không global/private/voice chat, public matchmaking, guild/trading/gifting/coin
transfers, daily rewards/battle pass/seasons/prizes, push/presence, gameplay penalties,
paid products mới hoặc admin dashboard. Retention/archival notification và attempt
rows, moderation workflow, report/appeal, balancing, privacy wording và quy mô ranking
là quyết định vận hành/sản phẩm tiếp theo. Chưa thêm job purge production.

Đề xuất M17: Administration & Live Operations — phân quyền trusted admin tách player,
workflow nội dung M13, audit thay đổi cấu hình/catalog, moderation có policy rõ ràng,
và operational visibility. Chưa triển khai M17; không thêm console/admin API ở M16.

## Danh mục file của checkpoint

Thêm mới (10 file):
- `lib/features/social/domain/social_repository.dart`
- `lib/features/social/data/supabase_social_repository.dart`
- `lib/features/social/application/social_controller.dart`
- `lib/features/social/presentation/social_screen.dart`
- `supabase/migrations/20261203010000_social_engagement.sql`
- `supabase/tests/database/social_engagement_test.sql`
- `supabase/tests/concurrency/social_races.py`
- `test/features/social/social_controller_test.dart`
- `test/features/social/social_screen_test.dart`
- `docs/m16-social-engagement.md`

Cập nhật (14 file):
- `lib/app/app.dart`, `lib/app/bootstrap.dart`
- `lib/core/router/app_router.dart`, `lib/core/router/route_names.dart`
- `lib/features/home/presentation/home_screen.dart`
- `lib/features/profile/presentation/profile_screen.dart`
- `lib/features/room/presentation/room_screen.dart`
- `lib/l10n/app_vi.arb`, `lib/l10n/app_en.arb`
- `lib/l10n/app_localizations.dart`, `lib/l10n/app_localizations_vi.dart`, `lib/l10n/app_localizations_en.dart`
- `docs/product-completion-roadmap.md`, `docs/deferred-validation.md`
