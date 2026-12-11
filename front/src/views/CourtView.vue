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
import CaseVersus from "@/components/CaseVersus.vue";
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
const vote = ref({ choice: "", opinion: "" }),
  instruction = ref(""),
  clock = ref(Date.now());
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
const submitVote = () =>
  act(
    () => http.post(`/cases/${id}/votes`, vote.value),
    "의견을 제출했습니다. 배심원의 선택은 선고 후 공개됩니다.",
  );
const nextRound = () =>
  act(
    () => http.post(`/cases/${id}/arguments/next`),
    "다음 변론을 준비합니다. 준비되면 기록이 갱신됩니다.",
  );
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
onMounted(async () => {
  await load();
  timer = setInterval(() => {
    clock.value = Date.now();
    if (
      !document.hidden &&
      !busy.value &&
      !["SENTENCED", "CLOSED"].includes(c.value?.status)
    )
      load();
  }, 10000);
});
onBeforeUnmount(() => clearInterval(timer));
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
        <header class="court-intro enter">
          <div class="court-meta">
            <span class="eyebrow">THE COURTROOM</span
            ><StatusBadge :status="c.status" /><span class="court-case-no">{{
              c.caseNo
            }}</span>
          </div>
          <h1>{{ c.title }}</h1>
          <p class="court-summary pre">{{ c.summary }}</p>
          <p v-if="c.relation" class="court-caption">
            당사자 관계 · {{ c.relation }}
          </p>
          <div class="court-caption">
            <span>{{ c.category }} · 접수 {{ formatDate(c.createdAt) }}</span
            ><span v-if="c.caseNo?.startsWith('예시')"
              >화면 미리보기용 가상 사건 · 변론과 판단은 예시입니다.</span
            ><span v-else-if="c.type === 'PUBLIC'"
              >뉴스를 바탕으로 구성한 모의재판</span
            ><span v-else>당사자가 접수한 모의재판</span>
          </div>
          <CaseVersus
            :plaintiff="c.type === 'PUBLIC' ? '입장 A' : c.plaintiffNickname"
            :defendant="
              c.type === 'PUBLIC'
                ? '입장 B'
                : c.defendantNickname ||
                  (statementOf('D')?.publicDefender
                    ? 'AI 대리 진술'
                    : '응답 대기')
            "
          />
          <div class="court-stepper"><TrialStepper :status="c.status" /></div>
        </header>
        <div v-reveal="1" class="court-toolbar">
          <span
            ><AppIcon name="eye" :size="16" />{{
              isParty ? "내 사건의 재판 기록" : "재판을 방청하고 있습니다"
            }}</span
          >
          <div class="row">
            <AppButton
              v-if="canEdit"
              :to="`/cases/${id}/edit`"
              variant="secondary"
              size="sm"
              >사건 수정</AppButton
            >
            <AppButton
              v-if="data.verdicts?.length"
              :to="`/cases/${id}/verdict`"
              size="sm"
              icon="document"
              >판결문 보기</AppButton
            ><AppButton
              v-if="isParty && ['FILED', 'CONSULTING'].includes(c.status)"
              :to="`/cases/${id}/consult`"
              size="sm"
              >상담실로</AppButton
            ><AppButton
              v-if="auth.loggedIn && !isParty"
              variant="ghost"
              size="sm"
              @click="reportOpen = true"
              >신고</AppButton
            >
          </div>
        </div>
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
              <div
                v-if="isParty && c.status === 'ARGUING'"
                class="party-actions"
              >
                <label class="field"
                  ><span>담당 변호사에게 보충 의견 전달</span
                  ><textarea
                    v-model="instruction"
                    class="textarea"
                    maxlength="200"
                    rows="2"
                    :disabled="instructionUsed || busy"
                    :placeholder="
                      instructionUsed
                        ? '이 사건의 보충 의견을 이미 전달했습니다.'
                        : '추가로 강조하고 싶은 내용을 적어주세요. (사건당 1회)'
                    "
                  />
                </label>
                <div class="between">
                  <AppButton
                    variant="secondary"
                    size="sm"
                    :disabled="busy || instructionUsed || !instruction.trim()"
                    @click="instruct"
                    >의견 전달</AppButton
                  ><AppButton
                    size="sm"
                    :loading="busy"
                    trailing="arrow"
                    @click="nextRound"
                    >다음 변론 진행</AppButton
                  >
                </div>
              </div>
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
            <section v-reveal="1" class="jury-card">
              <p class="eyebrow">YOUR PERSPECTIVE</p>
              <h2>배심원의 판단</h2>
              <p class="jury-description">
                양측의 이야기를 읽고<br />당신의 생각을 남겨주세요.
              </p>
              <p v-if="c.status === 'DELIBERATING'" class="vote-deadline">
                마감 {{ formatDate(c.voteDeadline, true) }}
              </p>
              <div v-if="data.myVote" class="my-vote">
                <AppIcon name="check" :size="22" /><span>제출한 의견</span
                ><strong>{{ rulingLabel(data.myVote.choice) }}</strong>
                <p>{{ data.myVote.opinion }}</p>
              </div>
              <form
                v-else-if="data.canVote && !voteClosed"
                class="vote-form"
                @submit.prevent="submitVote"
              >
                <fieldset>
                  <legend class="sr-only">배심원 판단 선택</legend>
                  <label
                    v-for="(label, key) in {
                      P: '원고 승',
                      D: '피고 승',
                      SETTLE: '화해 권고',
                    }"
                    :key="key"
                    :class="['vote-choice', { selected: vote.choice === key }]"
                    ><input
                      v-model="vote.choice"
                      type="radio"
                      name="verdict-choice"
                      :value="key"
                      required /><span>{{ label }}</span
                    ><AppIcon
                      v-if="vote.choice === key"
                      name="check"
                      :size="16"
                  /></label>
                </fieldset>
                <label class="field"
                  ><span>판단 이유</span
                  ><textarea
                    v-model="vote.opinion"
                    class="textarea"
                    rows="3"
                    maxlength="100"
                    placeholder="그렇게 생각한 이유를 남겨주세요."
                    required
                  /></label
                ><AppButton
                  type="submit"
                  class="block"
                  :disabled="!vote.choice || !vote.opinion.trim()"
                  :loading="busy"
                  >배심원 의견 제출</AppButton
                >
                <p class="jury-footnote">
                  다른 배심원의 선택은 선고 후 공개됩니다.
                </p>
              </form>
              <div v-else class="jury-wait">
                <AppIcon name="clock" :size="21" />
                <p>
                  {{
                    c.status === "SENTENCED"
                      ? "배심원 투표가 종료되었습니다."
                      : voteClosed
                        ? "의견 수렴을 마치고 판결을 기다립니다."
                        : isParty
                          ? "당사자는 배심원 투표에 참여할 수 없습니다."
                          : "변론이 끝나면 배심원 투표가 열립니다."
                  }}
                </p>
                <AppButton
                  v-if="
                    c.status === 'DELIBERATING' && !auth.loggedIn && !voteClosed
                  "
                  class="block"
                  variant="secondary"
                  size="sm"
                  @click="login"
                  >로그인하고 참여하기</AppButton
                >
              </div>
            </section>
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
.court-intro {
  background:
    linear-gradient(90deg, #20342bf2, #20342bd9),
    url("/images/courtroom-hero.png") center 45% / cover;
  color: #fafbf5;
  border-radius: 7px;
  padding: 32px 40px;
}
.court-meta {
  display: flex;
  align-items: center;
  gap: 18px;
}
.court-meta .eyebrow {
  color: #c7cbb5;
}
.court-case-no {
  margin-left: auto;
  color: #c2c9b9;
  font-size: 0.72rem;
}
.court-intro h1 {
  font-family: var(--serif);
  font-size: 2rem;
  font-weight: 700;
  margin: 27px 0 17px;
  letter-spacing: -0.04em;
}
.court-summary {
  font-size: 1.05rem;
  color: #e0e4d8;
  max-width: 800px;
  line-height: 1.85;
}
.court-caption {
  display: flex;
  gap: 20px;
  font-size: 0.7rem;
  color: #b8c1b0;
  margin-top: 24px;
}
.court-stepper {
  margin-top: 26px;
  padding: 24px 18px 0;
  border-top: 1px solid #ffffff26;
}
.court-stepper :deep(.label) {
  color: #c5cdbd;
}
.court-stepper :deep(.now .label) {
  color: white;
}
.court-toolbar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 16px;
  padding: 20px 4px;
  color: var(--muted);
  font-size: 0.9rem;
}
.court-toolbar > span {
  display: flex;
  align-items: center;
  gap: 9px;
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
.party-actions {
  background: var(--paper);
  border-radius: 4px;
  padding: 20px;
  display: grid;
  gap: 14px;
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
.jury-card {
  background: var(--metal-surface);
  border: 1px solid var(--metal-line);
  border-radius: 6px;
  padding: 27px 24px;
}
.jury-card .eyebrow {
  font-size: 0.58rem;
  color: var(--muted);
}
.jury-card h2 {
  font-family: var(--serif);
  font-size: 1.35rem;
  margin: 13px 0;
}
.jury-description {
  font-size: 0.8rem;
  color: var(--muted);
  line-height: 1.8;
}
.vote-deadline {
  font-size: 0.68rem;
  color: var(--muted);
  margin-top: 15px;
}
.vote-form {
  margin-top: 23px;
  display: grid;
  gap: 15px;
}
.vote-form fieldset {
  border: 0;
  padding: 0;
  margin: 0;
  display: grid;
  gap: 8px;
}
.vote-choice {
  display: flex;
  align-items: center;
  gap: 10px;
  background: #ffffffa8;
  border: 1px solid var(--metal-line);
  border-radius: 4px;
  padding: 12px;
  font-size: 0.84rem;
  cursor: pointer;
}
.vote-choice.selected {
  background: #fff;
  border-color: var(--green);
}
.vote-choice svg {
  margin-left: auto;
}
.vote-choice input {
  accent-color: var(--green);
}
.jury-footnote {
  font-size: 0.65rem;
  color: var(--muted);
  text-align: center;
}
.jury-wait {
  display: grid;
  gap: 13px;
  padding-top: 26px;
  margin-top: 24px;
  border-top: 1px solid var(--metal-line);
  font-size: 0.8rem;
  color: var(--muted);
}
.my-vote {
  display: grid;
  gap: 8px;
  padding: 23px 0 0;
  font-size: 0.78rem;
}
.my-vote strong {
  font-size: 1.3rem;
  font-family: var(--serif);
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
  .court-grid {
    grid-template-columns: 1fr;
  }
  .court-intro {
    padding: 25px 21px;
  }
  .court-intro h1 {
    font-size: 1.55rem;
  }
  .court-meta {
    gap: 10px;
    flex-wrap: wrap;
  }
  .court-meta .eyebrow {
    width: 100%;
  }
  .court-case-no {
    margin-left: 0;
  }
  .court-caption {
    flex-direction: column;
    gap: 5px;
  }
  .court-stepper {
    padding-inline: 0;
  }
  .court-toolbar {
    align-items: flex-start;
  }
  .court-toolbar > span {
    padding-top: 8px;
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
