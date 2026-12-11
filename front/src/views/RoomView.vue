<script setup>
import { computed, onMounted, onBeforeUnmount, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import http from "@/api/http";
import { SIDE, formatDate } from "@/utils/format";
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import StatusBadge from "@/components/StatusBadge.vue";
import CaseNavigation from "@/components/CaseNavigation.vue";
import TrialStepper from "@/components/TrialStepper.vue";
import AccessReceipt from "@/components/AccessReceipt.vue";
import CounselBasis from "@/components/CounselBasis.vue";
const router = useRouter();
const id = useRoute().params.id,
  data = ref(null),
  loading = ref(true),
  error = ref(""),
  copyMessage = ref("");
let timer,
  pending = false;
const c = computed(() => data.value?.case),
  mine = computed(() =>
    data.value?.statements?.find((s) => s.side === data.value.mySide),
  ),
  preparing = computed(() => ["FILED", "CONSULTING"].includes(c.value?.status));
const inviteUrl = computed(() =>
  c.value?.inviteCode ? `${location.origin}/invite/${c.value.inviteCode}` : "",
);
async function load() {
  if (pending) return;
  pending = true;
  error.value = "";
  try {
    data.value = await http.get(`/cases/${id}`);
    if (data.value.case.type === "CONSULT") {
      await router.replace(`/consultations/${id}`);
      return;
    }
    if (!data.value.mySide)
      error.value = "이 대기실은 사건 당사자만 이용할 수 있습니다.";
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
    pending = false;
  }
}
async function copy() {
  try {
    await navigator.clipboard.writeText(inviteUrl.value);
    copyMessage.value = "초대 링크를 복사했습니다.";
  } catch {
    copyMessage.value =
      "자동 복사가 되지 않았습니다. 아래 링크를 선택해 복사해주세요.";
  }
}
onMounted(() => {
  load();
  timer = setInterval(() => {
    if (!document.hidden && preparing.value) load();
  }, 10000);
});
onBeforeUnmount(() => clearInterval(timer));
</script>
<template>
  <PageLayout
    ><AsyncState :loading="loading" :error="error" retry @retry="load"
      ><template v-if="c && data.mySide"
        ><CaseNavigation
          :id="id"
          :status="c.status"
          @changed="load"
        /><PageHeading
          eyebrow="CASE LOBBY"
          :title="c.title"
          :description="`${c.caseNo} · ${c.category}`"
          ><AppButton
            v-if="
              data.mySide === 'P' &&
              preparing &&
              !data.statements?.some((s) => s.confirmed)
            "
            :to="`/cases/${id}/edit`"
            variant="secondary"
            size="sm"
            >사건 수정</AppButton
          ><StatusBadge :status="c.status"
        /></PageHeading>
        <AccessReceipt :case-id="id" />
        <div v-reveal class="lobby-banner">
          <div>
            <p class="eyebrow">AI COUNSEL</p>
            <h2>
              {{
                preparing
                  ? "AI 변호사와 변론을 준비하세요."
                  : c.status === "CLOSED"
                    ? "합의로 재판을 종료했습니다."
                    : c.status === "SENTENCED"
                      ? "재판이 마무리되었습니다."
                      : "재판이 진행되고 있습니다."
              }}
            </h2>
            <p>
              {{
                preparing
                  ? "AI 변호사가 사건의 쟁점을 정리하고 진술서 작성을 돕습니다."
                  : "지금까지의 변론과 현재 진행 상황을 확인하세요."
              }}
            </p>
            <AppButton
              v-if="preparing"
              :to="`/cases/${id}/${mine?.confirmed ? 'statement' : 'consult'}`"
              variant="metal"
              trailing="arrow"
              >{{
                mine?.confirmed ? "제출한 진술서 보기" : "AI 변호사 선임하기"
              }}</AppButton><AppButton
              v-else
              :to="
                c.status === 'SENTENCED'
                  ? `/cases/${id}/verdict`
                  : `/cases/${id}`
              "
              variant="metal"
              trailing="arrow"
              >{{
                c.status === "SENTENCED"
                  ? "판결문 보기"
                  : c.status === "CLOSED"
                    ? "재판 기록 보기"
                    : "법정 입장하기"
              }}</AppButton
            >
          </div>
        </div>
        <CounselBasis v-if="preparing" class="lobby-basis" />
        <div v-reveal="1" class="card lobby-progress">
          <TrialStepper :status="c.status" />
        </div>
        <div class="grid grid-2 section">
          <section v-reveal class="card participant-card">
            <div class="section-heading">
              <h2>참여 현황</h2>
              <span class="muted small">자동 업데이트</span>
            </div>
            <div v-for="side in ['P', 'D']" :key="side" class="participant">
              <span
                :class="['participant-icon', side === 'P' ? 'bg-p' : 'bg-d']"
                ><AppIcon name="user" :size="20"
              /></span>
              <div>
                <span class="muted small"
                  >{{ SIDE[side]
                  }}<span v-if="data.mySide === side"> · 나</span></span
                >
                <h3>
                  {{
                    side === "P"
                      ? c.plaintiffNickname
                      : c.defendantNickname || "상대방을 기다리고 있습니다"
                  }}
                </h3>
              </div>
              <span class="badge">{{
                data.statements?.find((s) => s.side === side)?.confirmed
                  ? "제출 완료"
                  : side === "D" && !c.defendantId
                    ? "초대 대기"
                    : "준비 중"
              }}</span>
            </div>
            <p v-if="c.status !== 'CLOSED'" class="room-help">
              양측의 준비가 끝나면 변론이 시작됩니다. 각자의 상담 기록은
              상대방에게 공개되지 않습니다.
            </p>
          </section>
          <section
            v-if="inviteUrl && preparing && !c.defendantId"
            v-reveal="1"
            class="card"
          >
            <div class="section-heading">
              <h2>상대방 초대</h2>
              <AppIcon name="people" :size="22" />
            </div>
            <p class="muted small">
              초대 링크를 전달해주세요. 상대방도 자신의 AI 변호사와 변론을
              준비합니다.
            </p>
            <label class="invite-field"
              ><span class="sr-only">초대 링크</span
              ><input
                :value="inviteUrl"
                readonly
                class="input"
                @focus="$event.target.select()" /></label
            ><AppButton
              variant="secondary"
              icon="copy"
              class="block"
              @click="copy"
              >초대 링크 복사</AppButton
            >
            <p v-if="copyMessage" class="copy-message" role="status">
              {{ copyMessage }}
            </p>
            <p v-if="c.responseDeadline" class="room-help">
              응답 기한 {{ formatDate(c.responseDeadline, true) }}<br />현재
              운영 규칙에 따라 기한이 지나면 AI 대리 변론이 진행될 수 있습니다.
            </p>
          </section>
          <section v-else class="card">
            <div class="section-heading">
              <h2>나의 준비</h2>
              <AppIcon name="document" :size="22" />
            </div>
            <p class="muted small">
              상담을 바탕으로 정리한 진술서를 확인하고, 본인의 입장이 정확하게
              담겼는지 검토해주세요.
            </p>
            <AppButton
              :to="`/cases/${id}/statement`"
              variant="secondary"
              trailing="arrow"
              class="statement-link"
              >진술서 확인하기</AppButton
            >
          </section>
        </div></template
      ></AsyncState
    ></PageLayout
  >
</template>
<style scoped>
.lobby-banner {
  position: relative;
  background:
    linear-gradient(90deg, #102e22f2, #173c2cd4 42%, #182b2080),
    url("/images/courtroom-hero.png") center 47% / cover;
  color: white;
  border: 1px solid #546e5c;
  border-radius: var(--radius);
  box-shadow:
    inset 0 1px 0 #dce7df45,
    0 8px 24px #142b2310;
  padding: 40px;
  overflow: hidden;
}
.lobby-banner > div {
  position: relative;
}
.lobby-banner .eyebrow {
  color: #c5d3ca;
  font-size: 0.6rem;
}
.lobby-banner h2 {
  font-family: var(--serif);
  font-size: 1.8rem;
  font-weight: 700;
  color: #e3ebe5;
  background: linear-gradient(130deg, #f9fcfa 10%, #c1d1c6 60%, #ecf3ee);
  -webkit-background-clip: text;
  background-clip: text;
  -webkit-text-fill-color: transparent;
}
.lobby-banner p:not(.eyebrow) {
  font-size: 1rem;
  color: #d0dbd3;
  margin: 12px 0 24px;
}
.lobby-basis {
  grid-template-columns: max-content 1fr;
  align-items: center;
  gap: 12px;
  margin: 16px 0 28px;
}
.lobby-progress {
  margin-top: 20px;
  padding: 26px;
  background: var(--metal-grain), var(--metal-surface);
  border-color: var(--metal-line);
  box-shadow: var(--metal-inset);
}
.participant {
  display: flex;
  align-items: center;
  gap: 13px;
  padding: 18px 0;
  border-bottom: 1px solid var(--line);
}
.participant > div {
  flex: 1;
}
.participant-icon {
  width: 42px;
  height: 42px;
  display: grid;
  place-items: center;
  border-radius: 50%;
  color: var(--ink-2);
}
.participant h3 {
  font-size: 1.05rem;
  font-weight: 700;
}
.participant .small {
  font-size: 0.9rem;
}
.room-help {
  margin-top: 21px;
  color: var(--muted);
  font-size: 0.95rem;
  line-height: 1.9;
}
.invite-field {
  display: block;
  margin: 24px 0 12px;
}
.invite-field input {
  font-size: 0.95rem;
  color: var(--ink-2);
}
.copy-message {
  color: var(--green);
  font-size: 0.9rem;
  margin-top: 9px;
}
.statement-link {
  margin-top: 24px;
}
@media (max-width: 640px) {
  .lobby-banner {
    padding: 28px 23px;
  }
  .lobby-banner h2 {
    font-size: 1.4rem;
  }
  .lobby-progress {
    padding: 22px 12px;
  }
  .lobby-basis {
    grid-template-columns: 1fr;
    gap: 8px;
  }
  .participant .badge {
    font-size: 0.8rem;
  }
  .section {
    gap: 18px;
  }
}
</style>
