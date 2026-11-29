# M12 checkpoint và chuẩn bị M13

> Cập nhật chiến lược: M12 **FEATURE COMPLETE — INTEGRATION AND ACCEPTANCE DEFERRED**.
> Phần chuẩn bị M13 bên dưới là lịch sử; scope mới đã được duyệt tại
> `product-completion-roadmap.md`. Validation tiếp theo theo `deferred-validation.md`.

## Phạm vi hiện tại

- Google Auth Android manual E2E được người dùng xác nhận PASS; không lặp linking.
- Rewarded SSV: +50, 10 successful grants/UTC processing day, tối đa 500.
- UMP: cập nhật consent mỗi lần khởi động adapter, form khi cần, kiểm tra
  canRequestAds trước initialize/load/show; Profile có privacy options khi UMP yêu cầu.
  NPA không thay thế consent. Không thêm debug geography/reset consent production.
- Remove Ads: non-consumable duy nhất `ai_la_ke_gia_mao_remove_ads`, entitlement
  `remove_ads`; Supabase UID là RevenueCat app_user_id. Không merge/copy profile.
- Purchase/restore polling bounded chỉ đọc quyền authoritative; SDK success không
  tự bật entitlement. Resume/Profile refresh tiếp tục hội tụ khi webhook đến muộn.
- Webhook xác thực secret, app ID, environment, product và store. Chỉ
  NON_RENEWING_PURCHASE/REFUND_REVERSED bật quyền; CANCELLATION của sản phẩm
  non-consumable tắt nguồn mua tương ứng. TEST/subscription/unrelated product bỏ qua.
- Mỗi nguồn mua được cập nhật theo timestamp; refund thắng khi timestamp bằng
  nhau. Quyền tổng là OR các nguồn. Duplicate conflict và đổi chủ giao dịch bị chặn.
- TRANSFER trả 409 để xử lý vận hành; RevenueCat phải cấu hình giữ purchase với
  App User ID gốc. Không có tự động chuyển quyền/game data giữa tài khoản.

## Deployment chưa thực hiện

Migrations phải được review theo thứ tự, không sửa M11:
1. `20261001010000_admob_ssv_hardening.sql`
2. `20261129010000_entitlement_sources.sql`

Migration thứ hai backfill nguồn mua từ quyền hiện có. Nếu dữ liệu lịch sử gán
cùng giao dịch cho nhiều UID, dừng và điều tra thay vì tự chọn chủ. Giữ nguyên
original_transaction_id để tương thích ledger cũ.

RevenueCat server config: `REVENUECAT_WEBHOOK_AUTH` (secret),
`REVENUECAT_APP_IDS` (comma-separated exact app IDs),
`REVENUECAT_WEBHOOK_ENVIRONMENT` (SANDBOX hoặc PRODUCTION).
Dùng endpoint/project riêng cho sandbox; không trộn sandbox vào dữ liệu production.
Gateway JWT tắt riêng endpoint webhook; handler bắt buộc kiểm tra Authorization.
Không đưa secret webhook/service role vào Flutter. SDK chỉ nhận public SDK key.

Cấu hình store products, restore behavior, AdMob privacy messages/SSV,
production signing và deployment cần thao tác ngoài repository. Chưa thực hiện.
UMP không tự chứng minh hoàn tất consent/ATT/App Store privacy compliance:
phải kiểm tra thông điệp console, hành vi iOS và khai báo dữ liệu thực tế trước release.

## Acceptance còn cần bên ngoài

- AdMob: live signature/ad-unit/reward config, duplicate, delay, 9/10/11 và UTC reset.
- Store/RevenueCat: purchase/cancel/restore/refund/reversal/out-of-order trên sandbox,
  test hai nguồn mua, account switch và giữ nguyên chủ giao dịch.
- UMP: required/not-required, denied/error, privacy options thay đổi consent;
  xác nhận không request/show khi SDK không cho phép.
- Android: production keystore, OAuth release SHA-1/Play signing.
- iOS: team/provisioning/signing, Google OAuth và ATT nếu áp dụng.
- Thiết bị thật: background, offline/resume, restart, multiplayer recovery.

## Chuẩn bị M13

Repository chưa có đặc tả M13 được phê duyệt. Hiện chỉ chuẩn bị bàn giao:
1. Chốt mục tiêu/acceptance M13 với chủ sản phẩm.
2. Lưu kết quả local và danh sách blocker M12; không coi manual/provider test là PASS.
3. Xác định thay đổi schema/API cần tương thích khi phát hành.
4. Sau khi được phép: rehearsal staging, theo dõi lỗi provider và review release.

Không tự mở rộng Apple/Facebook hoặc đổi cơ chế Google Auth.

## Android release signing

Release không fallback debug signing. Tạo `android/key.properties` ngoài Git,
chứa `storeFile` (absolute hoặc relative với android/), `storePassword`,
`keyAlias`, `keyPassword`; trỏ tới keystore production được quản lý an toàn.
Không in nội dung file. Các file key.properties/jks/keystore đã được ignore.
Truyền `-PADMOB_ANDROID_APP_ID=...` cho Gradle; release từ chối ID Google test
hoặc sai định dạng. Cấu hình Play App Signing và OAuth SHA-1 tương ứng vẫn phải
hoàn tất ngoài repo. Chưa tạo key hoặc ký/phát hành build production.

## Local validation — 2026-11-29

- flutter analyze: PASS; flutter test: 154/154 PASS.
- Supabase DB: 345 assertions, 12 files PASS; chỉ áp dụng migration local.
- Concurrency: SSV slot 10/duplicate và independent purchase sources PASS.
- Deno: 20 tests PASS; lint/check PASS cho hai Edge Functions.
- Gradle debug configuration dry-run PASS. Release dry-run từ chối đúng ba
  trường hợp: thiếu App ID, App ID test, thiếu signing. Không phải signed-build E2E.
- git diff --check PASS. M11 migration giữ nguyên; secrets/local signing ignored.
- Chưa deploy, chưa live callback, chưa physical-device/provider E2E trong lượt này.
