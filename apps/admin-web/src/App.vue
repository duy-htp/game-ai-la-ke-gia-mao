<script setup lang="ts">
import { onMounted, onUnmounted, watch } from "vue";
import { useRouter } from "vue-router";
import { useAuth } from "./stores/auth";
import { sections, mayVisit } from "./policy";
import { locale, t } from "./i18n";
const auth = useAuth(),
  router = useRouter();
watch(
  locale,
  (value) => {
    document.documentElement.lang = value;
    try {
      localStorage.setItem("admin.presentation.language", value);
    } catch {}
  },
  { immediate: true },
);
async function resume() {
  if (document.visibilityState === "visible" && auth.uid) await auth.verify();
}
onMounted(() => document.addEventListener("visibilitychange", resume));
onUnmounted(() => document.removeEventListener("visibilitychange", resume));
watch(
  () => auth.error,
  (e) => {
    if (e === "admin_denied" || e === "session_expired")
      void router.replace("/denied");
  },
);
async function logout() {
  await auth.logout();
  await router.replace("/login");
}
</script>
<template>
  <div class="shell">
    <a class="skip-link" href="#admin-content">{{ t("skipContent") }}</a>
    <aside>
      <h2>AI LÀ KẺ GIẢ MẠO?</h2>
      <p>Live Operations</p>
      <select v-model="locale" :aria-label="t('language')">
        <option value="vi">Tiếng Việt</option>
        <option value="en">English</option>
      </select>
      <nav :aria-label="t('navigation')">
        <template v-for="section in sections" :key="section"
          ><RouterLink
            v-if="mayVisit(auth.permissions, section)"
            :to="`/${section}`"
            >{{ t(section) }}</RouterLink
          ></template
        >
      </nav>
      <button v-if="auth.uid" :disabled="auth.working" @click="logout">
        {{ t("logout") }}
      </button>
    </aside>
    <section id="admin-content" tabindex="-1">
      <RouterView :key="auth.epoch" />
    </section>
  </div>
</template>
