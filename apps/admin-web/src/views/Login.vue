<script setup lang="ts">
import { ref, watch, onBeforeUnmount } from "vue";
import { useRouter, useRoute } from "vue-router";
import { useAuth } from "../stores/auth";
import { client, errorCode } from "../api";
import { t } from "../i18n";
const route = useRoute();
const auth = useAuth(),
  router = useRouter(),
  email = ref(""),
  password = ref(""),
  code = ref(""),
  factor = ref(""),
  factors = ref<{ id: string; friendly_name?: string }[]>([]),
  qr = ref(""),
  busy = ref(false),
  error = ref("");
let version = 0;
onBeforeUnmount(() => version++);
watch(
  () => [auth.requiresMfa, auth.epoch],
  async () => {
    const ticket = ++version;
    qr.value = "";
    factors.value = [];
    factor.value = "";
    code.value = "";
    password.value = "";
    if (!auth.requiresMfa || !client) return;
    try {
      const { data, error: e } = await client.auth.mfa.listFactors();
      if (ticket !== version) return;
      if (e) throw e;
      factors.value = data?.totp ?? [];
      factor.value = factors.value[0]?.id ?? "";
    } catch (e) {
      if (ticket === version) error.value = errorCode(e);
    }
  },
  { immediate: true },
);
async function enroll() {
  if (!client || busy.value) return;
  const ticket = version;
  busy.value = true;
  try {
    const { data, error: e } = await client.auth.mfa.enroll({
      factorType: "totp",
      friendlyName: "Admin web",
    });
    if (ticket !== version) return;
    if (e || !data) throw new Error();
    factor.value = data.id;
    factors.value = [{ id: data.id, friendly_name: "Admin web" }];
    qr.value =
      "data:image/svg+xml;utf8," + encodeURIComponent(data.totp.qr_code);
  } catch (e) {
    if (ticket === version) error.value = errorCode(e);
  } finally {
    busy.value = false;
  }
}
async function submit() {
  busy.value = true;
  error.value = "";
  try {
    if (auth.requiresMfa) await auth.mfa(factor.value, code.value);
    else await auth.login(email.value, password.value);
    password.value = "";
    code.value = "";
    if (auth.permissions.length) await router.replace("/dashboard");
  } catch (e) {
    error.value = errorCode(e);
  } finally {
    password.value = "";
    code.value = "";
    busy.value = false;
  }
}
</script>
<template>
  <main class="login card">
    <h1>{{ t(route.path === "/denied" ? "denied" : "login") }}</h1>
    <p v-if="auth.error" role="alert">{{ t(auth.error) }}</p>
    <p v-if="error" role="alert">{{ t(error) }}</p>
    <form @submit.prevent="submit">
      <template v-if="auth.requiresMfa"
        ><p>{{ t("mfaHint") }}</p>
        <button
          v-if="!factors.length"
          type="button"
          :disabled="busy || auth.working"
          @click="enroll"
        >
          {{ t("enrollMfa") }}</button><img
          v-if="qr"
          :src="qr"
          :alt="t('enrollMfa')"
          width="220"
          height="220" /><select v-model="factor" :aria-label="t('mfa')">
          <option v-for="f in factors" :key="f.id" :value="f.id">
            {{ f.friendly_name || "TOTP" }}
          </option></select
        ><label
          >{{ t("mfa")
          }}<input
            v-model="code"
            inputmode="numeric"
            autocomplete="one-time-code"
            pattern="[0-9]{6}"
            required /></label
      ></template>
      <template v-else
        ><label
          >{{ t("email")
          }}<input
            v-model="email"
            type="email"
            autocomplete="username"
            required /></label
        ><label
          >{{ t("password")
          }}<input
            v-model="password"
            type="password"
            autocomplete="current-password"
            required /></label
      ></template>
      <button :disabled="busy || auth.working || (auth.requiresMfa && !factor)">
        {{ t(busy ? "loading" : auth.requiresMfa ? "mfa" : "login") }}
      </button>
    </form>
    <button
      v-if="auth.uid"
      :disabled="busy || auth.working"
      @click="auth.logout()"
    >
      {{ t("logout") }}
    </button>
  </main>
</template>
