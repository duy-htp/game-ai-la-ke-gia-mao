import { beforeEach, describe, it, expect, vi } from "vitest";
import { createPinia, setActivePinia } from "pinia";
const fake = vi.hoisted(() => ({
  rpc: vi.fn(),
  getSession: vi.fn(),
  signInWithPassword: vi.fn(),
  signOut: vi.fn(),
  challengeAndVerify: vi.fn(),
}));
vi.mock("../src/api", () => ({
  client: {
    auth: {
      getSession: fake.getSession,
      signInWithPassword: fake.signInWithPassword,
      signOut: fake.signOut,
      stopAutoRefresh: vi.fn(),
      onAuthStateChange: vi.fn(),
      mfa: { challengeAndVerify: fake.challengeAndVerify },
    },
  },
  rpc: fake.rpc,
  errorCode: (e: Error) => e.message,
  ApiError: class extends Error {},
}));
import { useAuth } from "../src/stores/auth";
beforeEach(() => {
  setActivePinia(createPinia());
  vi.clearAllMocks();
  vi.stubGlobal("window", { sessionStorage: { removeItem: vi.fn() } });
  fake.getSession.mockResolvedValue({
    data: { session: { user: { id: "admin-a" } } },
  });
  fake.signInWithPassword.mockResolvedValue({ error: null });
  fake.signOut.mockResolvedValue({ error: null });
  fake.rpc.mockResolvedValue({
    permissions: ["dashboard.read"],
    requires_mfa: false,
  });
});
describe("server-verified admin session", () => {
  it("does not accept client role as authorization", async () => {
    fake.rpc.mockRejectedValue(new Error("admin_denied"));
    const auth = useAuth();
    await auth.login("example@test", "not-a-real-password");
    expect(auth.permissions).toEqual([]);
    expect(auth.error).toBe("admin_denied");
  });
  it("requires MFA before any permissions are populated", async () => {
    fake.rpc.mockResolvedValue({ permissions: [], requires_mfa: true });
    const auth = useAuth();
    await auth.login("example@test", "fixture");
    expect(auth.requiresMfa).toBe(true);
    expect(auth.permissions).toEqual([]);
  });
  it("revocation clears cached permission and invalidates responses", async () => {
    const auth = useAuth();
    await auth.login("example@test", "fixture");
    const epoch = auth.epoch;
    fake.rpc.mockRejectedValue(new Error("admin_denied"));
    expect(await auth.verify()).toBe(false);
    expect(auth.permissions).toEqual([]);
    expect(auth.epoch).toBeGreaterThan(epoch);
  });
  it("late membership response cannot restore privileges after logout", async () => {
    let resolve!: (value: any) => void;
    fake.rpc.mockImplementation(() => new Promise((r) => (resolve = r)));
    const auth = useAuth();
    const verify = auth.verify();
    await auth.logout();
    resolve({ permissions: ["administrators.manage"], requires_mfa: false });
    expect(await verify).toBe(false);
    expect(auth.permissions).toEqual([]);
  });
  it("failed verify can be retried without stale permissions", async () => {
    const auth = useAuth();
    fake.rpc.mockRejectedValueOnce(new Error("operation_failed"));
    expect(await auth.verify()).toBe(false);
    expect(await auth.verify()).toBe(true);
    expect(auth.error).toBe("");
  });
  it("a late password response cannot revive a signed-out session", async () => {
    let resolve!: (value: any) => void;
    fake.signInWithPassword.mockImplementationOnce(
      () => new Promise((r) => (resolve = r)),
    );
    const auth = useAuth();
    const login = auth.login("fixture@test", "fixture");
    await auth.logout();
    resolve({ error: null });
    await login;
    expect(auth.uid).toBeNull();
    expect(auth.permissions).toEqual([]);
    expect(fake.rpc).not.toHaveBeenCalled();
  });
});
