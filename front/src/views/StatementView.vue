<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import http from "@/api/http";
import { SIDE } from "@/utils/format";
import PageLayout from "@/layouts/PageLayout.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import AppDialog from "@/components/ui/AppDialog.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import CourtCharacter from "@/components/court/CourtCharacter.vue";
import CaseNavigation from "@/components/CaseNavigation.vue";
const router = useRouter(),
  id = useRoute().params.id,
  data = ref(null),
  items = ref([]),
  loading = ref(true),
  error = ref(""),
  saved = ref(""),
  busy = ref(false),
  confirmOpen = ref(false),
  openToJury = ref(null);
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
    if (data.value.case.type === "CONSULT") {
      await router.replace(`/consultations/${id}`);
      return;
    }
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
const juryChoices = computed(() =>
  data.value?.opponentAgreed
    ? [
        [
          true,
          "동의해요",
          "변론부터 모두에게 공개하고, 변론이 끝나면 배심원 투표를 받아요.",
        ],
        [false, "동의하지 않아요", "재판은 비공개로 유지하고 바로 판결해요."],
      ]
    : [
        [
          true,
          "배심원도 부르기",
          "상대도 동의하면 변론부터 모두가 보고, 끝나면 투표해요.",
        ],
        [false, "우리끼리만", "AI 판사가 바로 판결해요."],
      ],
);
async function reviewStatement() {
  busy.value = true;
  error.value = "";
  try {
    const latest = await http.get(`/cases/${id}/statement`);
    data.value.opponentAgreed = latest.opponentAgreed;
    openToJury.value = null;
    confirmOpen.value = true;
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
    const result = await http.post(`/cases/${id}/statement/confirm`, {
      openToJury: openToJury.value === true,
    });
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
        ><CaseNavigation :id="id" :status="data.case.status" />
        <div class="statement">
          <header class="statement-heading">
            <div>
              <h1>{{ SIDE[data.side] }} 진술서</h1>
              <p>
                {{
                  editable
                    ? "틀린 내용만 고쳐주세요. 이 내용으로 변론합니다."
                    : "제출했어요. 이 내용으로 변론합니다."
                }}
              </p>
            </div>
            <CourtCharacter
              :role="data.side"
              :pose="editable ? 'idle' : 'win'"
            />
          </header>
          <article class="statement-paper">
            <AsyncState
              :empty="!items.length"
              title="아직 작성된 진술서가 없습니다"
              description="변호사와 나눈 대화로 만들어 드릴게요."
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
                  rows="2"
                  maxlength="500"
                  :aria-label="`${TYPES[item.itemType]} ${i + 1}`"
                  placeholder="확인한 내용을 적어주세요."
                />
                <p v-else class="pre">{{ item.content }}</p>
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
                >{{ label }}</AppButton
              >
            </div>
          </article>
          <div class="statement-actions">
            <p v-if="error" class="error" role="alert">{{ error }}</p>
            <p v-if="saved" class="save-message" role="status">{{ saved }}</p>
            <template v-if="editable"
              ><AppButton
                :to="`/cases/${id}/consult`"
                variant="ghost"
                icon="back"
                >더 이야기하기</AppButton
              ><AppButton
                variant="secondary"
                size="lg"
                :loading="busy"
                :disabled="!hasContent"
                @click="save"
                >임시 저장</AppButton
              ><AppButton
                size="lg"
                :disabled="busy || !hasContent"
                trailing="arrow"
                @click="reviewStatement"
                >진술서 제출하기</AppButton
              ></template
            ><AppButton
              v-else
              :to="`/cases/${id}/room`"
              size="lg"
              trailing="arrow"
              >사건 대기실로</AppButton
            >
          </div>
        </div>
        <AppDialog
          v-model="confirmOpen"
          :title="
            data.opponentAgreed
              ? '상대가 배심원 투표를 선택했어요. 동의하시나요?'
              : '누가 판단하면 좋을까요?'
          "
          confirm-label="확인하고 제출"
          :busy="busy"
          :disabled="openToJury === null"
          @confirm="confirmStatement"
          ><fieldset class="jury-choice">
            <legend class="sr-only">재판 공개 여부</legend>
            <label
              v-for="[open, label, hint] in juryChoices"
              :key="label"
              :class="{ selected: openToJury === open }"
              ><input
                v-model="openToJury"
                type="radio"
                name="open-to-jury"
                :value="open"
                :aria-label="label"
              /><span
                ><b>{{ label }}</b
                ><small>{{ hint }}</small></span
              ></label
            >
          </fieldset>
          <p class="small muted">
            공개되면 별명과 진술서, 변론, 판결이 보여요. 상담 대화는 보이지
            않아요. 제출한 진술서는 고칠 수 없어요.
          </p></AppDialog
        ></template
      ></AsyncState
    ></PageLayout
  >
</template>
<style scoped>
.statement {
  width: min(820px, 100%);
  margin-inline: auto;
}
.statement-heading {
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  gap: 20px;
  padding: 18px 40px 0;
  border-radius: 24px 24px 0 0;
  color: #fff;
  background: linear-gradient(#24493a 82%, #14291f 82%);
}
.statement-heading > div {
  align-self: center;
  padding-bottom: 14px;
}
.statement-heading p {
  color: #d5e3db;
}
.statement-heading .character {
  flex: none;
  width: 132px;
}
.statement-paper {
  padding: 14px 40px 32px;
  border-radius: 0 0 24px 24px;
  background: #fff;
  box-shadow: 0 0 0 1px var(--line);
}
.statement-item {
  padding: 18px 0;
}
.statement-item > header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 10px;
}
.statement-item h3 {
  padding: 3px 13px;
  border-radius: 999px;
  background: var(--tint);
  color: var(--brown);
  font-size: 0.95rem;
}
.remove-item {
  display: grid;
  place-items: center;
  width: 34px;
  height: 34px;
  border: 0;
  border-radius: 50%;
  background: none;
  color: var(--muted);
}
.remove-item:hover {
  background: var(--surface);
}
.statement-item .textarea {
  min-height: 84px;
  font-size: 1.08rem;
  field-sizing: content;
}
.statement-item > p {
  font-size: 1.08rem;
}
.add-items {
  margin-top: 16px;
}
.jury-choice {
  display: grid;
  gap: 10px;
  margin: 0 0 14px;
  padding: 0;
  border: 0;
}
.jury-choice label {
  display: flex;
  align-items: center;
  gap: 14px;
  padding: 14px 18px;
  border: 2px solid var(--line);
  border-radius: var(--radius);
  cursor: pointer;
}
.jury-choice label:focus-within,
.jury-choice .selected {
  border-color: var(--brown);
}
.jury-choice .selected {
  background: var(--tint);
}
.jury-choice input {
  flex: none;
  width: 20px;
  height: 20px;
  accent-color: var(--brown);
}
.jury-choice :is(b, small) {
  display: block;
}
.jury-choice b {
  font-size: 1.08rem;
}
.jury-choice small {
  color: var(--muted);
}
.statement-actions {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  flex-wrap: wrap;
  gap: 12px;
  margin-top: 22px;
}
.statement-actions .ghost {
  margin-right: auto;
}
.statement-actions .error,
.save-message {
  width: 100%;
}
.save-message {
  color: var(--green);
  font-weight: 600;
  text-align: right;
}
@media (max-width: 640px) {
  .statement-heading {
    padding: 14px 18px 0;
    border-radius: 20px 20px 0 0;
  }
  .statement-heading .character {
    width: 92px;
  }
  .statement-paper {
    padding: 10px 18px 24px;
  }
  .statement-actions .btn {
    width: 100%;
  }
  .statement-actions .btn.primary {
    order: -1;
  }
}
</style>
