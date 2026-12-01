# M18 — UI/UX & Product Polish

**SOURCE IMPLEMENTATION — VALIDATION DEFERRED.** Không phải acceptance hoặc release-ready.
M18 giữ nguyên M1–M17 business rules. Không migration, account/provider configuration,
apply DB, deployment, commit hoặc push. Không bắt đầu M19.

## Visual direction / design system

Giữ Mystery Party identity hiện hữu: navy950 #090B21, navy900 #10132F,
navy800 #191D3D, indigo #6C63FF, purple #8B5CF6, gold #FFC857,
impostorRed #FF5A67. Bổ sung semantic success/warning/danger; không thay palette hàng
loạt hoặc đưa horror artwork vào game. Navy/purple/gold là provisional identity.

AppTheme thống nhất Material3 app bars, filled/outlined/text/icon buttons, input,
cards/dialogs, typography. Touch controls có minimum48px (outlined52px, primary58px).
PartyTokens: gaps8/16, radius20, page content720px, gradient brand, motion180ms.
PartyBrand tái sử dụng Material visibility-off icon; AvatarBadge giữ equipped frame/
avatar/title đang có. PartyStatus dùng loading/error/empty + retry, PhaseHint hướng
dẫn ngắn, CoinIndicator localized semantics. Không UI package/framework mới.

## Screens / navigation

- Home đưa Create/Join lên trước social/announcements; profile/avatar/cosmetic title,
  level/coins authoritative; Settings hoạt động, Help dễ tìm, first-play guide có skip.
  Friends/leaderboards/achievements/notifications tiếp tục qua Social hub có unread.
- Settings: VI/EN, sound, haptics, reduced motion, social privacy shortcut, Help;
  privacy/Remove Ads/restore dẫn đến các controls Profile hiện hữu. Không tự mở ad.
- Splash dùng brand mark, scroll được trên màn hình nhỏ; không delay startup.
- Guest/Google/onboarding vẫn explicit như M12; avatar grid thích ứng large text,
  animation selection tôn trọng reduced motion. Không tự tạo guest lúc startup.
- Room create/join hưởng theme input/button thống nhất; giữ keyboard-safe scrolling,
  validation và M13/M14 revision protections. Không sửa capacity/settings rules.
- Lobby có phase hint giải thích ready/start, readiness có icon + chữ và AnimatedSize
  nhẹ; member join chỉ animate khi revision mới xác nhận ID mới, list size animate khi leave; chip chuyển xuống dưới player text để tránh ép tên trên large text.
- Role reveal giữ hold1s/hide5s; thêm nút explicit dành cho keyboard/screen reader,
  hướng dẫn bảo mật, icon/màu theo vai trò. Secret chỉ dựng khi RoleSecretReady và
  người chơi đã yêu cầu xem; không AnimatedSwitcher giữ child bí mật cũ.
- Clue/discussion/voting/final guess/result có contextual instructions và gutters
  responsive. Voting dùng avatar/cosmetics public, selected radio và confirmation;
  final guess có selected indicator. Confirmation kiểm tra lại game/phase/round trước
  submit, không gửi choice đã xác nhận ở context cũ.
- Result dùng server-confirmed winner/rewards; emblem nhẹ một lần trên transition
  được quan sát. Không reward grant/optimistic coin animation mới. Replay/leave không
  phải chờ animation. Vote-result/revealed roles giữ public snapshot authorization.
- Profile/progression/shop/inventory/history/social dùng cùng responsive page gutters,
  tokens/theme/avatars. Profile có Settings shortcut và coin semantics. Purchase cue chỉ
  sau controller success; expected-price và request idempotency M17 giữ nguyên.

Settings/Help chỉ được router cho phép khi session ready và không có room/game.
Active room/game vẫn được redirect về authoritative route, không bypass recovery.
Game pages được key theo UID/game/phase để transient selection/secret state không
sang ván khác; room/game có PopScope ngăn system back bỏ context, explicit leave vẫn
qua confirmation hiện hữu. Không thêm public matchmaking hoặc route bypass.

## First-play guide / Help

Năm bước VI/EN: private rooms/readiness; vai trò và bí mật; clues/discussion;
voting/final guess/team win; result/replay. Home hiển thị lời mời onboarding lần đầu,
không bắt buộc hoàn tất trước khi chơi. Help có progress, next/previous/skip/finish
và mở lại được. Skip/finish ghi cờ local, không tạo auth user hoặc DB mutation.
Nội dung lấy từ engine hiện hữu: người thường bị loại thì phe giả mạo thắng;
giả mạo bị loại có final guess4choices, sai/timeout thì phe thường thắng.

## Device preferences

PresentationStore abstraction + LocalPresentationStore dùng shared_preferences2.5.5
đã có sẵn trong lockfile, nay khai báo direct dependency. Các keys prefix
`presentation.v1.`: language (vi/en), sound, haptics, motion, intro. Không UID/token/
payment info. Defaults sound=false, haptics=false, reducedMotion=false, VI. Preference
read không chặn session restoration; write serialize để không có stale overwrite.
Failure không chặn chơi, Settings có lỗi/retry. Đây là device settings dùng chung
qua account switch, không phải account privacy hoặc UMP consent.
App version chỉ hiển thị nếu build cung cấp `--dart-define=APP_VERSION=...`; không
hard-code version release giả. M19 cần nối chính xác version với build metadata.

## Animations / sound / haptics

PartyEntrance dùng Flutter TweenAnimationBuilder180ms, không giữ outgoing children;
role secrets chỉ fade-in sau explicit reveal, không animate outgoing. AnimatedSize cho lobby readiness, hiện hữu
avatar selection dùng duration0 khi reduced motion. Result emblem chỉ được cấp
quyền animate khi observer thấy cùng game chuyển sang result; snapshot restore không
cấp lại. Consumed presentation keys không phải reward ledger và không thay business.
MediaQuery tôn trọng cả reduced-motion local và OS disableAnimations/accessibility.
TickerMode ngừng decorative tickers khi inactive; timers/controllers dispose theo
widget. Không animation-driven phase transitions, artificial startup delay hoặc
asset-heavy confetti.

PresentationFeedback hỗ trợ enum selection/confirmation/memberJoined/gameStart/
roleReveal/turn/countdown/vote/victory/defeat/reward/achievement/purchase/error.
Các hooks hiện nối primary actions, authoritative new member/game/turn/vote/result,
role reveal, countdown warning, verified reward state và successful cosmetic purchase.
Confirmation/error/achievement có cue trong abstraction để dùng cùng bộ asset được
phê duyệt; chưa có âm thanh riêng cho từng cue.

**Không có file âm thanh mới hoặc audio package.** Runtime SoundEffects hiện là
NoopSoundEffects, Settings nói rõ vẫn im lặng kể cả bật switch. Đây là placeholder
được scope cho phép, không phải âm thanh production hoàn chỉnh. Haptic adapter dùng
platform selectionClick/lightImpact, optional mặc định tắt, unsupported devices bắt
lỗi an toàn. Không rung liên tục.

Feedback dedup bằng event key, cache512keys và throttle300ms; baseline restored
snapshot không được coi là event mới. Lifecycle inactive dừng âm thanh và không
replay các cue bỏ lỡ; auth/provider busy được suppress. Native rewarded/purchase/
restore/privacy/interstitial presentation được bọc silenceDuring, không sửa provider
methods. Sound adapter tương lai phải tôn trọng stop/dispose và không chiếm audio
session provider. Asset-specific mixing/duration/device validation chờ audio thật.

GameCountdown vẫn dùng endsAt/serverNow offset hiện hữu; format thời gian+timer icon,
semantics label/value, warning nhẹ khi vượt mốc10s một lần. Không second authority.
Cùng expired deadline không gọi elapsed lặp chỉ vì refresh serverNow; widget dispose
hủy timer. Lifecycle recovery/advanceIfDue vẫn dùng controller cũ.

## Privacy / accessibility / responsive

PresentationShell che toàn bộ app khi inactive và loại semantics của nội dung phía
sau; không dispose Navigator. RoleReveal tự hide/cancel timers khi background/secret
reload. Đây là best-effort Flutter app-switcher privacy, **không bảo đảm chặn mọi OS
snapshot/screenshot**; cần kiểm tra Android/iOS thực tế ở M20. Không native FLAG_SECURE
hoặc thay orientation policy trong M18.

Không scale/clamp giảm chữ của người dùng. Long pages scroll và có safe-area bottom;
720px gutters cho tablet, onboarding avatars dùng3columns ở large text. Ready/role/
selection/result có text/icon ngoài màu. Secret label không đưa vào semantics lúc ẩn.
Admin focus-visible/skip-link/focus trap/modal return-focus và tables keyboard-scroll.
Contrast/screen-reader/full responsive coverage vẫn cần audit thiết bị thực; không
khẳng định WCAG compliance từ source review.

## Admin web limited polish

Giữ Vue/RBAC/MFA/session guards. Thêm skip-to-content, nav labels, remembered VI/EN
language device-only, document lang, focus outline, dialog Tab/Shift-Tab wrapping và
restore focus, empty pagination0–0, table headers/scroll focus, responsive overlay,
min44px controls và prefers-reduced-motion CSS. Không admin business feature mới.
Không sửa server permissions hoặc cấu hình auth. Native browser/screen-reader QA hoãn.

## Asset inventory / licensing

- Existing Material icons qua Flutter uses-material-design; không thêm icon font.
- Existing platform emoji + avatar/frame/title refs từ M15, giữ provisional.
- PartyBrand code-native gradient/icon; không tải bitmap hoặc artwork ngoài.
- Audio: không asset; NoopSoundEffects placeholder.
- Không download copyrighted/unlicensed art; không tuyên bố final store branding.
Cần product duyệt brand/icon, avatar art, fonts nếu thêm, original/licensed sound pack,
level of motion/haptics và behavior first-play prompt trước release.

## Tests viết/cập nhật — chưa chạy

- `test/core/presentation/presentation_test.dart`: preferences/read/reopen/serialized
  writes/failure retry, onboarding flag, disabled effects/dedup/lifecycle/provider
  suppression, result decoration once, reduced motion/disposal, Help VI/EN at320px/
  large text, countdown offset/same-deadline callback.
- `test/features/game/presentation/role_reveal_screen_test.dart`: accessible explicit
  reveal, secret absent from hidden semantics, inactive hiding; giữ tests hold/role/
  recovery hiện hữu.
- `apps/admin-web/tests/presentation.spec.ts`: focus-cycle wrapping và permission
  presentation invariants. Existing auth/RBAC suites không thay/giảm assertions.

Không chạy Flutter analyze/test, DB/concurrency/Deno, admin build/test/typecheck,
emulator/device/manual/provider E2E hoặc performance profiling. Chỉ dependency
installation, localization generation, formatting và whitespace hygiene được thực hiện.

## Limits / M19

Chưa đo FPS, memory hoặc startup speed. Các changes tránh unnecessary Navigator
replacement khi recovery banner đổi, sử dụng bounded event cache, widget-key cleanup,
local timers và tài nguyên sẵn có; không tuyên bố performance gain đo được.
Một số data tables/list content dài vẫn cần real-device/large-data accessibility pass.
Không audio/art final; no external push/chat/online presence mới. Scope bản release,
retention/legal/account deletion/store metadata/signing vẫn chờ M19/M20 approval.

M19 đề xuất Release Foundation: chốt privacy/legal/account lifecycle requirements,
store metadata, observability/redaction, build version/package configuration và release
runbooks. M20 mới full integration/migrations/providers/device acceptance và rollout
được duyệt. Không tự thực hiện hai mốc này trong M18.
