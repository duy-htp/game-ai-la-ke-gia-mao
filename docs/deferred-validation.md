# Deferred validation register

## Chính sách

Feature Completion First được chủ sản phẩm phê duyệt. Từ M13 viết tests nhưng
không chạy comprehensive suites hoặc E2E/provider/staging/production. Không làm
M12 audit lại. Không ghi deferred là PASS. Không disable/weaken tests.

M12: **FEATURE COMPLETE — INTEGRATION AND ACCEPTANCE DEFERRED**.
M13: **IMPLEMENTED — VALIDATION DEFERRED**; chưa là release certification.

## Kết quả M12 đã có (bằng chứng lịch sử, không chạy lại ở M13)

- Google Auth Android manual: guest linking cùng UID, restart, returning Google
  đúng profile, fresh state không tạo guest tự động, explicit guest onboarding PASS.
- Flutter analyze PASS; Flutter tests 154/154 PASS.
- DB local 345 assertions / 12 files PASS; monetization concurrency PASS.
- Edge/Deno 20 tests PASS; lint/check PASS.
- Gradle debug dry-run PASS; missing/test AdMob ID và missing signing bị chặn đúng.
- git diff --check PASS ở checkpoint M12. Không chứng minh signed/device build.

## Migration và deployment pending

Theo thứ tự, chưa production deployment:
1. `20261001010000_admob_ssv_hardening.sql` — đã chạy local M12.
2. `20261129010000_entitlement_sources.sql` — đã chạy local M12.
3. `20261130010000_word_content_management.sql` — M13, chưa chạy kể cả local.
4. `20261130020000_vietnamese_word_library.sql` — M13, chưa chạy kể cả local.

Pending Edge Functions: `admob-ssv`, `revenuecat-webhook`.
Không sửa/deploy lại M11. M13 không cần Edge Function mới. Flutter M13 dùng
`update_room_content_settings`; backend migration phải sẵn sàng trước client rollout.
Old `update_room_settings` vẫn hoạt động và giữ difficulty hiện có.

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
  random default, legacy RPC compatibility, filtering, ready reset, reserved four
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
  kiểm tra live-game guard và review; workflow admin nằm trong M17 đề xuất.
- M12 polling có giới hạn; outage vượt retry window provider cần vận hành xử lý.
- M13 còn cần concurrency review cho content maintenance đồng thời start game.

## M14–M19

Scope chưa duyệt/chưa triển khai. Mỗi mốc phải bổ sung tests viết mới, migrations,
provider dependencies, limitations và validation chưa chạy vào tài liệu này.
Không tạo migration trống hoặc speculative schema.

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
