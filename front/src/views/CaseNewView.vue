<script setup>
import { computed, onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import { useAuthStore } from "@/stores/auth";
import PinField from "@/components/PinField.vue";
const props = defineProps({ consultationOnly: Boolean });
import { useCasesStore } from "@/stores/cases";
const cases = useCasesStore(),
  route = useRoute();
const editId = computed(() => route.params.id || null);
const initializing = ref(!!editId.value);
const auth = useAuthStore();
const pin = ref(""),
  confirmation = ref("");
import { CATEGORIES } from "@/utils/format";
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
const router = useRouter(),
  form = ref({ title: "", category: "생활", summary: "", relation: "" }),
  busy = ref(false),
  error = ref("");
const valid = computed(
  () =>
    form.value.title.trim() &&
    form.value.summary.trim() &&
    !initializing.value &&
    (editId.value ||
      (/^[0-9]{4}$/.test(pin.value) && pin.value === confirmation.value)),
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
async function submit() {
  if (busy.value || !valid.value) return;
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
  <PageLayout
    ><RouterLink to="/my-cases" class="back-link"
      ><AppIcon name="back" :size="16" />내 사건</RouterLink
    ><PageHeading
      :title="
        editId
          ? '사건 정보 수정'
          : consultationOnly
            ? 'AI 변호사와 상담하기'
            : '새 재판 열기'
      "
      :description="
        editId
          ? '진술서 확정 전까지 수정할 수 있습니다. 사건번호와 초대 링크는 유지됩니다.'
          : consultationOnly
            ? '재판 없이, 나와 AI 변호사만의 비공개 상담을 시작하세요.'
            : '이메일 없이 사건을 접수하고, 담당 AI 변호사와 준비하세요.'
      "
    />
    <div class="intake-layout">
      <form v-reveal="1" class="card intake-form" @submit.prevent="submit">
        <div class="form-section-heading">
          <span>01</span>
          <h2>{{ consultationOnly ? "상담할 내용" : "사건의 시작" }}</h2>
          <span class="badge outline">필수 정보</span>
        </div>
        <label class="field"
          ><span>{{ consultationOnly ? "상담 제목" : "사건 제목" }}</span
          ><input
            v-model="form.title"
            :aria-label="consultationOnly ? '상담 제목' : '사건 제목'"
            class="input"
            maxlength="40"
            placeholder="예: 함께 산 가전제품, 이사할 때는 어떻게 나눌까요?"
            required
          />
          <div class="field-help">
            <span>이야기의 핵심이 드러나도록 짧게 적어주세요.</span
            ><span>{{ form.title.length }} / 40</span>
          </div></label
        >
        <fieldset class="category-field">
          <legend>{{ consultationOnly ? "상담 분야" : "사건 분야" }}</legend>
          <div class="row">
            <button
              v-for="c in CATEGORIES"
              :key="c"
              type="button"
              :class="['chip', { active: form.category === c }]"
              :aria-pressed="form.category === c"
              @click="form.category = c"
            >
              {{ c }}
            </button>
          </div>
        </fieldset>
        <label class="field"
          ><span>{{
            consultationOnly ? "어떤 도움이 필요한가요?" : "무슨 일이 있었나요?"
          }}</span
          ><textarea
            v-model="form.summary"
            :aria-label="
              consultationOnly
                ? '어떤 도움이 필요한가요?'
                : '무슨 일이 있었나요?'
            "
            class="textarea"
            rows="5"
            maxlength="200"
            placeholder="누구와 어떤 일로 의견이 달라졌는지 들려주세요."
            required
          />
          <div class="field-help">
            <span>실명이나 연락처 대신 별칭을 사용해주세요.</span
            ><span>{{ form.summary.length }} / 200</span>
          </div></label
        >
        <label v-if="!consultationOnly" class="field"
          ><span>상대와의 관계 <small>선택</small></span
          ><input
            v-model="form.relation"
            class="input"
            maxlength="20"
            placeholder="예: 룸메이트, 직장 동료"
        /></label>
        <div v-if="!editId" class="stack">
          <PinField v-model="pin" />
          <PinField v-model="confirmation" label="비밀번호 확인" />
          <p
            v-if="confirmation.length === 4 && pin !== confirmation"
            class="error"
          >
            비밀번호가 일치하지 않습니다.
          </p>
          <p class="small muted">
            접수 후 나만의 입장번호가 발급됩니다. 번호와 비밀번호를 따로
            보관해주세요.
          </p>
        </div>
        <p v-if="error" class="error" role="alert">{{ error }}</p>
        <div class="form-footer">
          <span
            ><AppIcon :name="consultationOnly ? 'lock' : 'info'" :size="15" />{{
              consultationOnly
                ? "상담 내용은 공개되지 않습니다."
                : "접수 후 상대방을 초대할 수 있습니다."
            }}</span
          ><AppButton
            type="submit"
            :loading="busy"
            :disabled="!valid"
            trailing="arrow"
            size="lg"
            >{{
              editId
                ? "수정 내용 저장"
                : consultationOnly
                  ? "비공개 상담 시작하기"
                  : "사건 접수하기"
            }}</AppButton
          >
        </div>
      </form>
      <aside class="intake-guide">
        <span class="guide-symbol"><AppIcon name="scale" :size="34" /></span>
        <h3>
          {{
            consultationOnly
              ? "필요할 때, 상담만 편하게"
              : "재판은 이렇게 진행됩니다"
          }}
        </h3>
        <ol v-if="consultationOnly">
          <li>
            <span>1</span>
            <div>
              <b>상황과 질문을 남기세요</b>
              <p>확인할 쟁점과 준비할 자료를 함께 정리합니다.</p>
            </div>
          </li>
          <li>
            <span>2</span>
            <div>
              <b>내 번호로 다시 이어가세요</b>
              <p>입장번호와 비밀번호 4자리로 대화를 다시 열 수 있습니다.</p>
            </div>
          </li>
          <li>
            <span>3</span>
            <div>
              <b>원할 때 상담을 마치세요</b>
              <p>상담이 끝나도 대화 기록은 남습니다.</p>
            </div>
          </li>
        </ol>
        <ol v-else>
          <li>
            <span>1</span>
            <div>
              <b>사건 접수와 초대</b>
              <p>재판방을 만들고 상대방에게 링크를 보내세요.</p>
            </div>
          </li>
          <li>
            <span>2</span>
            <div>
              <b>각자의 변호사와 준비</b>
              <p>상황을 설명하고 진술서를 확인합니다.</p>
            </div>
          </li>
          <li>
            <span>3</span>
            <div>
              <b>변론과 AI 판결</b>
              <p>양측의 입장을 듣고 판단을 확인합니다.</p>
            </div>
          </li>
        </ol>
        <div class="guide-note">
          <AppIcon name="lock" :size="17" />
          <p>개인 상담은 본인과 담당 AI 변호사의 공간입니다.</p>
        </div>
      </aside>
    </div></PageLayout
  >
</template>
<style scoped>
.intake-layout {
  display: grid;
  grid-template-columns: 1fr 300px;
  gap: 38px;
  align-items: start;
}
.intake-form {
  display: grid;
  gap: 29px;
  padding: 34px;
}
.form-section-heading {
  display: flex;
  align-items: center;
  gap: 12px;
  padding-bottom: 22px;
  border-bottom: 1px solid var(--line);
}
.form-section-heading > span:first-child {
  font-family: var(--serif);
  font-size: 1.1rem;
  color: var(--gold);
}
.form-section-heading h2 {
  font-size: 1.15rem;
  flex: 1;
}
.category-field {
  padding: 0;
  margin: 0;
  border: 0;
}
.category-field legend {
  font-size: 0.88rem;
  font-weight: 600;
  margin-bottom: 12px;
}
.form-footer {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 18px;
  border-top: 1px solid var(--line);
  padding-top: 22px;
}
.form-footer > span {
  display: flex;
  gap: 7px;
  align-items: center;
  color: var(--muted);
  font-size: 0.73rem;
}
.intake-guide {
  padding: 25px 0;
}
.guide-symbol {
  color: #96a48c;
}
.intake-guide h3 {
  font-family: var(--serif);
  font-size: 1.12rem;
  margin-top: 17px;
}
.intake-guide ol {
  list-style: none;
  display: grid;
  gap: 25px;
  padding: 0;
  margin: 28px 0;
}
.intake-guide li {
  display: flex;
  gap: 14px;
}
.intake-guide li > span {
  display: grid;
  place-items: center;
  width: 26px;
  height: 26px;
  flex: none;
  border: 1px solid #cdd6c4;
  border-radius: 50%;
  font-size: 0.7rem;
  color: #859378;
}
.intake-guide b {
  font-size: 0.83rem;
  font-weight: 550;
}
.intake-guide p {
  font-size: 0.78rem;
  color: var(--muted);
  line-height: 1.8;
  margin-top: 5px;
}
.guide-note {
  display: flex;
  gap: 9px;
  border-top: 1px solid var(--line);
  padding-top: 20px;
  color: var(--muted);
}
.guide-note p {
  margin: 0;
}
.guide-note svg {
  margin-top: 3px;
}
@media (max-width: 850px) {
  .intake-layout {
    grid-template-columns: 1fr;
    gap: 10px;
  }
  .intake-guide ol {
    grid-template-columns: repeat(3, 1fr);
  }
  .intake-guide > h3,
  .guide-symbol,
  .guide-note {
    display: none;
  }
}
@media (max-width: 640px) {
  .intake-form {
    padding: 22px;
    gap: 25px;
  }
  .form-footer {
    flex-direction: column;
  }
  .form-footer .btn {
    width: 100%;
  }
  .intake-guide ol {
    grid-template-columns: 1fr;
    gap: 18px;
  }
}
</style>
