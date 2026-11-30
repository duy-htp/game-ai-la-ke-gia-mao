import type { Section } from "./policy";
export type Field = {
  key: string;
  vi: string;
  en: string;
  type?: "number" | "boolean" | "text" | "textarea" | "datetime-local";
  options?: string[];
  max?: number;
};
const f = (
  key: string,
  vi: string,
  en: string,
  type: Field["type"] = "text",
  options?: string[],
  max?: number,
): Field => ({ key, vi, en, type, options, max });
const names = [
  f("name_vi", "Tên VI", "VI name", "text", undefined, 80),
  f("name_en", "Tên EN", "EN name", "text", undefined, 80),
];
const descriptions = [
  f("description_vi", "Mô tả VI", "VI description", "textarea", undefined, 500),
  f("description_en", "Mô tả EN", "EN description", "textarea", undefined, 500),
];
const active = f("is_active", "Đang hoạt động", "Active", "boolean"),
  order = f("display_order", "Thứ tự", "Display order", "number");
export const fields: Partial<Record<Section, Field[]>> = {
  words: [
    f("word_vi", "Từ VI", "VI word", "text", undefined, 80),
    f("word_en", "Từ EN", "EN word", "text", undefined, 80),
    f("category_id", "ID chủ đề", "Category ID", "number"),
    f("difficulty", "Độ khó (1–3)", "Difficulty (1–3)", "number"),
    active,
  ],
  categories: [
    f("key", "Khóa chủ đề", "Category key"),
    ...names,
    active,
    f("sort_order", "Thứ tự", "Sort order", "number"),
  ],
  catalog: [
    f("id", "Mã cosmetic", "Cosmetic ID"),
    f("kind", "Loại", "Kind", "text", ["avatar", "frame", "title"]),
    ...names,
    ...descriptions,
    f("asset_ref", "Glyph / asset đã duyệt", "Approved glyph / asset"),
    f("rarity", "Độ hiếm", "Rarity", "text", ["standard", "rare", "epic"]),
    f("price", "Giá coins", "Coin price", "number"),
    active,
    order,
  ],
  achievements: [
    ...names,
    ...descriptions,
    f("icon_ref", "Biểu tượng", "Icon", "text", [
      "sports_esports",
      "emoji_events",
      "search",
      "masks",
      "visibility",
      "military_tech",
      "star",
      "workspace_premium",
      "collections",
      "group",
    ]),
    order,
    active,
  ],
  moderation: [
    f("status", "Trạng thái", "Status", "text", [
      "under_review",
      "resolved",
      "dismissed",
    ]),
    f(
      "internal_note",
      "Ghi chú nội bộ",
      "Internal note",
      "textarea",
      undefined,
      1000,
    ),
  ],
  announcements: [
    f("title_vi", "Tiêu đề VI", "VI title", "text", undefined, 120),
    f("title_en", "Tiêu đề EN", "EN title", "text", undefined, 120),
    f("body_vi", "Nội dung VI", "VI body", "textarea", undefined, 2000),
    f("body_en", "Nội dung EN", "EN body", "textarea", undefined, 2000),
    f("status", "Trạng thái", "Status", "text", [
      "draft",
      "published",
      "archived",
    ]),
    f("severity", "Mức thông tin", "Severity", "text", ["info", "notice"]),
    f(
      "starts_at",
      "Bắt đầu (giờ thiết bị)",
      "Starts (device time)",
      "datetime-local",
    ),
    f(
      "expires_at",
      "Hết hạn (giờ thiết bị)",
      "Expires (device time)",
      "datetime-local",
    ),
  ],
  configuration: [
    f(
      "announcements_visible",
      "Hiển thị thông báo",
      "Show announcements",
      "boolean",
    ),
    f(
      "catalog_featured_count",
      "Số cosmetic nổi bật",
      "Featured cosmetic count",
      "number",
    ),
    f(
      "adjustment_max",
      "Giới hạn điều chỉnh coins (Owner)",
      "Coin adjustment limit (Owner)",
      "number",
    ),
  ],
  administrators: [
    f("role", "Vai trò", "Role", "text", [
      "owner",
      "administrator",
      "content_manager",
      "moderator",
      "viewer",
    ]),
    f("active", "Cho phép truy cập", "Access enabled", "boolean"),
  ],
};
export const creatable = new Set<Section>([
  "words",
  "categories",
  "catalog",
  "announcements",
  "administrators",
]);
export function initialDraft(
  section: Section,
  row: Record<string, any> | null,
) {
  const result: Record<string, any> = {};
  for (const field of fields[section] ?? []) {
    const v =
      row?.[field.key] ??
      (field.type === "boolean"
        ? false
        : field.type === "number"
          ? field.key === "difficulty"
            ? 1
            : 0
          : (field.options?.[0] ?? ""));
    if (field.type === "datetime-local" && v) {
      const d = new Date(v);
      result[field.key] = new Date(d.getTime() - d.getTimezoneOffset() * 60000)
        .toISOString()
        .slice(0, 16);
    } else result[field.key] = v;
  }
  return result;
}
export function mutationData(section: Section, draft: Record<string, any>) {
  const data = { ...draft };
  for (const f of fields[section] ?? [])
    if (f.type === "datetime-local")
      data[f.key] = new Date(data[f.key]).toISOString();
  return data;
}
