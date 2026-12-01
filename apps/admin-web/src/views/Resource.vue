<script setup lang="ts">
import ReleaseConfiguration from "./ReleaseConfiguration.vue";
import { vModalFocus } from "../modalFocus";
import { ref, computed, watch, onBeforeUnmount } from "vue";
import { useRoute, useRouter } from "vue-router";
import { rpc, errorCode, type Row } from "../api";
import { useAuth } from "../stores/auth";
import { type Section, writePermission } from "../policy";
import { fields, creatable, initialDraft, mutationData } from "../forms";
import { parseWordsCsv } from "../csv";
import { t, label } from "../i18n";
const props = defineProps<{ resource: Section }>(),
  auth = useAuth(),
  route = useRoute(),
  router = useRouter();
const rows = ref<Row[]>([]),
  offset = ref(0),
  next = ref<number | null>(null),
  busy = ref(false),
  error = ref(""),
  notice = ref(""),
  filters = ref<Row>({}),
  editor = ref(false),
  selected = ref<Row | null>(null),
  draft = ref<Row>({}),
  reason = ref(""),
  confirmed = ref(false),
  adminUid = ref(""),
  detail = ref<Row | null>(null),
  csv = ref(""),
  preview = ref<Row | null>(null),
  importing = ref(false),
  adjusting = ref(false),
  amount = ref(0),
  playerCode = ref("");
let sequence = 0,
  contextVersion = 0,
  fileVersion = 0,
  requestId = crypto.randomUUID();
const canWrite = computed(
  () =>
    !!writePermission[props.resource] &&
    auth.permissions.includes(writePermission[props.resource]!),
);
const canCreate = computed(
  () =>
    canWrite.value &&
    creatable.has(props.resource) &&
    (props.resource !== "catalog" ||
      auth.permissions.includes("catalog.price.write")),
);
const filterKeys = computed(() =>
  ["configuration", "administrators", "achievements"].includes(props.resource)
    ? []
    : props.resource === "audit"
      ? ["search", "actor", "target", "action", "from", "to"]
      : props.resource === "economy"
        ? ["search", "source", "from", "to"]
        : props.resource === "words"
          ? ["search", "status", "category", "difficulty"]
          : props.resource === "catalog"
            ? ["search", "status", "kind"]
            : ["search", "status"],
);
const columns = computed(() =>
  rows.value.length
    ? Object.keys(rows.value[0]).filter(
        (k) =>
          ![
            "body_vi",
            "body_en",
            "description_vi",
            "description_en",
            "cosmetics",
          ].includes(k),
      )
    : [],
);
const fieldLabel = (key: string) => {
  const f = fields[props.resource]?.find((f) => f.key === key);
  return f
    ? label(f.vi, f.en)
    : ((
        {
          code: t("code"),
          username: label("Tên người chơi", "Display name"),
          created_at: label("Ngày tạo UTC", "Created UTC"),
          revision: "Revision",
          admin_revision: "Revision",
          status: t("status"),
          action: t("action"),
          actor: t("actor"),
          reason: t("reason"),
          source_ref: label("Tham chiếu nguồn", "Source reference"),
          amount: t("amount"),
          balance_after: label("Số dư sau", "Balance after"),
          category: t("category"),
          reporter: label("Người báo cáo", "Reporter"),
          target: t("target"),
          description: label("Nội dung báo cáo", "Report description"),
          internal_note: label("Ghi chú nội bộ", "Internal note"),
        } as Row
      )[key] ?? key);
};
const text = (value: unknown) =>
  typeof value === "object" ? JSON.stringify(value) : String(value ?? "");
function current(ticket: number, epoch: number) {
  return ticket === sequence && epoch === auth.epoch;
}
async function load() {
  const ticket = ++sequence,
    epoch = auth.epoch;
  busy.value = true;
  error.value = "";
  try {
    const f = Object.fromEntries(
      Object.entries(filters.value).filter(([, v]) => v !== "" && v != null),
    );
    const result = await rpc("admin_list", {
      p_resource: props.resource,
      p_offset: offset.value,
      p_filter: f,
    });
    if (current(ticket, epoch)) {
      rows.value = result.items;
      next.value = result.next_offset;
    }
  } catch (e) {
    if (current(ticket, epoch)) {
      error.value = errorCode(e);
      await auth.verify();
    }
  } finally {
    if (current(ticket, epoch)) busy.value = false;
  }
}
watch(
  () => [props.resource, route.query],
  () => {
    sequence++;
    contextVersion++;
    fileVersion++;
    notice.value = "";
    rows.value = [];
    offset.value = 0;
    filters.value = { ...route.query };
    detail.value = null;
    editor.value = false;
    importing.value = false;
    adjusting.value = false;
    preview.value = null;
    csv.value = "";
    void load();
  },
  { immediate: true, deep: true },
);
onBeforeUnmount(() => {
  sequence++;
  contextVersion++;
  fileVersion++;
});
watch(
  [draft, reason, adminUid, amount, playerCode],
  () => {
    requestId = crypto.randomUUID();
    confirmed.value = false;
  },
  { deep: true },
);
watch(csv, () => {
  preview.value = null;
  requestId = crypto.randomUUID();
  confirmed.value = false;
});
function edit(row: Row | null) {
  selected.value = row;
  draft.value = initialDraft(props.resource, row);
  adminUid.value = row?.user_id ?? "";
  reason.value = "";
  confirmed.value = false;
  requestId = crypto.randomUUID();
  error.value = "";
  editor.value = true;
}
function lockedField(key: string) {
  return (
    (props.resource === "catalog" &&
      ((key === "price" && !auth.permissions.includes("catalog.price.write")) ||
        (!!selected.value && ["id", "kind"].includes(key)))) ||
    (props.resource === "categories" && !!selected.value && key === "key") ||
    (props.resource === "configuration" &&
      key === "adjustment_max" &&
      !auth.permissions.includes("economy.adjust"))
  );
}
async function mutate(kind: "save" | "import" | "adjust") {
  if (busy.value || !confirmed.value || reason.value.trim().length < 5) return;
  const epoch = auth.epoch,
    scope = contextVersion;
  busy.value = true;
  error.value = "";
  try {
    if (kind === "save")
      await rpc("admin_save", {
        p_resource: props.resource,
        p_id:
          props.resource === "administrators"
            ? adminUid.value
            : (selected.value?.id?.toString() ??
              (props.resource === "configuration" ? "singleton" : null)),
        p_revision:
          selected.value?.admin_revision ?? selected.value?.revision ?? null,
        p_data: mutationData(props.resource, draft.value),
        p_reason: reason.value,
        p_request: requestId,
      });
    else if (kind === "import") {
      const result = await rpc("admin_import_words", {
        p_rows: parseWordsCsv(csv.value),
        p_apply: true,
        p_reason: reason.value,
        p_request: requestId,
      });
      if (epoch !== auth.epoch || scope !== contextVersion) return;
      preview.value = result;
      if (!result.applied) return;
    } else
      await rpc("admin_adjust_coins", {
        p_code: playerCode.value,
        p_amount: amount.value,
        p_reason: reason.value,
        p_request: requestId,
      });
    if (epoch !== auth.epoch || scope !== contextVersion) return;
    editor.value = false;
    importing.value = false;
    adjusting.value = false;
    detail.value = null;
    notice.value = t("saved");
    requestId = crypto.randomUUID();
    await load();
  } catch (e) {
    if (epoch === auth.epoch && scope === contextVersion) {
      error.value = errorCode(e);
      if (
        ["admin_denied", "admin_mfa_required", "session_expired"].includes(
          error.value,
        )
      )
        await auth.verify();
    }
  } finally {
    if (epoch === auth.epoch && scope === contextVersion) busy.value = false;
  }
}
async function inspect(row: Row) {
  const ticket = ++sequence,
    epoch = auth.epoch;
  busy.value = true;
  error.value = "";
  try {
    const result = await rpc("admin_player", { p_code: row.code });
    if (current(ticket, epoch)) detail.value = result;
  } catch (e) {
    if (current(ticket, epoch)) error.value = errorCode(e);
  } finally {
    if (current(ticket, epoch)) busy.value = false;
  }
}
async function validateCsv() {
  const epoch = auth.epoch,
    scope = contextVersion;
  busy.value = true;
  error.value = "";
  try {
    const result = await rpc("admin_import_words", {
      p_rows: parseWordsCsv(csv.value),
      p_apply: false,
      p_reason: reason.value,
      p_request: requestId,
    });
    if (epoch === auth.epoch && scope === contextVersion)
      preview.value = result;
  } catch (e) {
    if (epoch === auth.epoch && scope === contextVersion)
      error.value =
        e instanceof Error && e.message.startsWith("unsafeCsv")
          ? "unsafeCsv"
          : errorCode(e);
  } finally {
    if (epoch === auth.epoch && scope === contextVersion) busy.value = false;
  }
}
async function readFile(event: Event) {
  const file = (event.target as HTMLInputElement).files?.[0];
  if (!file) return;
  if (file.size > 1_000_000) {
    error.value = "unsafeCsv";
    return;
  }
  const epoch = auth.epoch,
    scope = contextVersion,
    ticket = ++fileVersion;
  let contents: string;
  try {
    contents = await file.text();
  } catch {
    if (epoch === auth.epoch && scope === contextVersion)
      error.value = "unsafeCsv";
    return;
  }
  if (
    epoch === auth.epoch &&
    scope === contextVersion &&
    ticket === fileVersion
  )
    csv.value = contents;
}
function reload() {
  editor.value = false;
  detail.value = null;
  void load();
}
</script>
<template>
  <ReleaseConfiguration v-if="resource === 'configuration'" />
  <main>
    <h1>{{ t(resource) }}</h1>
    <form
      class="toolbar"
      @submit.prevent="
        offset = 0;
        load();
      "
    >
      <label v-for="key in filterKeys" :key="key"
        >{{ t(key)
        }}<input
          v-model="filters[key]"
          :type="['from', 'to'].includes(key) ? 'date' : 'text'"
          maxlength="80" /></label
      ><button :disabled="busy">{{ t("search") }}</button>
    </form>
    <div class="toolbar">
      <button :disabled="busy" @click="reload">{{ t("retry") }}</button><button
        v-if="canCreate"
        :disabled="busy"
        @click="edit(null)"
      >
        {{ t("create") }}</button
      ><button
        v-if="resource === 'words' && canWrite"
        @click="
          importing = true;
          reason = '';
          preview = null;
        "
      >
        {{ t("import") }}</button
      ><button
        v-if="
          resource === 'economy' && auth.permissions.includes('economy.adjust')
        "
        @click="
          adjusting = true;
          reason = '';
          confirmed = false;
        "
      >
        {{ t("adjust") }}
      </button>
    </div>
    <p v-if="busy" role="status">{{ t("loading") }}</p>
    <p v-if="error" role="alert">{{ t(error) }}</p>
    <p v-if="notice" role="status">{{ notice }}</p>
    <p v-if="!busy && !error && !rows.length">{{ t("empty") }}</p>
    <div class="table-wrap" tabindex="0" :aria-label="t(resource)">
      <table>
        <thead>
          <tr>
            <th v-for="key in columns" :key="key" scope="col">
              {{ fieldLabel(key) }}
            </th>
            <th>{{ t("action") }}</th>
          </tr>
        </thead>
        <tbody>
          <tr
            v-for="(row, i) in rows"
            :key="row.id ?? row.user_id ?? row.code ?? i"
          >
            <td v-for="key in columns" :key="key" :title="text(row[key])">
              {{ text(row[key]).slice(0, 240) }}
            </td>
            <td class="row-actions">
              <button v-if="canWrite" :disabled="busy" @click="edit(row)">
                {{ t("edit") }}</button><button
                v-if="resource === 'players'"
                :disabled="busy"
                @click="inspect(row)"
              >
                {{ t("detail") }}</button
              ><button
                v-if="
                  resource === 'catalog' &&
                  auth.permissions.includes('audit.read')
                "
                @click="
                  router.push({
                    path: '/audit',
                    query: { target: row.id, action: 'save.catalog' },
                  })
                "
              >
                {{ t("priceHistory") }}
              </button>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    <div class="toolbar">
      <button
        :disabled="busy || offset === 0"
        @click="
          offset -= 50;
          load();
        "
      >
        {{ t("previous") }}</button><span
        >{{ offset + 1 }}–{{ offset + rows.length }}</span
      ><button
        :disabled="busy || next === null"
        @click="
          offset = next!;
          load();
        "
      >
        {{ t("next") }}
      </button>
    </div>
    <p v-if="resource === 'configuration' || resource === 'achievements'">
      {{ t("readOnly") }}
    </p>
    <section v-if="detail" class="card">
      <h2>{{ t("detail") }} · {{ detail.code }}</h2>
      <dl>
        <template v-for="(value, key) in detail" :key="key"
          ><dt>{{ fieldLabel(String(key)) }}</dt>
          <dd>
            <pre>{{ text(value) }}</pre>
          </dd></template
        >
      </dl>
      <button
        v-if="auth.permissions.includes('economy.read')"
        @click="
          router.push({ path: '/economy', query: { search: detail.code } })
        "
      >
        {{ t("economy") }}</button><button @click="detail = null">
        {{ t("cancel") }}
      </button>
    </section>
    <div
      v-if="editor || importing || adjusting"
      v-modal-focus
      class="overlay"
      role="dialog"
      aria-modal="true"
      :aria-label="t('confirm')"
    >
      <form
        class="editor card"
        @submit.prevent="
          mutate(editor ? 'save' : importing ? 'import' : 'adjust')
        "
      >
        <fieldset :disabled="busy">
          <h2>{{ t("confirm") }}</h2>
          <p v-if="error" role="alert">{{ t(error) }}</p>
          <template v-if="editor"
            ><label v-if="resource === 'administrators'"
              >{{ t("actor")
              }}<input
                v-model="adminUid"
                required
                :disabled="!!selected" /></label
            ><label v-for="field in fields[resource]" :key="field.key"
              >{{ label(field.vi, field.en)
              }}<input
                v-if="field.type === 'boolean'"
                v-model="draft[field.key]"
                type="checkbox"
                :disabled="lockedField(field.key)" /><select
                v-else-if="field.options"
                v-model="draft[field.key]"
                :disabled="lockedField(field.key)"
              >
                <option v-for="option in field.options" :key="option">
                  {{ option }}
                </option></select
              ><textarea
                v-else-if="field.type === 'textarea'"
                v-model="draft[field.key]"
                :maxlength="field.max"
                :required="
                  resource === 'announcements' || resource === 'achievements'
                "
              ></textarea
              ><input
                v-else-if="field.type === 'number'"
                v-model.number="draft[field.key]"
                type="number"
                step="1"
                required
                :disabled="lockedField(field.key)" /><input
                v-else
                v-model="draft[field.key]"
                :type="field.type || 'text'"
                required
                :maxlength="field.max ?? 100"
                :disabled="lockedField(field.key)"
            /></label>
            <section v-if="resource === 'announcements'" class="preview">
              <h3>{{ t("preview") }}</h3>
              <h4>{{ label(draft.title_vi, draft.title_en) }}</h4>
              <p class="plain-text">
                {{ label(draft.body_vi, draft.body_en) }}
              </p>
            </section></template
          >
          <template v-if="importing"
            ><p>{{ t("csvHint") }}</p>
            <input
              type="file"
              accept=".csv,text/csv"
              @change="readFile"
            /><textarea v-model="csv" rows="10" maxlength="1000000"></textarea
            ><button type="button" :disabled="busy" @click="validateCsv">
              {{ t("preview") }}
            </button>
            <pre v-if="preview">{{ JSON.stringify(preview, null, 2) }}</pre>
          </template>
          <template v-if="adjusting"
            ><label
              >{{ t("code")
              }}<input v-model="playerCode" maxlength="8" required /></label
            ><label
              >{{ t("amount")
              }}<input
                v-model.number="amount"
                type="number"
                step="1"
                required /></label
          ></template>
          <label
            >{{ t("reason")
            }}<textarea
              v-model="reason"
              minlength="5"
              maxlength="500"
              required
            ></textarea></label
          ><label class="checkbox"
            ><input v-model="confirmed" type="checkbox" required />{{
              t("approved")
            }}</label
          >
          <div class="toolbar">
            <button
              :disabled="
                busy ||
                !confirmed ||
                (importing && !preview?.valid) ||
                error === 'revision_conflict'
              "
            >
              {{ t(importing ? "apply" : "save") }}</button><button
              type="button"
              :disabled="busy"
              @click="
                editor = false;
                importing = false;
                adjusting = false;
              "
            >
              {{ t("cancel") }}
            </button>
          </div>
        </fieldset>
      </form>
    </div>
  </main>
</template>
