import { ref } from "vue";
function savedLanguage(): "vi" | "en" {
  try {
    return localStorage.getItem("admin.presentation.language") === "en"
      ? "en"
      : "vi";
  } catch {
    return "vi";
  }
}
export const locale = ref<"vi" | "en">(savedLanguage());
const text: Record<string, [string, string]> = {
  admin_account_required: [
    "Cần tài khoản Auth riêng đã được operator xác minh.",
    "A verified administrator Auth account is required.",
  ],
  reason_required: [
    "Nhập lý do từ 5 đến 500 ký tự.",
    "Enter a reason of 5–500 characters.",
  ],
  invalid_fields: [
    "Trường dữ liệu thiếu hoặc sai kiểu.",
    "Missing or incorrectly typed fields.",
  ],
  invalid_content: [
    "Nội dung không đáp ứng giới hạn cho phép.",
    "Content does not meet the allowed limits.",
  ],
  immutable_identifier: [
    "Không được đổi định danh đã tạo.",
    "An existing identifier cannot be changed.",
  ],
  invalid_asset: [
    "Chỉ dùng asset đã được phê duyệt.",
    "Use an approved asset reference.",
  ],
  condition_change_not_approved: [
    "Chưa phê duyệt thay đổi điều kiện thành tựu.",
    "Achievement condition changes are not approved.",
  ],
  invalid_transition: [
    "Không thể chuyển sang trạng thái này.",
    "This state transition is not allowed.",
  ],
  invalid_date_range: [
    "Chọn khoảng ngày UTC hợp lệ, tối đa 31 ngày cho dashboard.",
    "Choose a valid UTC range, up to 31 days for the dashboard.",
  ],
  invalid_page: ["Trang hoặc bộ lọc không hợp lệ.", "Invalid page or filters."],
  invalid_import: [
    "Import cần 1–200 dòng và lựa chọn preview/apply rõ ràng.",
    "Import requires 1–200 rows and an explicit preview/apply choice.",
  ],
  category_start_inactive: [
    "Tạo chủ đề ở trạng thái chưa kích hoạt trước.",
    "Create a new category as inactive first.",
  ],
  announcement_start_draft: [
    "Tạo bản nháp trước khi xuất bản.",
    "Create a draft before publishing.",
  ],
  configuration_not_allowed: [
    "Cấu hình này không được phép chỉnh sửa.",
    "This configuration field cannot be edited.",
  ],
  player_unavailable: [
    "Không tìm thấy người chơi phù hợp.",
    "Player is unavailable.",
  ],
  skipContent: ["Đến nội dung chính", "Skip to main content"],
  navigation: ["Điều hướng quản trị", "Administration navigation"],
  language: ["Ngôn ngữ", "Language"],
  dashboard: ["Tổng quan", "Dashboard"],
  players: ["Người chơi", "Players"],
  words: ["Từ khóa", "Words"],
  categories: ["Chủ đề", "Categories"],
  catalog: ["Cosmetics", "Cosmetics"],
  economy: ["Kinh tế", "Economy"],
  achievements: ["Thành tựu", "Achievements"],
  moderation: ["Báo cáo", "Moderation"],
  announcements: ["Thông báo", "Announcements"],
  configuration: ["Cấu hình", "Configuration"],
  audit: ["Nhật ký quản trị", "Audit log"],
  administrators: ["Quản trị viên", "Administrators"],
  enrollMfa: ["Đăng ký ứng dụng TOTP", "Enroll a TOTP authenticator"],
  login: ["Đăng nhập quản trị", "Administrator sign-in"],
  email: ["Email", "Email"],
  password: ["Mật khẩu", "Password"],
  logout: ["Đăng xuất", "Sign out"],
  mfa: ["Xác thực MFA", "Verify MFA"],
  mfaHint: [
    "Dùng mã TOTP đã đăng ký. Nếu chưa có, hoàn tất provisioning MFA theo runbook.",
    "Use your enrolled TOTP factor. If none is available, complete MFA provisioning through the runbook.",
  ],
  denied: ["Không có quyền truy cập", "Access denied"],
  loading: ["Đang tải…", "Loading…"],
  retry: ["Tải lại", "Reload"],
  empty: ["Không có dữ liệu", "No entries"],
  search: ["Tìm kiếm", "Search"],
  filter: ["Bộ lọc", "Filters"],
  previous: ["Trang trước", "Previous"],
  next: ["Trang sau", "Next"],
  edit: ["Chỉnh sửa", "Edit"],
  create: ["Tạo mới", "Create"],
  save: ["Xác nhận lưu", "Confirm save"],
  cancel: ["Hủy", "Cancel"],
  reason: ["Lý do (5–500 ký tự)", "Reason (5–500 characters)"],
  confirm: ["Xem lại và xác nhận thay đổi", "Review and confirm change"],
  saved: ["Đã lưu", "Saved"],
  detail: ["Chi tiết", "Details"],
  from: ["Từ ngày UTC", "From UTC date"],
  to: ["Đến ngày UTC", "Through UTC date"],
  status: ["Trạng thái", "Status"],
  kind: ["Loại", "Type"],
  source: ["Nguồn", "Source"],
  actor: ["UID quản trị viên", "Administrator UID"],
  target: ["Định danh đối tượng", "Target identifier"],
  action: ["Hành động", "Action"],
  category: ["ID chủ đề", "Category ID"],
  difficulty: ["Độ khó", "Difficulty"],
  import: ["Nhập CSV", "CSV import"],
  preview: ["Xem trước / kiểm tra", "Preview / validate"],
  apply: ["Xác nhận nhập", "Confirm import"],
  csvHint: [
    "Tối đa 200 dòng. Header: word_vi,word_en,category_id,difficulty,is_active. UTF-8; không nhập công thức.",
    "Up to 200 rows. Header: word_vi,word_en,category_id,difficulty,is_active. UTF-8; no formulas.",
  ],
  adjust: ["Điều chỉnh coins", "Adjust coins"],
  amount: ["Số coins (+/-)", "Amount (+/-)"],
  code: ["Mã người chơi", "Player code"],
  approved: [
    "Tôi xác nhận nội dung và tác động của thay đổi này",
    "I confirm this change and its effect",
  ],
  readOnly: [
    "Chỉ đọc; thay đổi luật cần phê duyệt riêng",
    "Read only; rule changes require separate approval",
  ],
  metricsHint: [
    "Khoảng ngày UTC. Số phòng là trạng thái hiện tại, không phải online presence. Không suy luận doanh thu từ rewarded grants.",
    "UTC date range. Room counts show current state, not online presence. Rewarded grants are not revenue.",
  ],
  priceHistory: ["Lịch sử giá", "Price history"],
  unsafeCsv: [
    "CSV không hợp lệ; kiểm tra header, dấu ngoặc kép và số cột.",
    "Invalid CSV; check headers, quotes and column counts.",
  ],
  operation_failed: [
    "Không thể hoàn tất. Kiểm tra kết nối và thử lại.",
    "Unable to complete. Check connection and retry.",
  ],
  configuration_error: [
    "Thiếu cấu hình Supabase public. Xem README.",
    "Missing public Supabase configuration. See README.",
  ],
  admin_denied: [
    "Quyền đã bị từ chối hoặc thu hồi.",
    "Access denied or revoked.",
  ],
  admin_mfa_required: [
    "Cần xác thực MFA trước khi tiếp tục.",
    "MFA verification required.",
  ],
  revision_conflict: [
    "Dữ liệu đã đổi. Tải lại và xác nhận lại; không tự ghi đè.",
    "Data changed. Reload and confirm again; no automatic overwrite.",
  ],
  request_conflict: [
    "Mã yêu cầu đã được dùng cho dữ liệu khác.",
    "Request identifier was used for different data.",
  ],
  final_owner_required: [
    "Phải giữ ít nhất một Owner hoạt động.",
    "At least one active Owner must remain.",
  ],
  self_membership_change_denied: [
    "Không được tự sửa quyền quản trị.",
    "You cannot change your own membership.",
  ],
  word_in_active_game: [
    "Từ đang dùng trong ván chưa kết thúc.",
    "Word is referenced by an active game.",
  ],
  content_pool_unsafe: [
    "Thay đổi làm tập từ không an toàn cho tạo ván.",
    "Change would make the playable word pool unsafe.",
  ],
  duplicate_content: [
    "Nội dung bị trùng VI hoặc EN.",
    "Duplicate VI or EN content.",
  ],
  adjustment_limit: [
    "Số điều chỉnh vượt giới hạn cho phép.",
    "Adjustment exceeds the permitted limit.",
  ],
  insufficient_coins: [
    "Không thể tạo số dư âm.",
    "Balance cannot become negative.",
  ],
  session_expired: [
    "Phiên đã hết hạn. Hãy đăng nhập lại.",
    "Session expired. Sign in again.",
  ],
};
export const t = (key: string) =>
  text[key]?.[locale.value === "vi" ? 0 : 1] ??
  (locale.value === "vi" ? `Không hợp lệ: ${key}` : `Invalid: ${key}`);
export const label = (vi: string, en: string) =>
  locale.value === "vi" ? vi : en;
