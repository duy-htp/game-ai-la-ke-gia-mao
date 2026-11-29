# M13 word content

## Dữ liệu

Tái sử dụng `public.categories`, `public.words`; VI/EN là hai bản dịch của cùng
một concept. Difficulty 1–3, active, created_at đã có; M13 thêm updated_at tự động.
`rooms.word_difficulty` null=random, category_id null=random. Không đổi timer,
impostor count hoặc game economy. Không thêm language picker trong room vì client
đã hiển thị VI/EN theo locale. Ngôn ngữ thứ ba cần thiết kế/duyệt riêng.

`supabase/content/vi_words.tsv` là nguồn biên tập 248 mục bổ sung, không phải
Flutter asset. SQL seed trong migration là nguồn triển khai. Không chạy importer
lúc app startup. Khi sửa nội dung đã deploy, tạo migration mới; không sửa lịch sử.
Baseline 100 +248 mục dự kiến 348; hai mục đã có (Hoa sen, Múa rối nước) giữ nguyên
ở category Vietnam. Migration bỏ qua trùng VI/EN bất kể category, không overwrite.
Difficulty seed là phân loại editorial ban đầu, cần content review tại acceptance.

## Room và lựa chọn

RPC mới `update_room_content_settings` bao nguyên tử RPC cũ và difficulty; chỉ
host phòng waiting được gọi. Thay đổi làm reset non-host ready và tăng revision.
RPC cũ giữ nguyên signature và không reset difficulty. Snapshot chỉ thêm metadata
`word_difficulty`; không có word IDs/pool. Flutter đọc category metadata hiện hữu,
có loading/retry, hỗ trợ category mới mà không hard-code danh sách.

Private picker: active word + active category + strict selected filters. Sort ưu
tiên chưa dùng trong 10 ván gần nhất, sau đó random cryptographic bytes. Khi tất
cả đều recent thì random trong chính pool đó, không nới category/difficulty.
Random category chọn theo eligible words, không bảo đảm category đồng xác suất.

Start_game giữ nguyên kiểm tra host/member/readiness, request-id idempotency,
role assignment và settings snapshot. Nó reserve bốn options trong cùng transaction:
keyword +3 active distractors, ưu tiên cùng category/difficulty, fallback toàn pool.
Nhãn VI và EN không trùng sau trim/lower. Thiếu choices thì rollback toàn bộ start.

Options không được đưa vào public snapshot trước final phase. Chỉ người đoán
đúng phase nhận opaque choice IDs theo cơ chế hiện hữu. Games cũ đang chạy có thể
reserve lazily lúc final phase. Không thay đổi public/secret projection hoặc grants.

## Quản trị nội dung

M13 không có admin application hoặc API dành cho player. Chỉ trusted database
maintenance được INSERT/UPDATE content, trong transaction và theo migration review.
RLS/FORCE RLS/revoked player grants vẫn giữ nguyên; không thêm service credential
vào mobile. Các helper trong private đều revoke PUBLIC/anon/authenticated.

Có thể deactivate word/category để loại khỏi ván mới. Các choices đã reserve vẫn
được dùng trong ván hiện tại để không kẹt game. Trigger chặn sửa text/category/
difficulty khi word là keyword hoặc option của ván chưa result; đợi ván kết thúc.
Không xóa word đã tham chiếu bởi game/history (FK RESTRICT). Locks chọn nội dung
được giữ đến cuối start transaction. Không cho player quản lý nội dung.

Nếu một bộ lọc không có eligible word, can_start=false; UI báo settings chưa hợp
lệ. Nếu nội dung thay đổi giữa snapshot và start hoặc thiếu distractors, server
trả lỗi thân thiện yêu cầu host đổi category/difficulty. Không tự đổi lựa chọn.

## Validation

Tests đã viết nhưng chưa chạy; migrations chưa áp dụng local/production trong
M13. Danh sách và việc cần thực hiện ở `deferred-validation.md`. Không đánh dấu
release-ready từ source completion.
