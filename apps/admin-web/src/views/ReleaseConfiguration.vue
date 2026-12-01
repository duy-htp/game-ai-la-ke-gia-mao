<script setup lang="ts">
import { ref, onMounted } from "vue";
import { rpc, errorCode } from "../api";
import { useAuth } from "../stores/auth";
import { label } from "../i18n";
const auth = useAuth(),
  data = ref<Record<string, any>>({}),
  revision = ref(0),
  reason = ref(""),
  busy = ref(false),
  error = ref("");
let requestId = crypto.randomUUID();
const numbers = [
  "android_min_build",
  "android_latest_build",
  "ios_min_build",
  "ios_latest_build",
];
const messages = [
  "maintenance_vi",
  "maintenance_en",
  "update_vi",
  "update_en",
  "required_vi",
  "required_en",
  "android_store_url",
  "ios_store_url",
];
async function load() {
  try {
    const result = await rpc("get_release_configuration");
    revision.value = result.revision;
    delete result.revision;
    data.value = result;
  } catch (e) {
    error.value = errorCode(e);
  }
}
async function save() {
  busy.value = true;
  error.value = "";
  try {
    await rpc("admin_update_release_configuration", {
      p_data: data.value,
      p_revision: revision.value,
      p_reason: reason.value,
      p_request: requestId,
    });
    requestId = crypto.randomUUID();
    await load();
  } catch (e) {
    error.value = errorCode(e);
  } finally {
    busy.value = false;
  }
}
onMounted(load);
</script>
<template>
  <section>
    <h2>{{ label("Phiên bản & bảo trì", "Version & maintenance") }}</h2>
    <p>
      {{
        label(
          "Không dừng trận đang chơi. Cần triển khai đồng bộ M14/M17.",
          "Existing games continue. Coordinated M14/M17 rollout remains required.",
        )
      }}
    </p>
    <p role="alert">{{ error }}</p>
    <form v-if="revision" @submit.prevent="save">
      <fieldset
        :disabled="busy || !auth.permissions.includes('configuration.write')"
      >
        <label
          ><input type="checkbox" v-model="data.maintenance_enabled" />{{
            label("Bật bảo trì", "Enable maintenance")
          }}</label
        >
        <label v-for="key in numbers" :key="key"
          >{{ key
          }}<input
            type="number"
            min="0"
            step="1"
            v-model.number="data[key]"
            required
        /></label>
        <label v-for="key in messages" :key="key"
          >{{ key }}<input v-model="data[key]" maxlength="500"
        /></label>
        <label
          v-for="key in ['maintenance_starts_at', 'maintenance_ends_at']"
          :key="key"
          >{{ key }} (ISO UTC)<input
            :value="data[key] ?? ''"
            @input="
              data[key] = ($event.target as HTMLInputElement).value || null
            "
        /></label>
        <label
          >{{ label("Lý do", "Reason")
          }}<input v-model="reason" minlength="5" maxlength="500" required
        /></label>
        <button>
          {{ label("Lưu cấu hình có audit", "Save audited configuration") }}
        </button>
      </fieldset>
    </form>
  </section>
</template>
