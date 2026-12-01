import { recordAdminFailure } from "./diagnostics";
import { createClient } from "@supabase/supabase-js";
export const configured =
  !!import.meta.env.VITE_SUPABASE_URL &&
  !!import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY;
export const client = configured
  ? createClient(
      import.meta.env.VITE_SUPABASE_URL,
      import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY,
      {
        auth: {
          storage: window.sessionStorage,
          storageKey: "impostor-admin-auth",
          detectSessionInUrl: false,
        },
      },
    )
  : null;
export type Row = Record<string, any>;
export class ApiError extends Error {
  constructor(readonly code: string) {
    super(code);
  }
}
const codes = new Set([
  "admin_denied",
  "admin_mfa_required",
  "revision_conflict",
  "request_conflict",
  "final_owner_required",
  "self_membership_change_denied",
  "admin_account_required",
  "reason_required",
  "invalid_fields",
  "invalid_content",
  "duplicate_content",
  "content_pool_unsafe",
  "word_in_active_game",
  "immutable_identifier",
  "invalid_asset",
  "condition_change_not_approved",
  "invalid_transition",
  "adjustment_limit",
  "insufficient_coins",
  "invalid_date_range",
  "invalid_page",
  "invalid_import",
  "category_start_inactive",
  "announcement_start_draft",
  "configuration_not_allowed",
  "player_unavailable",
]);
// No user-entered RPC names; this is the complete admin API surface.
export type Method =
  | "get_release_configuration"
  | "admin_update_release_configuration"
  | "admin_session"
  | "admin_dashboard"
  | "admin_list"
  | "admin_player"
  | "admin_save"
  | "admin_adjust_coins"
  | "admin_import_words";
export async function rpc(method: Method, params: Row = {}): Promise<any> {
  if (!client) throw new ApiError("configuration_error");
  const { data, error } = await client.rpc(method, params);
  if (error) {
    recordAdminFailure();
    throw new ApiError(
      codes.has(error.message)
        ? error.message
        : error.code === "PGRST301"
          ? "session_expired"
          : "operation_failed",
    );
  }
  return data;
}
export const errorCode = (e: unknown) =>
  e instanceof ApiError ? e.code : "operation_failed";
