import { handler } from "./handler.ts";

Deno.serve(handler({
  authorization: Deno.env.get("REVENUECAT_WEBHOOK_AUTH"),
  appIds: new Set(
    (Deno.env.get("REVENUECAT_APP_IDS") ?? "").split(",").map((s) => s.trim())
      .filter(Boolean),
  ),
  environment: Deno.env.get("REVENUECAT_WEBHOOK_ENVIRONMENT") ?? "",
}, async (event) => {
  const base = Deno.env.get("SUPABASE_URL");
  const secret = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!base || !secret) throw new Error("server_unconfigured");
  const response = await fetch(
    `${base}/rest/v1/rpc/process_verified_entitlement_event`,
    {
      method: "POST",
      signal: AbortSignal.timeout(5000),
      headers: {
        apikey: secret,
        Authorization: `Bearer ${secret}`,
        "content-type": "application/json",
      },
      body: JSON.stringify({
        p_player_id: event.player,
        p_provider: "revenuecat",
        p_provider_event_id: event.event,
        p_source_transaction_id: event.transaction,
        p_active: event.active,
        p_provider_occurred_at: event.occurredAt,
      }),
    },
  );
  if (!response.ok) throw new Error("database_unavailable");
}));
