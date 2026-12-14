<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import http from "@/api/http";
import { useAuthStore } from "@/stores/auth";
import PageLayout from "@/layouts/PageLayout.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import ReportDialog from "@/components/ReportDialog.vue";
import StatusBadge from "@/components/StatusBadge.vue";
import TrialStepper from "@/components/TrialStepper.vue";
import CaseNavigation from "@/components/CaseNavigation.vue";
import CommentSection from "@/components/CommentSection.vue";
import InviteLink from "@/components/InviteLink.vue";
import { useCasesStore } from "@/stores/cases";
const cases = useCasesStore();
import CourtStage from "@/components/court/CourtStage.vue";
import JuryVote from "@/components/court/JuryVote.vue";
import { ROUND, SIDE, formatDate, rulingLabel } from "@/utils/format";
const route = useRoute(),
  router = useRouter(),
  auth = useAuthStore(),
  id = route.params.id;
const data = ref(null),
  votes = ref([]),
  loading = ref(true),
  error = ref(""),
  notice = ref(""),
  busy = ref(false),
  reportOpen = ref(false);
const requestedRound = ref(0),
  requestedAt = ref(0),
  instruction = ref(""),
  clock = ref(Date.now());
const openedAt = Date.now();
let timer,
  fetching = false;
const c = computed(() => data.value?.case);
const canEdit = computed(
  () =>
    (data.value?.mySide === "P" || auth.isAdmin) &&
    ["FILED", "CONSULTING"].includes(c.value?.status) &&
    !data.value?.statements?.some((s) => s.confirmed),
);
const showInvite = computed(
  () =>
    data.value?.mySide === "P" &&
    ["FILED", "CONSULTING"].includes(c.value?.status) &&
    !c.value?.defendantId &&
    !!c.value?.inviteCode,
);
const isParty = computed(() => !!data.value?.mySide);
const voteClosed = computed(
  () =>
    c.value?.voteDeadline &&
    new Date(c.value.voteDeadline).getTime() <= clock.value,
);
const instructionUsed = computed(
  () =>
    data.value?.myInstructionUsed ||
    data.value?.arguments?.some(
      (a) => a.side === data.value.mySide && a.instruction,
    ),
);
const rounds = computed(() =>
  [1, 2, 3].map((round) => ({
    round,
    name: ROUND[round],
    P: data.value?.arguments?.find((a) => a.round === round && a.side === "P"),
    D: data.value?.arguments?.find((a) => a.round === round && a.side === "D"),
  })),
);
/** 다음 변론을 요청하면 서버가 시작하기 전이라도 바로 '준비 중'으로 보여줍니다. */
const stageTrial = computed(() => ({
  ...data.value,
  case: {
    ...c.value,
    currentRound: Math.max(c.value.currentRound || 0, requestedRound.value),
  },
}));
const roundReady = computed(() => {
  const round = stageTrial.value.case.currentRound;
  return (
    !!round && !!rounds.value[round - 1]?.P && !!rounds.value[round - 1]?.D
  );
});
/** 오래 멈춰 있으면(서버 재시작 등) 다시 요청할 수 있게 합니다. */
const stalled = computed(
  () =>
    !roundReady.value && clock.value - (requestedAt.value || openedAt) > 60000,
);
const partyName = (side) => {
  if (c.value.type === "PUBLIC") return side === "P" ? "입장 A" : "입장 B";
  const name = (
    (side === "P" ? c.value.plaintiffNickname : c.value.defendantNickname) || ""
  ).replace(/^(원고|피고)-[0-9a-f]{8}$/, "비회원");
  return (
    name || (statementOf(side)?.publicDefender ? "AI 대리 진술" : "응답 대기")
  );
};
const goJury = () =>
  document.getElementById("jury")?.scrollIntoView({ block: "center" });
const statementOf = (side) =>
  data.value?.statements?.find((s) => s.side === side);
async function load() {
  if (fetching) return;
  fetching = true;
  try {
    const [detail, opinions] = await Promise.all([
      cases.fetchCase(id),
      http.get(`/cases/${id}/votes`),
    ]);
    data.value = detail;
    if (detail.case.type === "CONSULT") {
      await router.replace(`/consultations/${id}`);
      return;
    }
    votes.value = opinions;
    if (detail.case.status === "SENTENCED" && route.query.stay !== "1")
      router.replace(`/cases/${id}/verdict`);
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
    fetching = false;
  }
}
async function retry() {
  error.value = "";
  loading.value = true;
  await load();
}
async function act(fn, message) {
  if (busy.value) return;
  busy.value = true;
  error.value = "";
  notice.value = "";
  try {
    await fn();
    notice.value = message;
    await load();
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
const submitVote = (vote) =>
  act(
    () => http.post(`/cases/${id}/votes`, vote),
    "의견을 제출했습니다. 배심원의 선택은 선고 후 공개됩니다.",
  );
const nextRound = () =>
  act(async () => {
    const res = await http.post(`/cases/${id}/arguments/next`);
    requestedRound.value = res?.round || 0;
    requestedAt.value = Date.now();
  }, "");
const instruct = () =>
  act(async () => {
    await http.post(`/cases/${id}/arguments/instruction`, {
      instruction: instruction.value,
    });
    instruction.value = "";
  }, "담당 변호사에게 보충 의견을 전달했습니다.");
const login = () =>
  router.push({ name: "login", query: { redirect: route.fullPath } });
async function react(up) {
  if (!auth.loggedIn) return login();
  await act(async () => {
    const next = data.value.myReaction === up ? null : up;
    const res = await http.post(`/cases/${id}/like`, { up: next });
    data.value.myReaction = next;
    c.value.upCount = res.up;
    c.value.downCount = res.down;
  }, "의견을 반영했습니다.");
}
async function likeVote(v, up) {
  if (!auth.loggedIn) return login();
  await act(
    () => http.post(`/votes/${v.voteId}/like`, { up }),
    "배심원 의견에 반응을 남겼습니다.",
  );
}
/** 변론이나 판결이 만들어지는 동안은 자주, 그 밖에는 느긋하게 확인합니다. */
function schedule() {
  const live =
    c.value?.status === "JUDGING" ||
    (c.value?.status === "ARGUING" && !roundReady.value);
  timer = setTimeout(
    async () => {
      clock.value = Date.now();
      if (
        !document.hidden &&
        !busy.value &&
        !["SENTENCED", "CLOSED"].includes(c.value?.status)
      )
        await load();
      if (!gone) schedule();
    },
    live ? 3000 : 10000,
  );
}
let gone = false;
onMounted(async () => {
  await load();
  if (!gone) schedule();
});
onBeforeUnmount(() => {
  gone = true;
  clearTimeout(timer);
});
</script>
<template>
  <PageLayout wide
    ><AsyncState
      :loading="loading"
      :error="!data ? error : ''"
      retry
      @retry="retry"
      ><template v-if="c">
        <CaseNavigation v-if="isParty" :id="id" :status="c.status" />
        <header class="trial-head enter">
          <div class="trial-title">
            <div class="trial-meta">
              <StatusBadge :status="c.status" /><span>{{ c.caseNo }}</span
              ><span>{{ c.category }}</span
              ><span v-if="c.relation">{{ c.relation }} 사이</span>
            </div>
            <h1>{{ c.title }}</h1>
            <p class="pre">{{ c.summary }}</p>
            <small>{{
              c.caseNo?.startsWith("예시")
                ? "화면 미리보기용 가상 사건 · 변론과 판단은 예시입니다."
                : c.type === "PUBLIC"
                  ? "뉴스를 바탕으로 구성한 모의재판"
                  : "당사자가 접수한 모의재판"
            }}</small>
          </div>
          <div class="trial-tools">
            <AppButton
              v-if="canEdit"
              :to="`/cases/${id}/edit`"
              variant="secondary"
              size="sm"
              >사건 수정</AppButton
            ><AppButton
              v-if="isParty && ['FILED', 'CONSULTING'].includes(c.status)"
              :to="`/cases/${id}/consult`"
              size="sm"
              >상담실로</AppButton
            ><AppButton
              v-if="data.verdicts?.length"
              :to="`/cases/${id}/verdict`"
              size="sm"
              icon="document"
              >판결문 보기</AppButton
            ><AppButton
              v-if="auth.loggedIn && !isParty"
              variant="ghost"
              size="sm"
              @click="reportOpen = true"
              >신고</AppButton
            >
          </div>
          <div class="trial-steps"><TrialStepper :status="c.status" /></div>
        </header>
        <section
          v-if="showInvite"
          v-reveal
          class="card"
          style="margin-bottom: 24px"
        >
          <h2>상대방 초대</h2>
          <p class="muted" style="margin: 10px 0">
            초대 링크를 전달하면 상대방도 자신의 AI 변호사와 준비할 수 있습니다.
          </p>
          <InviteLink :code="c.inviteCode" />
        </section>
        <p v-if="notice" class="info-box" role="status">{{ notice }}</p>
        <p v-if="error" class="error" role="alert">{{ error }}</p>
        <CourtStage
          :trial="stageTrial"
          :plaintiff="partyName('P')"
          :defendant="partyName('D')"
          :lean="!isParty"
          ><template #now
            ><AppButton
              v-if="isParty && c.status === 'ARGUING' && roundReady"
              :loading="busy"
              trailing="arrow"
              @click="nextRound"
              >다음 변론 진행</AppButton
            ><AppButton
              v-else-if="isParty && c.status === 'ARGUING' && stalled"
              variant="secondary"
              :loading="busy"
              icon="refresh"
              @click="nextRound"
              >다시 요청하기</AppButton
            ><AppButton
              v-else-if="
                c.status === 'DELIBERATING' &&
                !isParty &&
                !data.myVote &&
                !voteClosed
              "
              trailing="arrow"
              @click="goJury"
              >배심원석으로 가기</AppButton
            ><AppButton
              v-else-if="data.verdicts?.length"
              :to="`/cases/${id}/verdict`"
              trailing="arrow"
              >판결 보러 가기</AppButton
            ></template
          ></CourtStage
        >
        <section
          v-if="isParty && c.status === 'ARGUING' && c.currentRound < 3"
          class="whisper"
        >
          <div>
            <h2>변호사에게 귓속말</h2>
            <p>
              {{
                instructionUsed
                  ? "보충 의견을 전달했습니다. 다음 변론에 반영됩니다."
                  : "다음 변론에서 꼭 짚어줬으면 하는 점을 한 번 전할 수 있어요."
              }}
            </p>
          </div>
          <form v-if="!instructionUsed" @submit.prevent="instruct">
            <textarea
              v-model="instruction"
              class="textarea"
              maxlength="200"
              rows="2"
              aria-label="담당 변호사에게 보충 의견 전달"
              :disabled="busy"
              placeholder="예: 미리 여러 번 부탁했다는 점을 강조해 주세요."
            /><AppButton
              type="submit"
              variant="secondary"
              :disabled="busy || !instruction.trim()"
              >의견 전달</AppButton
            >
          </form>
        </section>
        <JuryVote
          class="trial-jury"
          :trial="data"
          :closed="!!voteClosed"
          :logged-in="auth.loggedIn"
          :busy="busy"
          :now="clock"
          @submit="submitVote"
          @login="login"
        />
        <div class="court-grid">
          <div class="court-records">
            <section class="record-section">
              <header v-reveal class="record-section-head">
                <span>01</span>
                <div>
                  <h2>양측의 진술</h2>
                  <p>각자가 확인하고 제출한 입장입니다.</p>
                </div>
              </header>
              <div class="statement-columns">
                <article
                  v-for="side in ['P', 'D']"
                  :key="side"
                  v-reveal="{ from: side === 'P' ? 'left' : 'right', index: 1 }"
                  :class="['side-record', `side-${side}`]"
                >
                  <div class="side-record-heading">
                    <span class="side-initial">{{
                      SIDE[side].slice(0, 1)
                    }}</span>
                    <div>
                      <h3>{{ SIDE[side] }} 측</h3>
                      <p>
                        {{
                          c.type === "PUBLIC"
                            ? side === "P"
                              ? "입장 A"
                              : "입장 B"
                            : (side === "P"
                                ? c.plaintiffNickname
                                : c.defendantNickname) || "응답 대기"
                        }}
                      </p>
                    </div>
                    <span
                      v-if="statementOf(side)?.publicDefender"
                      class="badge outline"
                      >AI 대리 진술</span
                    >
                  </div>
                  <ol
                    v-if="statementOf(side)?.confirmed"
                    class="statement-lines"
                  >
                    <li v-for="(line, i) in statementOf(side).lines" :key="i">
                      {{ line }}
                    </li>
                  </ol>
                  <p v-else class="record-pending">
                    진술서를 준비하고 있습니다.
                  </p>
                </article>
              </div>
            </section>
            <section class="record-section">
              <header v-reveal class="record-section-head">
                <span>02</span>
                <div>
                  <h2>변론 기록</h2>
                  <p>양측 AI 변호사의 주장과 반박을 차례로 살펴보세요.</p>
                </div>
                <span class="round-count">{{ c.currentRound || 0 }} / 3</span>
              </header>
              <article
                v-for="round in rounds"
                :key="round.round"
                v-reveal
                :class="['argument-round', { pending: !(round.P || round.D) }]"
              >
                <header>
                  <span>{{ String(round.round).padStart(2, "0") }}</span>
                  <h3>{{ round.name }}</h3>
                  <span v-if="!(round.P || round.D)" class="badge outline"
                    >진행 전</span
                  >
                </header>
                <div v-if="round.P || round.D" class="statement-columns">
                  <div
                    v-for="side in ['P', 'D']"
                    :key="side"
                    class="argument-body"
                  >
                    <h4>{{ SIDE[side] }} 측 AI 변호사</h4>
                    <template v-if="round[side]"
                      ><ul>
                        <li
                          v-for="(line, i) in (round[side].summary || '')
                            .split('\n')
                            .filter(Boolean)"
                          :key="i"
                        >
                          {{ line }}
                        </li>
                      </ul>
                      <details>
                        <summary>변론 전문 읽기</summary>
                        <p class="pre">{{ round[side].content }}</p>
                      </details>
                      <span v-if="round[side].instruction" class="badge outline"
                        >보충 의견 반영</span
                      ></template
                    >
                    <p v-else class="record-pending">
                      변론을 준비하고 있습니다.
                    </p>
                  </div>
                </div>
                <p v-else class="record-pending">
                  앞선 절차가 완료되면 변론이 기록됩니다.
                </p>
              </article>
            </section>
            <div class="record-reactions">
              <span>이 사건에 관심이 있나요?</span
              ><AppButton
                variant="secondary"
                size="sm"
                :disabled="busy"
                :aria-pressed="data.myReaction === true"
                @click="react(true)"
                >관심 있어요 {{ c.upCount || 0 }}</AppButton
              ><AppButton
                variant="ghost"
                size="sm"
                :disabled="busy"
                :aria-pressed="data.myReaction === false"
                @click="react(false)"
                >관심 없어요 {{ c.downCount || 0 }}</AppButton
              >
            </div>
          </div>
          <aside class="court-aside">
            <section v-reveal class="opinions-panel">
              <h3>
                배심원 의견 <span>{{ votes.length }}</span>
              </h3>
              <p v-if="!votes.length" class="muted small">
                아직 등록된 의견이 없습니다.
              </p>
              <article v-for="v in votes" :key="v.voteId" class="jury-opinion">
                <p>{{ v.opinion }}</p>
                <div>
                  <span>{{ v.nickname }}</span><span
                    v-if="v.choice"
                    class="badge outline"
                    >{{ rulingLabel(v.choice) }}</span
                  >
                </div>
                <div class="opinion-reactions">
                  <button
                    :disabled="busy || auth.member?.memberId === v.memberId"
                    @click="likeVote(v, true)"
                  >
                    공감 {{ v.likeCount || 0 }}</button
                  ><button
                    :disabled="busy || auth.member?.memberId === v.memberId"
                    @click="likeVote(v, false)"
                  >
                    다른 생각 {{ v.dislikeCount || 0 }}
                  </button>
                </div>
              </article>
            </section>
          </aside>
        </div>
        <section class="card section">
          <CommentSection
            target-type="CASE"
            :target-id="id"
            title="방청석 이야기"
          />
        </section>
        <ReportDialog
          v-model="reportOpen"
          target-type="CASE"
          :target-id="id"
          @submitted="notice = '신고가 접수되었습니다.'"
        /> </template></AsyncState
  ></PageLayout>
</template>
<style scoped>
.trial-head {
  display: grid;
  grid-template-columns: minmax(0, 1fr) auto;
  gap: 6px 24px;
  align-items: start;
  margin-bottom: 20px;
}
.trial-meta {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px 14px;
  color: var(--muted);
  font-size: 0.9rem;
}
.trial-head h1 {
  font-size: clamp(1.6rem, 3.2vw, 2.15rem);
  font-weight: 750;
  letter-spacing: -0.04em;
  line-height: 1.35;
  margin: 10px 0 6px;
}
.trial-title > p {
  color: var(--ink-2);
  max-width: 820px;
}
.trial-title > small {
  color: var(--muted);
  font-size: 0.82rem;
}
.trial-tools {
  display: flex;
  flex-wrap: wrap;
  justify-content: flex-end;
  gap: 8px;
}
.trial-steps {
  grid-column: 1 / -1;
  padding-top: 18px;
}
.trial-jury,
.whisper {
  margin: 22px 0;
}
.whisper {
  display: grid;
  grid-template-columns: 1fr 1.3fr;
  gap: 24px;
  align-items: center;
  padding: 22px 32px;
  background: var(--gold-soft);
  border-radius: var(--radius);
}
.whisper h2 {
  font-size: 1.15rem;
  font-weight: 700;
}
.whisper p {
  color: var(--ink-2);
  font-size: 0.95rem;
}
.whisper form {
  display: grid;
  grid-template-columns: 1fr auto;
  gap: 10px;
  align-items: center;
}
.court-grid {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 310px;
  gap: 28px;
  align-items: start;
}
.court-records {
  min-width: 0;
}
.record-section {
  background: #fff;
  border: 1px solid var(--line);
  border-radius: 6px;
  margin-bottom: 24px;
  padding: 28px;
}
.record-section-head {
  display: flex;
  align-items: center;
  gap: 17px;
  margin-bottom: 24px;
}
.record-section-head > span:first-child {
  color: var(--muted);
  font-family: var(--serif);
  font-size: 1.4rem;
}
.record-section-head h2 {
  font-size: 1.3rem;
  font-weight: 700;
  font-family: var(--serif);
}
.record-section-head p {
  font-size: 0.92rem;
  color: var(--muted);
  margin-top: 5px;
}
.round-count {
  margin-left: auto;
  font-size: 0.7rem;
  color: var(--muted);
}
.statement-columns {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 26px;
}
.side-record-heading {
  display: flex;
  align-items: center;
  gap: 10px;
  padding-bottom: 15px;
  border-bottom: 1px solid var(--line);
}
.side-initial {
  background: var(--metal-surface);
  color: var(--green);
  width: 34px;
  height: 34px;
  display: grid;
  place-items: center;
  border-radius: 50%;
  font-family: var(--serif);
}
.side-D .side-initial {
  background: var(--metal-surface);
  color: var(--ink-2);
}
.side-record-heading h3 {
  font-size: 1rem;
  font-weight: 700;
}
.side-record-heading p {
  font-size: 0.85rem;
  color: var(--muted);
  margin-top: 2px;
}
.side-record-heading .badge {
  font-size: 0.78rem;
  margin-left: auto;
}
.statement-lines {
  padding-left: 18px;
  font-size: 1rem;
  line-height: 1.9;
}
.statement-lines li + li {
  margin-top: 8px;
}
.record-pending {
  font-size: 0.95rem;
  color: var(--muted);
  padding: 20px 0;
}
.argument-round {
  padding: 24px 0;
  border-top: 1px solid var(--line);
}
.argument-round > header {
  display: flex;
  align-items: center;
  gap: 13px;
  margin-bottom: 18px;
}
.argument-round > header > span:first-child {
  color: var(--green);
  font-size: 0.75rem;
}
.argument-round > header h3 {
  font-size: 1.1rem;
  font-weight: 700;
}
.argument-round > header .badge {
  margin-left: auto;
}
.argument-round.pending {
  padding-bottom: 4px;
}
.argument-round.pending h3 {
  color: var(--muted);
}
.argument-body h4 {
  font-size: 0.95rem;
  font-weight: 650;
  color: var(--green);
}
.argument-body ul {
  padding-left: 17px;
  font-size: 1rem;
  line-height: 1.9;
}
.argument-body details {
  font-size: 0.95rem;
  line-height: 1.9;
  color: var(--ink-2);
}
.argument-body summary {
  cursor: pointer;
  color: var(--muted);
  margin-bottom: 8px;
}
.record-reactions {
  display: flex;
  align-items: center;
  gap: 8px;
  flex-wrap: wrap;
  font-size: 0.75rem;
  color: var(--muted);
}
.record-reactions > span {
  margin-right: auto;
}
.opinions-panel {
  padding: 26px 5px;
}
.opinions-panel h3 {
  font-size: 0.9rem;
  margin-bottom: 20px;
}
.opinions-panel h3 span {
  color: var(--muted);
  font-size: 0.72rem;
  margin-left: 5px;
}
.jury-opinion {
  padding: 17px 0;
  border-bottom: 1px solid var(--line);
  font-size: 0.8rem;
}
.jury-opinion > div {
  display: flex;
  justify-content: space-between;
  gap: 10px;
  font-size: 0.68rem;
  color: var(--muted);
  margin-top: 9px;
}
.opinion-reactions {
  justify-content: flex-start !important;
}
.opinion-reactions button {
  font-size: 0.66rem;
  color: var(--muted);
  border: 0;
  background: none;
  padding: 4px 0;
}
.opinion-reactions button:disabled {
  opacity: 0.5;
}
@media (max-width: 1000px) {
  .court-grid {
    grid-template-columns: minmax(0, 1fr) 280px;
    gap: 20px;
  }
  .record-section {
    padding: 22px;
  }
  .statement-columns {
    grid-template-columns: 1fr;
    gap: 20px;
  }
}
@media (max-width: 760px) {
  .trial-head,
  .whisper {
    grid-template-columns: 1fr;
  }
  .trial-tools {
    justify-content: flex-start;
  }
  .whisper {
    gap: 12px;
    padding: 20px 18px;
  }
  .court-grid {
    grid-template-columns: 1fr;
  }
  .court-aside {
    display: grid;
    grid-template-columns: 1fr;
  }
  .record-reactions > span {
    width: 100%;
    margin-bottom: 4px;
  }
}
</style>
