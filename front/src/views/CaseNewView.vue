<script setup>
import { computed, nextTick, onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import { useAuthStore } from "@/stores/auth";
import { useCasesStore } from "@/stores/cases";
import { CATEGORIES } from "@/utils/format";
import PageLayout from "@/layouts/PageLayout.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import PinField from "@/components/PinField.vue";
import CategoryMark from "@/components/CategoryMark.vue";
import AskScene from "@/components/court/AskScene.vue";
const props = defineProps({ consultationOnly: Boolean });
const cases = useCasesStore(),
  auth = useAuthStore(),
  route = useRoute(),
  router = useRouter();
const editId = computed(() => route.params.id || null);
const initializing = ref(!!editId.value),
  busy = ref(false),
  error = ref("");
const form = ref({ title: "", category: "", summary: "", relation: "" }),
  pin = ref(""),
  confirmation = ref("");

/** 한 화면에 질문 하나. 수정할 때는 모든 항목을 한 번에 보여줍니다. */
const step = ref(1),
  STEPS = 4,
  formEl = ref(null);
const titleLabel = computed(() =>
    props.consultationOnly ? "상담 제목" : "사건 제목",
  ),
  summaryLabel = computed(() =>
    props.consultationOnly ? "어떤 도움이 필요한가요?" : "무슨 일이 있었나요?",
  );
const question = computed(() => {
  if (editId.value)
    return {
      title: "어디를 고칠까요?",
      hint: "진술서를 내기 전까지 고칠 수 있어요.",
    };
  return [
    {
      title: props.consultationOnly
        ? "어떤 일로 오셨어요?"
        : "무엇 때문에 다퉜나요?",
    },
    { title: summaryLabel.value, hint: "실명 대신 별명으로 적어주세요." },
    {
      title: props.consultationOnly
        ? "상담 이름을 지어주세요"
        : "사건 이름을 지어주세요",
      hint: "나중에 다시 찾을 때 쓰여요.",
    },
    {
      title: "비밀번호 4자리를 정해주세요",
      hint: "다음에 이어서 들어올 때 필요해요.",
    },
  ][step.value - 1];
});
const shows = (n) => !!editId.value || step.value === n;
const done = computed(() => [
  !!form.value.category,
  !!form.value.summary.trim(),
  !!form.value.title.trim(),
  !!editId.value ||
    (/^[0-9]{4}$/.test(pin.value) && pin.value === confirmation.value),
]);
const last = computed(() => !!editId.value || step.value === STEPS);
const ready = computed(() =>
  last.value
    ? !initializing.value && done.value.every(Boolean)
    : done.value[step.value - 1],
);
onMounted(async () => {
  if (!editId.value) return;
  try {
    const { case: c } = await cases.fetchCase(editId.value);
    form.value = {
      title: c.title,
      category: c.category,
      summary: c.summary,
      relation: c.relation || "",
    };
  } catch (e) {
    error.value = e.message;
  } finally {
    initializing.value = false;
  }
});
async function move(n) {
  step.value = n;
  error.value = "";
  await nextTick();
  formEl.value?.querySelector("textarea, input")?.focus();
}
function choose(category) {
  form.value.category = category;
  if (!editId.value) move(2);
}
function next() {
  if (busy.value || !ready.value) return;
  if (last.value) submit();
  else move(step.value + 1);
}
async function submit() {
  busy.value = true;
  error.value = "";
  try {
    if (editId.value) {
      await cases.update(editId.value, form.value);
      await router.replace(`/cases/${editId.value}/room`);
      return;
    }
    const create = props.consultationOnly
      ? auth.createConsultation
      : auth.createCase;
    const result = await create({
      pin: pin.value,
      ...form.value,
      title: form.value.title.trim(),
      summary: form.value.summary.trim(),
    });
    pin.value = "";
    confirmation.value = "";
    router.replace(
      props.consultationOnly
        ? `/consultations/${result.case.caseId}`
        : `/cases/${result.case.caseId}/room`,
    );
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
</script>
<template>
  <PageLayout>
    <AskScene
      :role="consultationOnly ? 'P' : 'J'"
      :title="question.title"
      :hint="question.hint"
      :step="step"
      :steps="editId ? 0 : STEPS"
    >
      <form ref="formEl" class="intake" @submit.prevent="next">
        <div
          v-if="shows(1)"
          class="categories"
          role="group"
          :aria-label="consultationOnly ? '상담 분야' : '사건 분야'"
        >
          <button
            v-for="c in CATEGORIES"
            :key="c"
            type="button"
            :class="{ active: form.category === c }"
            :aria-pressed="form.category === c"
            @click="choose(c)"
          >
            <CategoryMark :name="c" />{{ c }}
          </button>
        </div>
        <label v-if="shows(2)" class="field"
          ><span :class="{ 'sr-only': !editId }">{{ summaryLabel }}</span
          ><textarea
            v-model="form.summary"
            :aria-label="summaryLabel"
            class="textarea"
            rows="5"
            maxlength="200"
            :placeholder="
              consultationOnly
                ? '예) 중고로 산 노트북이 하루 만에 고장 났는데 환불받을 수 있을까요?'
                : '예) 룸메이트가 제 우산을 빌려 가더니 세 달째 돌려주지 않아요.'
            "
            required
          /><span class="count">{{ form.summary.length }} / 200</span></label
        >
        <template v-if="shows(3)"
          ><label class="field"
            ><span>{{ titleLabel }}</span
            ><input
              v-model="form.title"
              :aria-label="titleLabel"
              class="input"
              maxlength="40"
              :placeholder="
                consultationOnly
                  ? '예) 고장 난 중고 노트북 환불'
                  : '예) 돌아오지 않는 우산'
              "
              required /></label
          ><label v-if="!consultationOnly" class="field"
            ><span>상대와의 관계 (선택)</span
            ><input
              v-model="form.relation"
              class="input"
              maxlength="20"
              placeholder="예) 룸메이트" /></label
        ></template>
        <div v-if="!editId && step === 4" class="pins">
          <PinField v-model="pin" />
          <PinField v-model="confirmation" label="비밀번호 확인" />
        </div>
        <p
          v-if="confirmation.length === 4 && pin !== confirmation"
          class="error"
        >
          비밀번호가 일치하지 않습니다.
        </p>
        <p v-if="error" class="error" role="alert">{{ error }}</p>
        <div v-if="editId || step > 1" class="moves">
          <AppButton
            v-if="editId"
            :to="`/cases/${editId}/room`"
            variant="ghost"
            size="lg"
            >취소</AppButton
          ><AppButton
            v-else
            variant="ghost"
            size="lg"
            icon="back"
            @click="move(step - 1)"
            >이전</AppButton
          ><AppButton
            type="submit"
            size="lg"
            :loading="busy"
            :disabled="!ready"
            trailing="arrow"
            >{{
              editId
                ? "수정 내용 저장"
                : !last
                  ? "다음"
                  : consultationOnly
                    ? "비공개 상담 시작하기"
                    : "사건 접수하기"
            }}</AppButton
          >
        </div>
      </form>
    </AskScene>
    <p v-if="!editId" class="assure">
      <AppIcon name="lock" :size="17" />{{
        consultationOnly
          ? "나와 AI 변호사만 보는 상담이에요."
          : "변호사와 나눈 이야기는 상대에게 보이지 않아요."
      }}
    </p>
  </PageLayout>
</template>
<style scoped>
.intake {
  display: grid;
  gap: 24px;
}
.categories {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 12px;
}
.categories button {
  display: grid;
  justify-items: center;
  gap: 10px;
  padding: 20px 6px 14px;
  border: 2px solid transparent;
  border-radius: 18px;
  background: var(--surface);
  font-size: 1.05rem;
  font-weight: 700;
  transition:
    background 0.2s,
    translate 0.2s var(--ease);
}
.categories .category-mark {
  width: 50px;
  --mark: #e0c48d;
  --mark-2: #b8965c;
}
.categories button:hover {
  background: var(--tint);
  translate: 0 -3px;
}
.categories button.active {
  border-color: var(--brown);
  background: var(--tint);
}
.intake .textarea {
  font-size: 1.1rem;
}
.count {
  margin: 6px 0 0 !important;
  text-align: right;
  color: var(--muted);
  font-size: 0.85rem !important;
  font-weight: 500 !important;
}
.pins {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 18px;
}
.moves {
  display: flex;
  justify-content: space-between;
  gap: 12px;
}
.moves .btn.primary {
  min-width: 190px;
}
.assure {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
  margin-top: 20px;
  color: var(--muted);
  font-size: 0.92rem;
}
@media (max-width: 640px) {
  .categories {
    grid-template-columns: repeat(2, 1fr);
  }
  .categories button {
    grid-template-columns: 40px auto;
    justify-content: center;
    align-items: center;
    padding: 14px 6px;
  }
  .categories .category-mark {
    width: 38px;
  }
  .moves .btn {
    padding-inline: 14px;
  }
  .moves .btn.primary {
    flex: 1;
    min-width: 0;
  }
}
</style>
