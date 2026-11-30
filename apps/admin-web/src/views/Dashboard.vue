<script setup lang="ts">
import { ref, onMounted, onBeforeUnmount } from "vue";
import { rpc, errorCode, type Row } from "../api";
import { useAuth } from "../stores/auth";
import { t, label } from "../i18n";
const auth = useAuth(),
  from = ref(new Date().toISOString().slice(0, 10)),
  to = ref(from.value),
  data = ref<Row | null>(null),
  busy = ref(false),
  error = ref("");
let sequence = 0;
async function load() {
  const request = ++sequence,
    epoch = auth.epoch;
  busy.value = true;
  error.value = "";
  try {
    const result = await rpc("admin_dashboard", {
      p_from: from.value,
      p_to: to.value,
    });
    if (request === sequence && epoch === auth.epoch) data.value = result;
  } catch (e) {
    if (request === sequence && epoch === auth.epoch) {
      error.value = errorCode(e);
      await auth.verify();
    }
  } finally {
    if (request === sequence) busy.value = false;
  }
}
onMounted(load);
onBeforeUnmount(() => sequence++);
const names: Record<string, [string, string]> = {
  total_profiles: ["Tổng profile", "Total profiles"],
  new_players: ["Người chơi mới", "New players"],
  completed_matches: ["Trận hoàn thành", "Completed matches"],
  rewarded_grants: ["Rewarded grants", "Rewarded grants"],
  remove_ads_entitlements: [
    "Quyền Remove Ads đang hoạt động",
    "Active Remove Ads entitlements",
  ],
  active_words: ["Từ đang hoạt động", "Active words"],
  catalog_items: ["Mục catalog", "Catalog items"],
  achievement_unlocks: ["Thành tựu mở khóa", "Achievement unlocks"],
  pending_reports: ["Báo cáo chờ xử lý", "Open reports"],
};
</script>
<template>
  <main>
    <h1>{{ t("dashboard") }}</h1>
    <p>{{ t("metricsHint") }}</p>
    <form class="toolbar" @submit.prevent="load">
      <label>{{ t("from") }}<input v-model="from" type="date" required /></label
      ><label>{{ t("to") }}<input v-model="to" type="date" required /></label
      ><button :disabled="busy">{{ t("retry") }}</button>
    </form>
    <p v-if="busy">{{ t("loading") }}</p>
    <p v-if="error" role="alert">{{ t(error) }}</p>
    <template v-if="data"
      ><div class="metrics">
        <article v-for="(name, key) in names" :key="key" class="card">
          <h3>{{ label(...name) }}</h3>
          <strong>{{ data[key] }}</strong>
        </article>
      </div>
      <h2>
        {{ label("Phòng hiện tại theo phase", "Current rooms by phase") }}
      </h2>
      <pre>{{ data.rooms_by_phase }}</pre>
      <h2>{{ label("Hoạt động theo ngày UTC", "Daily UTC activity") }}</h2>
      <table>
        <thead>
          <tr>
            <th>UTC</th>
            <th>{{ label("Người chơi mới", "New players") }}</th>
            <th>{{ label("Trận hoàn thành", "Completed matches") }}</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="row in data.daily_activity" :key="row.day">
            <td>{{ row.day }}</td>
            <td>{{ row.new_players }}</td>
            <td>{{ row.completed_matches }}</td>
          </tr>
        </tbody>
      </table>
      <h2>
        {{
          label(
            "Coin credits / debits theo nguồn",
            "Coin credits / debits by source",
          )
        }}
      </h2>
      <table>
        <tbody>
          <tr v-for="row in data.coin_flows" :key="row.reason">
            <td>{{ row.reason }}</td>
            <td>+{{ row.credits }}</td>
            <td>−{{ row.debits }}</td>
          </tr>
        </tbody>
      </table>
      <p>
        {{
          label(
            "Chưa có: online users, doanh thu, retention và số liệu provider.",
            "Unavailable: online users, revenue, retention and provider metrics.",
          )
        }}
      </p></template
    >
  </main>
</template>
