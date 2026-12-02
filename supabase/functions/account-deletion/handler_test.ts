import { type DeletionBackend, handler } from "./handler.ts";
function assert(value: unknown) {
  if (!value) throw new Error("assertion failed");
}
Deno.test("no authentication cannot invoke privileged deletion", async () => {
  const backend: DeletionBackend = {
    user: () => {
      throw new Error("must not run");
    },
    status: () => Promise.resolve(null),
    claim: () => Promise.resolve(true),
    remove: () => Promise.resolve(),
    finish: () => Promise.resolve(),
  };
  assert(
    (await handler(backend)(new Request("https://local", { method: "POST" })))
      .status === 401,
  );
});
Deno.test("body target ignored; only verified requesting UID removed", async () => {
  let target = "";
  const backend: DeletionBackend = {
    user: () => Promise.resolve("verified-user"),
    status: () => Promise.resolve({ state: "access_revoked" }),
    claim: () => Promise.resolve(true),
    remove: (uid) => {
      target = uid;
      return Promise.resolve();
    },
    finish: () => Promise.resolve(),
  };
  const response = await handler(backend)(
    new Request("https://local", {
      method: "POST",
      headers: { authorization: "Bearer test" },
      body: JSON.stringify({ uid: "victim" }),
    }),
  );
  assert(response.status === 200 && target === "verified-user");
});
Deno.test("partial auth removal failure never claims completion", async () => {
  const response = await handler({
    user: () => Promise.resolve("u"),
    status: () => Promise.resolve({ state: "access_revoked" }),
    claim: () => Promise.resolve(true),
    remove: () => Promise.reject(new Error("private error")),
    finish: () => Promise.reject(new Error("must not run")),
  })(
    new Request("https://local", {
      method: "POST",
      headers: { authorization: "Bearer test" },
    }),
  );
  assert(response.status === 503);
  assert(!(await response.text()).includes("private error"));
});
Deno.test("unrequested deletion is denied", async () => {
  const response = await handler({
    user: () => Promise.resolve("u"),
    status: () => Promise.resolve(null),
    claim: () => Promise.resolve(true),
    remove: () => Promise.reject(new Error("must not run")),
    finish: () => Promise.resolve(),
  })(
    new Request("https://local", {
      method: "POST",
      headers: { authorization: "Bearer test" },
    }),
  );
  assert(response.status === 409);
});
Deno.test("concurrent lease holder prevents duplicate Auth operation", async () => {
  const response = await handler({
    user: () => Promise.resolve("u"),
    status: () => Promise.resolve({ state: "access_revoked" }),
    claim: () => Promise.resolve(false),
    remove: () => Promise.reject(new Error("must not run")),
    finish: () => Promise.reject(new Error("must not run")),
  })(
    new Request("https://local", {
      method: "POST",
      headers: { authorization: "Bearer test" },
    }),
  );
  assert(response.status === 202);
});
