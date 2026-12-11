<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import http from "@/api/http";
import { SIDE } from "@/utils/format";
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import AppDialog from "@/components/ui/AppDialog.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import CaseNavigation from "@/components/CaseNavigation.vue";
const router = useRouter(),
  id = useRoute().params.id,
  data = ref(null),
  items = ref([]),
  loading = ref(true),
  error = ref(""),
  saved = ref(""),
  busy = ref(false),
  confirmOpen = ref(false);
let savedTimer;
const TYPES = { FACT: "사실", CLAIM: "주장", EVIDENCE: "참고 자료" };
const editable = computed(
  () =>
    data.value &&
    !data.value.statement?.confirmed &&
    ["FILED", "CONSULTING"].includes(data.value.case.status),
);
const hasContent = computed(() => items.value.some((i) => i.content.trim()));
async function load() {
  error.value = "";
  try {
    data.value = await http.get(`/cases/${id}/statement`);
    items.value = (data.value.statement?.items || []).map((i) => ({
      itemType: i.itemType,
      slot: i.slot,
      content: i.content,
    }));
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
async function generate() {
  busy.value = true;
  error.value = "";
  try {
    await http.post(`/cases/${id}/statement`);
    await load();
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
async function persist() {
  const content = items.value
    .filter((i) => i.content.trim())
    .map((i) => ({ ...i, content: i.content.trim() }));
  if (!content.length) throw new Error("내용을 한 항목 이상 작성해주세요.");
  await http.put(`/cases/${id}/statement`, { items: content });
}
async function save() {
  busy.value = true;
  error.value = "";
  try {
    await persist();
    saved.value = "변경 사항을 저장했습니다.";
    clearTimeout(savedTimer);
    savedTimer = setTimeout(() => (saved.value = ""), 3000);
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
async function confirmStatement() {
  if (busy.value) return;
  busy.value = true;
  error.value = "";
  try {
    await persist();
    const result = await http.post(`/cases/${id}/statement/confirm`);
    confirmOpen.value = false;
    router.push(result.debateStarted ? `/cases/${id}` : `/cases/${id}/room`);
  } catch (e) {
    error.value = e.message;
    confirmOpen.value = false;
  } finally {
    busy.value = false;
  }
}
function add(itemType) {
  if (items.value.length < 15)
    items.value.push({ itemType, slot: null, content: "" });
}
onMounted(load);
onBeforeUnmount(() => clearTimeout(savedTimer));
</script>
<template>
  <PageLayout
    ><AsyncState
      :loading="loading"
      :error="!data ? error : ''"
      retry
      @retry="load"
      ><template v-if="data"
        ><CaseNavigation :id="id" :status="data.case.status" /><PageHeading
          eyebrow="YOUR STATEMENT"
          :title="`${SIDE[data.side]} 진술서`"
          description="당신의 입장이 정확하게 담겼는지 확인해주세요. 제출 전 내용을 수정할 수 있습니다."
          ><span :class="['badge', editable ? 'outline' : 'green']">{{
            editable ? "작성 중" : "제출 완료"
          }}</span></PageHeading
        >
        <div class="statement-layout">
          <article class="statement-paper">
            <header class="document-heading">
              <AppIcon name="scale" :size="27" />
              <p>탕탕 · AI 모의재판</p>
              <h2>진 술 서</h2>
              <span>{{ data.case.caseNo }}</span>
            </header>
            <dl class="document-meta">
              <div>
                <dt>사건</dt>
                <dd>{{ data.case.title }}</dd>
              </div>
              <div>
                <dt>진술인</dt>
                <dd>{{ SIDE[data.side] }} 측</dd>
              </div>
            </dl>
            <AsyncState
              :empty="!items.length"
              title="아직 작성된 진술서가 없습니다"
              description="변호사와 나눈 대화로 초안을 만들거나 직접 내용을 추가하세요."
              ><template #action
                ><AppButton v-if="editable" :loading="busy" @click="generate"
                  >상담 내용으로 초안 만들기</AppButton
                ></template
              >
              <section
                v-for="(item, i) in items"
                :key="i"
                class="statement-item"
              >
                <header>
                  <span>{{ String(i + 1).padStart(2, "0") }}</span>
                  <h3>{{ TYPES[item.itemType] || item.itemType }}</h3>
                  <button
                    v-if="editable"
                    type="button"
                    class="remove-item"
                    :aria-label="`${i + 1}번 항목 삭제`"
                    @click="items.splice(i, 1)"
                  >
                    <AppIcon name="close" :size="15" />
                  </button>
                </header>
                <textarea
                  v-if="editable"
                  v-model="item.content"
                  class="textarea"
                  rows="3"
                  maxlength="500"
                  :aria-label="`${TYPES[item.itemType]} ${i + 1}`"
                  placeholder="확인한 내용을 적어주세요."
                />
                <p v-else class="pre">{{ item.content }}</p>
                <span v-if="editable" class="item-length"
                  >{{ item.content.length }} / 500</span
                >
              </section></AsyncState
            >
            <div v-if="editable" class="row add-items">
              <AppButton
                v-for="(label, key) in TYPES"
                :key="key"
                variant="secondary"
                size="sm"
                icon="plus"
                :disabled="items.length >= 15"
                @click="add(key)"
                >{{ label }}</AppButton><span
                >{{ items.length }} / 15 항목</span
              >
            </div>
          </article>
          <aside class="statement-aside">
            <div class="card">
              <h3>제출 전 확인해주세요</h3>
              <ul>
                <li>실제로 있었던 일과 나의 의견이 구분되어 있나요?</li>
                <li>날짜와 금액 등 중요한 정보가 정확한가요?</li>
                <li>내가 바라는 해결 방법이 담겨 있나요?</li>
              </ul>
              <p class="muted small">
                제출한 진술서는 변론과 판단에 사용됩니다. 제출 후에는 수정할 수
                없습니다.
              </p>
            </div>
            <div v-if="editable" class="statement-actions">
              <p v-if="error" class="error" role="alert">{{ error }}</p>
              <p v-if="saved" class="save-message" role="status">{{ saved }}</p>
              <AppButton
                class="block"
                :disabled="busy || !hasContent"
                trailing="arrow"
                @click="confirmOpen = true"
                >진술서 제출하기</AppButton
              ><AppButton
                variant="secondary"
                class="block"
                :loading="busy"
                :disabled="!hasContent"
                @click="save"
                >임시 저장</AppButton
              ><AppButton
                :to="`/cases/${id}/consult`"
                variant="ghost"
                class="block"
                icon="back"
                >변호사와 더 이야기하기</AppButton
              >
            </div>
            <div v-else class="card submitted-note">
              <AppIcon name="check" :size="24" />
              <h3>진술서를 제출했습니다</h3>
              <p>
                사건 대기실에서 상대방의 준비 현황과 재판 진행을 확인하세요.
              </p>
              <AppButton
                :to="`/cases/${id}/room`"
                class="block"
                variant="secondary"
                >사건 대기실로</AppButton
              >
            </div>
          </aside>
        </div>
        <AppDialog
          v-model="confirmOpen"
          title="진술서를 제출할까요?"
          confirm-label="확인하고 제출"
          :busy="busy"
          @confirm="confirmStatement"
          ><p>
            제출한 내용은 재판 기록으로 사용되며 이후 수정할 수 없습니다. 사실과
            입장이 정확하게 정리되었는지 확인해주세요.
          </p></AppDialog
        ></template
      ></AsyncState
    ></PageLayout
  >
</template>
<style scoped>
.statement-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 290px;
  gap: 30px;
  align-items: start;
}
.statement-paper {
  background: #fff;
  border: 1px solid var(--line);
  border-top: 3px solid var(--metal-line);
  padding: 35px 40px;
  border-radius: 3px;
  box-shadow: 0 6px 20px #24391b04;
}
.document-heading {
  text-align: center;
}
.document-heading > svg {
  margin: auto;
  color: var(--muted);
}
.document-heading > p {
  font-size: 0.65rem;
  letter-spacing: 0.08em;
  color: var(--muted);
  margin-top: 12px;
}
.document-heading h2 {
  font-family: var(--serif);
  font-size: 1.7rem;
  letter-spacing: 0.25em;
  font-weight: 550;
  margin: 15px 0 10px;
}
.document-heading > span {
  font-size: 0.71rem;
  color: var(--muted);
}
.document-meta {
  margin: 28px 0;
  padding: 18px 0;
  border-block: 1px solid var(--line);
  display: grid;
  gap: 9px;
  font-size: 0.83rem;
}
.document-meta > div {
  display: grid;
  grid-template-columns: 65px 1fr;
  gap: 15px;
}
.document-meta dt {
  color: var(--muted);
}
.document-meta dd {
  margin: 0;
}
.statement-item {
  padding: 20px 0;
  border-bottom: 1px solid var(--line);
}
.statement-item > header {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 13px;
}
.statement-item > header > span {
  font-family: var(--serif);
  font-size: 0.9rem;
  color: var(--muted);
}
.statement-item h3 {
  font-size: 0.9rem;
  flex: 1;
}
.remove-item {
  background: none;
  border: 0;
  color: var(--muted);
  padding: 5px;
}
.statement-item .textarea {
  font-size: 0.86rem;
  min-height: 105px;
  background: var(--metal-surface);
}
.statement-item > p {
  font-size: 0.88rem;
  line-height: 2;
}
.item-length {
  display: block;
  text-align: right;
  font-size: 0.65rem;
  color: var(--muted);
  margin-top: 6px;
}
.add-items {
  margin-top: 24px;
  gap: 8px;
}
.add-items > span {
  margin-left: auto;
  font-size: 0.69rem;
  color: var(--muted);
}
.statement-aside {
  position: sticky;
  top: 100px;
}
.statement-aside h3 {
  font-size: 1rem;
  font-family: var(--serif);
}
.statement-aside ul {
  padding-left: 18px;
  font-size: 0.8rem;
  color: var(--ink-2);
  line-height: 1.9;
  margin: 20px 0;
}
.statement-aside li {
  margin: 9px 0;
}
.statement-aside .small {
  font-size: 0.73rem;
  padding-top: 16px;
  border-top: 1px solid var(--line);
}
.statement-actions {
  display: grid;
  gap: 11px;
  margin-top: 22px;
}
.save-message {
  font-size: 0.75rem;
  color: var(--green);
  text-align: center;
}
.submitted-note {
  margin-top: 20px;
  text-align: center;
  display: grid;
  gap: 13px;
}
.submitted-note > svg {
  margin: auto;
  color: var(--green);
}
.submitted-note p {
  font-size: 0.77rem;
  color: var(--muted);
}
@media (max-width: 900px) {
  .statement-layout {
    grid-template-columns: 1fr;
  }
  .statement-aside {
    position: static;
  }
  .statement-aside ul {
    display: grid;
    grid-template-columns: repeat(3, 1fr);
    gap: 20px;
  }
  .statement-actions {
    grid-template-columns: 1fr 1fr;
  }
  .statement-actions .error,
  .save-message {
    grid-column: 1/-1;
  }
}
@media (max-width: 640px) {
  .statement-paper {
    padding: 26px 22px;
  }
  .statement-aside ul {
    display: block;
  }
  .statement-actions {
    grid-template-columns: 1fr;
  }
  .add-items > span {
    width: 100%;
    margin: 4px 0 0;
    text-align: right;
  }
}
</style>
