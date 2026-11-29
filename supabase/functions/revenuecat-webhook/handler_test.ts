import { type EntitlementEvent, handler } from "./handler.ts";
const config = {
  authorization: "local-test-secret",
  appIds: new Set(["app-test"]),
  environment: "SANDBOX",
};
const event = {
  id: "event-one",
  type: "NON_RENEWING_PURCHASE",
  app_id: "app-test",
  environment: "SANDBOX",
  app_user_id: "86000000-0000-4000-8000-000000000001",
  original_transaction_id: "transaction-one",
  event_timestamp_ms: 1700000000000,
  product_id: "ai_la_ke_gia_mao_remove_ads",
  store: "PLAY_STORE",
  entitlement_ids: ["remove_ads"],
};
function request(overrides = {}, auth = "Bearer local-test-secret") {
  return new Request("https://local.test", {
    method: "POST",
    headers: { authorization: auth },
    body: JSON.stringify({
      api_version: "1.0",
      event: { ...event, ...overrides },
    }),
  });
}
function assert(value: unknown) {
  if (!value) throw new Error("assertion failed");
}
Deno.test("purchase, refund and refund reversal map to explicit state", async () => {
  const seen: EntitlementEvent[] = [];
  const endpoint = handler(config, (e) => {
    seen.push(e);
    return Promise.resolve();
  });
  for (
    const type of ["NON_RENEWING_PURCHASE", "CANCELLATION", "REFUND_REVERSED"]
  ) {
    assert((await endpoint(request({ type }))).status === 200);
  }
  assert(
    seen.length === 3 && seen[0].active && !seen[1].active && seen[2].active,
  );
});
Deno.test("authentication, app and environment isolation prevent mutation", async () => {
  let calls = 0;
  const endpoint = handler(config, () => {
    calls++;
    return Promise.resolve();
  });
  assert((await endpoint(request({}, "wrong"))).status === 401);
  assert(
    (await endpoint(request({ environment: "PRODUCTION" }))).status === 403,
  );
  assert((await endpoint(request({ app_id: "another-app" }))).status === 403);
  assert(calls === 0);
});
Deno.test("test, subscription and unrelated product events never grant", async () => {
  let calls = 0;
  const endpoint = handler(config, () => {
    calls++;
    return Promise.resolve();
  });
  for (
    const type of [
      "TEST",
      "INITIAL_PURCHASE",
      "RENEWAL",
      "BILLING_ISSUE",
      "TEMPORARY_ENTITLEMENT_GRANT",
    ]
  ) {
    assert((await endpoint(request({ type }))).status === 200);
  }
  assert((await endpoint(request({ product_id: "other" }))).status === 200);
  assert((await endpoint(request({ type: "TRANSFER" }))).status === 409);
  assert(calls === 0);
});
Deno.test("malformed identity, entitlement, timestamp and transaction fail closed", async () => {
  let calls = 0;
  const endpoint = handler(config, () => {
    calls++;
    return Promise.resolve();
  });
  for (
    const fields of [
      { app_user_id: "$RCAnonymousID:test" },
      { entitlement_ids: "remove_ads" },
      { original_transaction_id: null },
      { event_timestamp_ms: -1 },
    ]
  ) {
    assert((await endpoint(request(fields))).status === 400);
  }
  assert(calls === 0);
});
Deno.test("DB failure returns retryable status without leaking details", async () => {
  const endpoint = handler(
    config,
    () => Promise.reject(new Error("secret database detail")),
  );
  const response = await endpoint(request());
  assert(
    response.status === 503 && !(await response.text()).includes("secret"),
  );
});
Deno.test("missing config and oversized body fail closed", async () => {
  const process = () => Promise.resolve();
  assert(
    (await handler({ ...config, appIds: new Set() }, process)(request()))
      .status === 503,
  );
  assert(
    (await handler(config, process)(
      new Request("https://local.test", {
        method: "POST",
        headers: { authorization: "Bearer local-test-secret" },
        body: "a".repeat(65537),
      }),
    )).status === 413,
  );
});
