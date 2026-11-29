import { timingSafeEqual } from "node:crypto";
import { Buffer } from "node:buffer";

export interface EntitlementEvent {
  player: string;
  event: string;
  transaction: string;
  active: boolean;
  occurredAt: string;
}
interface Config {
  authorization?: string;
  appIds: Set<string>;
  environment: string;
}
const reply = (status: number, outcome: string) =>
  new Response(JSON.stringify({ outcome }), {
    status,
    headers: {
      "content-type": "application/json",
      "cache-control": "no-store",
    },
  });
const identifier = (v: unknown): v is string =>
  typeof v === "string" && v.length >= 3 && v.length <= 200 &&
  [...v].every((char) => char.charCodeAt(0) >= 32);

export function handler(
  config: Config,
  process: (event: EntitlementEvent) => Promise<void>,
) {
  return async (request: Request): Promise<Response> => {
    if (request.method !== "POST") return reply(405, "method_not_allowed");
    if (
      !config.authorization || !config.appIds.size ||
      !["PRODUCTION", "SANDBOX"].includes(config.environment)
    ) return reply(503, "server_unconfigured");
    const expected = Buffer.from(`Bearer ${config.authorization}`);
    const supplied = Buffer.from(request.headers.get("authorization") ?? "");
    if (
      expected.length !== supplied.length ||
      !timingSafeEqual(expected, supplied)
    ) {
      return reply(401, "unauthorized");
    }
    let payload;
    try {
      // Bound streamed bodies too; Content-Length alone is not trusted.
      const reader = request.body?.getReader();
      if (!reader) return reply(400, "invalid_json");
      const chunks: Uint8Array[] = [];
      let size = 0;
      try {
        while (true) {
          const { done, value } = await reader.read();
          if (done) break;
          size += value.length;
          if (size > 65536) return reply(413, "payload_too_large");
          chunks.push(value);
        }
      } finally {
        await reader.cancel();
      }
      payload = JSON.parse(Buffer.concat(chunks).toString("utf8"));
    } catch {
      return reply(400, "invalid_json");
    }
    const e = payload?.event;
    if (
      payload?.api_version !== "1.0" || !e || !identifier(e.id) ||
      e.id.length < 8
    ) {
      return reply(400, "invalid_event");
    }
    if (!config.appIds.has(e.app_id) || e.environment !== config.environment) {
      return reply(403, "event_scope_denied");
    }
    // Transfers are deliberately not interpreted as profile/account migrations.
    // Configure RevenueCat restore behavior to keep purchases with original UID.
    if (e.type === "TRANSFER") return reply(409, "transfer_requires_review");
    if (e.product_id !== "ai_la_ke_gia_mao_remove_ads") {
      return reply(200, "ignored_product");
    }
    let active: boolean;
    switch (e.type) {
      case "NON_RENEWING_PURCHASE":
      case "REFUND_REVERSED":
        active = true;
        break;
      case "CANCELLATION":
        // This product must be configured as non-consumable, never subscription.
        active = false;
        break;
      default:
        return reply(200, "ignored_event_type");
    }
    if (
      !["APP_STORE", "PLAY_STORE"].includes(e.store) ||
      typeof e.app_user_id !== "string" ||
      !/^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(e.app_user_id) ||
      !identifier(e.original_transaction_id) ||
      !Number.isSafeInteger(e.event_timestamp_ms) ||
      e.event_timestamp_ms <= 0 ||
      e.event_timestamp_ms > Date.now() + 300000 ||
      (active &&
        (!Array.isArray(e.entitlement_ids) ||
          !e.entitlement_ids.includes("remove_ads")))
    ) return reply(400, "invalid_event");
    try {
      await process({
        player: e.app_user_id,
        event: e.id,
        transaction: e.original_transaction_id,
        active,
        occurredAt: new Date(e.event_timestamp_ms).toISOString(),
      });
      return reply(200, "accepted");
    } catch {
      // Retryable; never expose DB errors or acknowledge an unpersisted event.
      return reply(503, "processing_unavailable");
    }
  };
}
