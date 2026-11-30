import { defineStore } from "pinia";
import { ref } from "vue";
import { client, rpc, errorCode, ApiError } from "../api";
export const useAuth = defineStore("auth", () => {
  const uid = ref<string | null>(null),
    permissions = ref<string[]>([]),
    requiresMfa = ref(false),
    ready = ref(false),
    error = ref(""),
    epoch = ref(0),
    working = ref(false);
  let started = false,
    checking = 0,
    pending: Promise<boolean> | null = null,
    locallySignedOut = false,
    authOperation = 0;
  function clear() {
    permissions.value = [];
    requiresMfa.value = false;
    epoch.value++;
    checking++;
    pending = null;
  }
  function verify(): Promise<boolean> {
    if (pending) return pending;
    const task = check().finally(() => {
      if (pending === task) pending = null;
    });
    pending = task;
    return task;
  }
  async function check() {
    const ticket = ++checking,
      scope = epoch.value;
    try {
      const result = await rpc("admin_session");
      if (ticket !== checking || scope !== epoch.value) return false;
      if (
        permissions.value.length &&
        JSON.stringify(permissions.value) !== JSON.stringify(result.permissions)
      )
        epoch.value++;
      permissions.value = result.permissions;
      requiresMfa.value = result.requires_mfa;
      error.value = "";
      return !requiresMfa.value;
    } catch (e) {
      if (ticket === checking && scope === epoch.value) {
        clear();
        error.value = errorCode(e);
      }
      return false;
    }
  }
  async function initialize() {
    if (started) return;
    started = true;
    if (!client) {
      error.value = "configuration_error";
      ready.value = true;
      return;
    }
    client.auth.onAuthStateChange((event, session) => {
      if (locallySignedOut) return;
      const next = session?.user.id ?? null;
      if (next !== uid.value || event === "SIGNED_OUT") {
        clear();
        uid.value = next;
      }
      if (next && event === "TOKEN_REFRESHED")
        setTimeout(() => {
          void verify();
        }, 0);
    });
    const { data } = await client.auth.getSession();
    uid.value = data.session?.user.id ?? null;
    if (uid.value) await verify();
    ready.value = true;
  }
  async function login(email: string, password: string) {
    if (working.value) return;
    working.value = true;
    const operation = ++authOperation;
    locallySignedOut = false;
    clear();
    error.value = "";
    try {
      if (!client) throw new ApiError("configuration_error");
      const { error: e } = await client.auth.signInWithPassword({
        email,
        password,
      });
      if (e) throw new ApiError("operation_failed");
      if (operation !== authOperation) {
        if (locallySignedOut) await client.auth.signOut({ scope: "local" });
        return;
      }
      const { data } = await client.auth.getSession();
      if (operation !== authOperation) return;
      uid.value = data.session?.user.id ?? null;
      await verify();
    } catch (e) {
      if (operation === authOperation) error.value = errorCode(e);
      throw e;
    } finally {
      working.value = false;
    }
  }
  async function mfa(factorId: string, code: string) {
    if (working.value) return;
    working.value = true;
    const operation = ++authOperation;
    try {
      if (!client) throw new ApiError("configuration_error");
      const { error: e } = await client.auth.mfa.challengeAndVerify({
        factorId,
        code,
      });
      if (e) throw new ApiError("operation_failed");
      if (operation !== authOperation) {
        if (locallySignedOut) await client.auth.signOut({ scope: "local" });
        return;
      }
      await verify();
    } catch (e) {
      if (operation === authOperation) error.value = errorCode(e);
      throw e;
    } finally {
      working.value = false;
    }
  }
  async function logout() {
    authOperation++;
    locallySignedOut = true;
    clear();
    uid.value = null;
    error.value = "";
    await client?.auth.signOut({ scope: "local" });
    client?.auth.stopAutoRefresh();
    window.sessionStorage.removeItem("impostor-admin-auth");
  }
  return {
    uid,
    permissions,
    requiresMfa,
    ready,
    error,
    epoch,
    working,
    initialize,
    verify,
    login,
    mfa,
    logout,
  };
});
