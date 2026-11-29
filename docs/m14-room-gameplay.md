# M14 — Room & Gameplay Completion

Trạng thái: triển khai source; integration/acceptance CHƯA CHẠY. Không deploy.
Giữ chiến lược Feature Completion First. Không đổi timer, scoring, roles, reward,
quy tắc host rời phòng, transfer, rejoin hoặc room expiry.

## Phần hoàn thiện

- Copy mã phòng đã normalize; share lời mời VI/EN qua Android ACTION_SEND và iOS
  UIActivityViewController (popover iPad). Chỉ chứa mã phòng và hướng dẫn mở app;
  không token, UID, word, role, website/deep link. Không thêm package.
  Loading guard và lỗi thao tác; hủy native share không coi là lỗi.
- Lobby giữ member/avatar/host/ready/capacity/category/difficulty. Khóa controls
  khi đang gửi. Draft host giữ qua cập nhật ready/member, nhưng xung đột với
  settings server sẽ khóa save và yêu cầu tải lại. Không đánh dấu save thành công
  khi RPC thất bại. Start yêu cầu lưu draft trước; lỗi server được dịch VI/EN.
- Session context generation kết hợp UID và monotonic revision: phản hồi room,
  game, recovery hoặc role secret cũ bị bỏ khi đổi account/room/game, kể cả
  clear game về lobby rồi chơi tiếp. Không hạ revision. Secret reload theo UID/game,
  bỏ phản hồi request cũ và không cập nhật provider đã dispose.
- Khóa submit/start/replay trùng trong flight; start giữ request ID khi retry chưa
  xác định kết quả và phân biệt room/game context. Network/timeout được ánh xạ
  để dùng recovery hiện hữu. Background advance không chen ngang mutation.
- Result hiển thị kết quả bản thân, tên role đúng ngữ cảnh, tổng phiếu vòng kết
  thúc nếu snapshot có, marker bị loại, từ đúng, final-guess reason và reward
  server. Chơi lại áp dụng room/game snapshot đồng bộ qua guard revision.
- Xác nhận rời phòng trong lobby/result; Cancel giữ nguyên membership. Chặn gửi
  trùng và kiểm tra context sau dialog. Chỉ clear local room/game khi server
  chấp nhận. Result hiển thị lỗi leave/replay, dùng lại thao tác để retry.

## Logic tái sử dụng và ranh giới

Create/join normalization, current-membership recovery, host/member auth, ready
chỉ auth.uid(), RLS/FORCE RLS, public/secret snapshot separation, transactional
start, role assignment, content filters/reserved choices/recent-word avoidance,
server deadlines, clue/vote/guess idempotency, reward ledger và play_again giữ nguyên.
Flutter không chọn role/word, không chuyển phase hoặc cộng XP/coins cục bộ.
M9 lifecycle/realtime/resume/restart tiếp tục dùng recovery; không tạo guest mới.
Không sửa Google Auth, SSV, entitlement hoặc progression rules.

Server play_again vẫn host-only, yêu cầu result, giữ room/settings/membership,
reset ready theo luật hiện hữu. Lịch sử và ledger không bị xóa; mỗi lần start
vẫn dùng game ID server mới. Không thêm reward path.

## Migration và tương thích

Mới: 20261201010000_room_settings_revision.sql, sau toàn bộ M12/M13.
Không bảng mới. Không sửa migration lịch sử, chưa apply bất kỳ môi trường nào.

RPC công khai duy nhất để sửa settings:
update_room_content_settings(integer,text,integer,integer,integer,bigint,uuid).
p_expected_revision và p_expected_room_id bắt buộc khớp snapshot dưới row lock.
Null/stale trả stale_room_settings trước mọi mutation. Host/waiting requirement,
validate settings và reset ready được giữ. Helper M4 chuyển sang private và thu hồi
EXECUTE của public/anon/authenticated; signature M13 năm tham số bị loại.

Đây là thay đổi KHÔNG tương thích client cũ. Khi triển khai sau này cần kế hoạch
nâng cấp client và migration đồng bộ; không fallback sang unversioned RPC vì sẽ
mở lại stale overwrite. Cần refresh PostgREST schema cache trong rollout được duyệt.
Không được apply riêng migration khi client cũ vẫn cần chỉnh settings.

## Test đã viết/cập nhật — CHƯA CHẠY

- Native channel payload VI/EN, clipboard normalized code, platform error propagation.
- RoomController duplicate join, pending guard, late response sau clearRoom;
  settings gửi revision. GameController duplicate start và late response;
  GamePhase refresh không hồi sinh game trước replay.
- Widget dirty draft conflict/reload, save-disabled; leave confirmation/cancel.
- Mapper localized errors cho hai locale.
- DB room_settings_revision_test.sql: 13 assertions cho CAS, stale rollback,
  required revision, legacy paths removed, private helper denied, host/member,
  difficulty và ready reset. Update realtime_lobby/word_content callers sang RPC mới,
  giữ kiểm thử authorization/content; không bỏ assertion cũ.
- Room code normalization, start/replay/phase/permissions tests hiện có được giữ.

Chỉ chạy gen-l10n và dart format để hoàn thiện source, không phải acceptance.
Flutter analyze/test, DB/concurrency/Deno, native compile, simulator/device,
realtime nhiều client, manual/provider E2E đều deferred.

## Giới hạn / quyết định

Native share chỉ triển khai Android/iOS; nền tảng khác báo lỗi thân thiện và vẫn
có copy nếu Clipboard được hỗ trợ. Native compile/share-sheet thực tế chưa xác minh.
CAS có thể yêu cầu retry khi membership/ready đổi revision, kể cả settings chưa đổi;
đó là hành vi bảo toàn snapshot, không tự ghi đè bằng revision mới.
Sau network error, recovery đọc lại server; UI có thể vẫn hiện lỗi và cho retry.
Không tuyên bố production-ready hoặc PASS E2E.

Chưa thêm kick/ban/penalty/expiry/host-transfer rule mới. Muốn mở rộng các luật
này cần quyết định sản phẩm riêng; không chặn scope M14 hiện tại.

M15 đề xuất: hoàn thiện hiển thị progression/economy và lịch sử giao dịch dựa trên
ledger hiện hữu; chốt catalog, giá và coin sinks trước khi làm shop/inventory.
Không tự thay reward/XP/level hoặc bắt đầu M15.

Kiểm tra vệ sinh diff M14: `git diff --check` đã chạy, không có lỗi whitespace.
Đây không phải kết quả analyze/test hoặc chứng nhận build.
