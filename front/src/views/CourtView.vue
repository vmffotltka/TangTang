<script setup>
import {
  computed,
  nextTick,
  onBeforeUnmount,
  onMounted,
  ref,
  watch,
} from "vue";
import { useRoute, useRouter } from "vue-router";
import http from "@/api/http";
import { useAuthStore } from "@/stores/auth";
import PageLayout from "@/layouts/PageLayout.vue";
import AppDialog from "@/components/ui/AppDialog.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import ReportDialog from "@/components/ReportDialog.vue";
import StatusBadge from "@/components/StatusBadge.vue";
import CaseNavigation from "@/components/CaseNavigation.vue";
import CommentSection from "@/components/CommentSection.vue";
import { useCasesStore } from "@/stores/cases";
const cases = useCasesStore();
import CourtStage from "@/components/court/CourtStage.vue";
import JuryVote from "@/components/court/JuryVote.vue";
import JuryConsent from "@/components/court/JuryConsent.vue";
import HuddlePanel from "@/components/court/HuddlePanel.vue";
import LawList from "@/components/LawList.vue";
import { plainText } from "@/utils/trialScript";
import { ROUND, SIDE, personName, rulingLabel } from "@/utils/format";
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
  clock = ref(Date.now());
const closing = ref(false),
  lastMinute = ref(false);
const seconds = computed(() =>
  Math.ceil((new Date(c.value?.voteDeadline).getTime() - clock.value) / 1000),
);
const guestEntry = computed(
  () =>
    !auth.loggedIn &&
    c.value?.type === "PUBLIC" &&
    c.value.status === "DELIBERATING" &&
    !!c.value.voteDeadline &&
    !voteClosed.value,
);
const guestComment = computed(
  () =>
    !auth.loggedIn &&
    c.value?.type === "PUBLIC" &&
    !c.value.blinded &&
    !["CLOSED", "DELETED"].includes(c.value.status),
);
const urgent = computed(
  () =>
    c.value?.status === "DELIBERATING" &&
    !isParty.value &&
    (data.value.canVote || guestEntry.value) &&
    !data.value.myVote &&
    seconds.value > 0 &&
    seconds.value <= 60,
);
const openedAt = Date.now();
let timer,
  revision = 0,
  entered = false;
const c = computed(() => data.value?.case);
const isParty = computed(() => !!data.value?.mySide);
const voteClosed = computed(
  () =>
    c.value?.voteDeadline &&
    new Date(c.value.voteDeadline).getTime() <= clock.value,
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
  if (c.value.type === "PUBLIC" && !c.value.plaintiffNickname)
    return side === "P" ? "입장 A" : "입장 B";
  const name = personName(
    side === "P" ? c.value.plaintiffNickname : c.value.defendantNickname,
  );
  return (
    name || (statementOf(side)?.publicDefender ? "AI 대리 진술" : "응답 대기")
  );
};
/** 법정 아래에는 한 번에 하나만 보여줍니다. 배심원을 받는 중이면 배심원석부터 엽니다. */
const picked = ref("");
const replay = route.query.stay === "1";
const juryOpened = ref(!replay);
const tab = computed(
  () => picked.value || (c.value.status === "DELIBERATING" ? "jury" : "record"),
);
watch(
  () => data.value && tab.value,
  async (value) => {
    if (value !== "jury" || juryOpened.value) return;
    juryOpened.value = true;
    const current = revision;
    try {
      const rows = await http.get(`/cases/${id}/votes`);
      if (!gone && current === revision) votes.value = rows;
    } catch (e) {
      if (!gone && current === revision) error.value = e.message;
    }
  },
);
async function goJury() {
  picked.value = "jury";
  await nextTick();
  document.getElementById("jury")?.scrollIntoView({ block: "center" });
}
/** 진술서 줄 앞의 [주장1] 같은 기록용 표시는 화면에서 뺍니다. */
const plain = (line) => line.replace(/^\[[^\]]{1,6}\d*\]\s*/, "");
const statementOf = (side) =>
  data.value?.statements?.find((s) => s.side === side);
async function load() {
  const current = ++revision;
  try {
    const [detail, opinions] = await Promise.all([
      cases.fetchCase(id),
      juryOpened.value ? http.get(`/cases/${id}/votes`) : [],
    ]);
    if (current !== revision || gone) return;
    if (data.value?.case.status === "DELIBERATING" && !picked.value)
      picked.value = "jury";
    data.value = detail;
    clock.value = Date.now();
    if (detail.case.type === "CONSULT") {
      await router.replace(`/consultations/${id}`);
      return;
    }
    votes.value = opinions;
    // 법정에 있는 동안 선고되면 보던 장면을 끊지 않고 판결 버튼으로 안내합니다.
    if (
      !entered &&
      detail.case.status === "SENTENCED" &&
      route.query.stay !== "1"
    )
      router.replace(`/cases/${id}/verdict`);
    entered = true;
  } catch (e) {
    if (current === revision) error.value = e.message;
  } finally {
    if (current === revision) loading.value = false;
  }
}
async function juryChanged(jury) {
  data.value.jury = jury;
  await load();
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
async function enterAsGuest() {
  if (!guestComment.value || busy.value) return;
  let joined = false;
  await act(async () => {
    joined = await auth.joinPublicCase(id);
  }, "");
  return joined && !gone;
}
async function joinJury() {
  if (await enterAsGuest()) await goJury();
}
async function submitVote(vote) {
  if (!auth.loggedIn && !(await enterAsGuest())) return;
  if (gone || voteClosed.value || !data.value?.canVote || data.value.myVote)
    return;
  await act(
    () => http.post(`/cases/${id}/votes`, vote),
    "의견을 제출했습니다. 배심원의 선택은 선고 후 공개됩니다.",
  );
}
async function closeVote() {
  await act(
    async () => {
      const result = await http.post(`/cases/${id}/votes/close`, null, {
        params: { lastMinute: lastMinute.value },
      });
      c.value.voteDeadline = result.voteDeadline;
      clock.value = Date.now();
    },
    lastMinute.value ? "1분 뒤에 투표를 마감합니다." : "투표를 마감했습니다.",
  );
  closing.value = false;
}
const nextRound = () =>
  act(async () => {
    const res = await http.post(`/cases/${id}/arguments/next`);
    requestedRound.value = res?.round || 0;
    requestedAt.value = Date.now();
  }, "");
/** 작전 회의가 끝나 다음 변론이 시작되면 바로 '준비 중'으로 보여줍니다. */
async function huddled(started) {
  if (started) {
    requestedRound.value = (c.value.currentRound || 0) + 1;
    requestedAt.value = Date.now();
  }
  await load();
}
/** 변론에서 실제로 쓴 법령 · 판례 (재판 기록 아래 근거 목록) */
const groundsOf = (a) =>
  (a?.grounds || []).map((g) => ({
    ref: g.ref,
    title:
      g.type === "COURT"
        ? `유사 판례 · ${g.title}`
        : g.type === "CASE"
          ? `탕탕 모의재판 · ${g.title}`
          : g.title,
    url: g.url,
    content: g.plain || g.text,
  }));
async function readyToReact() {
  if (auth.loggedIn) return true;
  if (guestComment.value) return enterAsGuest();
  await router.push({ name: "login", query: { redirect: route.fullPath } });
  return false;
}
async function react(up) {
  if (!(await readyToReact())) return;
  await act(async () => {
    const next = data.value.myReaction === up ? null : up;
    const res = await http.post(`/cases/${id}/like`, { up: next });
    data.value.myReaction = next;
    c.value.upCount = res.up;
    c.value.downCount = res.down;
  }, "의견을 반영했습니다.");
}
async function likeVote(v, up) {
  if (!(await readyToReact())) return;
  await act(
    () => http.post(`/votes/${v.voteId}/like`, { up }),
    "배심원 의견에 반응을 남겼습니다.",
  );
}
// 투표 중에는 진술서와 변론을 다시 가져오거나 조회 수를 올리지 않습니다 (당사자 화면도 같음).
async function refresh() {
  if (c.value?.status !== "DELIBERATING") return load();
  const current = revision;
  try {
    const state = await http.get(`/cases/${id}/jury-state`);
    if (current !== revision || gone || busy.value) return;
    if (state.status !== c.value.status) return load();
    const mine = state.opinions.find(
      (v) => v.memberId === auth.member?.memberId && v.choice,
    );
    if (!!mine !== !!data.value.myVote) return load();
    c.value.voteDeadline = state.voteDeadline;
    c.value.upCount = state.upCount;
    c.value.downCount = state.downCount;
    votes.value = state.opinions;
  } catch {
    if (current === revision && !gone && !busy.value) await load();
  }
}
/** 변론이나 판결이 만들어지는 동안은 자주, 그 밖에는 느긋하게 확인합니다. */
function schedule() {
  if (["SENTENCED", "CLOSED"].includes(c.value?.status)) return;
  const live =
    c.value?.status === "JUDGING" ||
    c.value?.status === "DELIBERATING" || // 투표 중에는 들어오는 표를 바로 보여줍니다
    (c.value?.status === "ARGUING" && !roundReady.value);
  timer = setTimeout(
    async () => {
      clock.value = Date.now();
      if (
        !document.hidden &&
        !busy.value &&
        !["SENTENCED", "CLOSED"].includes(c.value?.status)
      )
        await refresh();
      if (!gone) schedule();
    },
    live ? 3000 : 10000,
  );
}
let gone = false,
  tick;
onMounted(async () => {
  tick = setInterval(() => {
    if (!document.hidden && c.value?.status === "DELIBERATING")
      clock.value = Date.now();
  }, 1000);
  await load();
  if (!gone) schedule();
});
onBeforeUnmount(() => {
  gone = true;
  clearInterval(tick);
  clearTimeout(timer);
});
</script>
<template>
  <PageLayout
    ><AsyncState
      :loading="loading"
      :error="!data ? error : ''"
      retry
      @retry="retry"
      ><template v-if="c">
        <CaseNavigation v-if="isParty" :id="id" :status="c.status" />
        <header class="trial-head enter">
          <h1>{{ c.title }}</h1>
          <StatusBadge :status="c.status" />
          <span v-if="c.caseNo?.startsWith('예시')" class="badge"
            >예시 재판</span
          >
        </header>
        <p v-if="notice" class="info-box" role="status">{{ notice }}</p>
        <p v-if="error" class="error" role="alert">{{ error }}</p>
        <CourtStage
          :trial="stageTrial"
          :plaintiff="partyName('P')"
          :defendant="partyName('D')"
          :lean="!isParty"
          :party="isParty"
          :urgent="
            isParty && data.huddle && !data.huddle.ready
              ? '작전 회의로 바로 가기'
              : ''
          "
          ><template #now
            ><HuddlePanel
              v-if="isParty && data.huddle"
              :id="id"
              :key="data.huddle.round"
              :side="data.mySide"
              :huddle="data.huddle"
              @started="huddled"
            /><AppButton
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
              :loading="busy"
              @click="guestEntry ? joinJury() : goJury()"
              >{{
                guestEntry ? "로그인 없이 배심원 참여" : "배심원석으로 가기"
              }}</AppButton
            ><AppButton
              v-else-if="isParty && ['FILED', 'CONSULTING'].includes(c.status)"
              :to="`/cases/${id}/room`"
              trailing="arrow"
              >준비하러 가기</AppButton
            ><AppButton
              v-else-if="data.verdicts?.length"
              :to="`/cases/${id}/verdict`"
              trailing="arrow"
              >판결 보러 가기</AppButton
            ></template
          ></CourtStage
        >

        <button v-if="urgent" class="vote-alert" @click="goJury">
          투표하기 · {{ seconds }}초 남음
        </button>
        <div class="tabs court-tabs">
          <button
            v-for="[key, label] in [
              ['jury', '배심원석'],
              ['record', '재판 기록'],
            ]"
            :key="key"
            :class="{ active: tab === key }"
            :aria-pressed="tab === key"
            @click="picked = key"
          >
            {{ label }}
          </button>
        </div>

        <div v-if="juryOpened" v-show="tab === 'jury'">
          <JuryConsent
            v-if="data.jury && c.status !== 'CLOSED'"
            :id="id"
            :jury="data.jury"
            :status="c.status"
            @changed="juryChanged"
          />
          <div class="jury-layout">
            <JuryVote
              v-if="!data.jury || data.jury.published || votes.length"
              :trial="data"
              :closed="!!voteClosed"
              :logged-in="auth.loggedIn"
              :busy="busy"
              :now="clock"
              :seconds="seconds"
              :urgent="urgent"
              :count="Math.max(votes.length, c.voteCount || 0)"
              @close="
                lastMinute = $event;
                closing = true;
              "
              @submit="submitVote"
              :nickname="!isParty && auth.isGuest ? auth.member?.nickname : ''"
              :guest-entry="guestEntry"
            />
            <div class="card">
              <CommentSection
                target-type="CASE"
                :target-id="id"
                title="배심원의 이야기"
                discussion
                :guest-entry="guestComment"
                :joining="busy"
                :join-guest="enterAsGuest"
                :opinions="votes"
                :public-stream="c.type === 'PUBLIC' && !c.blinded"
                :live="
                  tab === 'jury' && !['CLOSED', 'SENTENCED'].includes(c.status)
                "
              >
                <template #opinion="{ vote: v }">
                  <span class="badge outline">배심원 의견</span>
                  <span v-if="v.choice" class="badge outline">{{
                    rulingLabel(v.choice)
                  }}</span>
                </template>
                <template #reactions="{ vote: v }">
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
                </template>
              </CommentSection>
              <div class="reactions">
                <AppButton
                  variant="secondary"
                  size="sm"
                  :disabled="busy"
                  :aria-pressed="data.myReaction === true"
                  @click="react(true)"
                  >흥미로워요 {{ c.upCount || 0 }}</AppButton
                ><AppButton
                  variant="secondary"
                  size="sm"
                  :disabled="busy"
                  :aria-pressed="data.myReaction === false"
                  @click="react(false)"
                  >별로예요 {{ c.downCount || 0 }}</AppButton
                ><AppButton
                  v-if="auth.loggedIn && !isParty"
                  variant="ghost"
                  size="sm"
                  @click="reportOpen = true"
                  >신고</AppButton
                >
              </div>
            </div>
          </div>
          <AppDialog
            v-model="closing"
            :title="
              lastMinute ? '1분 뒤에 마감할까요?' : '지금 투표를 마감할까요?'
            "
            confirm-label="마감 확정"
            :busy="busy"
            @confirm="closeVote"
          >
            재판은 계속 공개됩니다. 마감 시점까지 들어온 표로 판결하며 다시
            투표를 열 수 없습니다.
          </AppDialog>
        </div>

        <div v-if="tab === 'record'" class="records">
          <p class="case-summary pre">{{ c.summary }}</p>
          <details class="fold" open>
            <summary><h2>양측의 진술</h2></summary>
            <div class="sides">
              <article v-for="side in ['P', 'D']" :key="side">
                <h3 :class="`side-tag ${side}`">
                  {{ SIDE[side] }} · {{ partyName(side) }}
                </h3>
                <ol v-if="statementOf(side)?.confirmed" class="statement-lines">
                  <li v-for="(line, i) in statementOf(side).lines" :key="i">
                    {{ plain(line) }}
                  </li>
                </ol>
                <p v-else class="muted">진술서를 준비하고 있어요.</p>
              </article>
            </div>
          </details>
          <template v-for="round in rounds" :key="round.round">
            <details v-if="round.P || round.D" class="fold">
              <summary>
                <h2>{{ round.round }}라운드 · {{ round.name }}</h2>
              </summary>
              <div class="sides">
                <article v-for="side in ['P', 'D']" :key="side">
                  <h3 :class="`side-tag ${side}`">
                    {{ SIDE[side] }} 측 AI 변호사
                  </h3>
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
                    <details class="full">
                      <summary>전문 읽기</summary>
                      <p class="pre">{{ plainText(round[side].content) }}</p>
                    </details>
                    <div v-if="round[side].grounds?.length" class="grounds">
                      <h4>이 변론의 근거</h4>
                      <LawList :laws="groundsOf(round[side])" />
                    </div>
                    <p v-if="round[side].instruction" class="my-plan">
                      내가 정한 작전: {{ round[side].instruction }}
                    </p></template
                  >
                  <p v-else class="muted">변론을 준비하고 있어요.</p>
                </article>
              </div>
            </details>
          </template>
        </div>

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
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 8px 12px;
  margin-bottom: 18px;
}
.trial-head h1 {
  margin-right: 4px;
  font-size: clamp(1.4rem, 2.6vw, 1.95rem);
}
.info-box,
.error {
  margin-bottom: 14px;
}
.grounds {
  margin-top: 14px;
}
.grounds h4 {
  margin-bottom: 8px;
  color: var(--gold);
  font-size: 0.85rem;
}
.my-plan {
  margin-top: 12px;
  color: var(--muted);
  font-size: 0.86rem;
  white-space: pre-line;
}
.court-tabs {
  margin: 28px auto 20px;
}
.vote-alert {
  position: fixed;
  right: 20px;
  bottom: 24px;
  z-index: 20;
  border: none;
  border-radius: 30px;
  padding: 12px 20px;
  color: white;
  background: #ae2026;
  font-weight: 700;
  box-shadow: 0 4px 16px #87182036;
}
.jury-layout > * {
  min-width: 0;
}
.jury-layout {
  display: grid;
  gap: 18px;
  grid-template-columns: minmax(0, 1fr);
}
.consent + .jury-layout {
  margin-top: 14px;
}
.opinion-reactions {
  display: flex;
  gap: 16px;
  padding-left: 42px;
  color: var(--muted);
  font-size: 0.85rem;
}
.opinion-reactions button {
  padding: 4px 0;
  border: 0;
  background: none;
  font-weight: 600;
}
.records {
  display: grid;
  gap: 12px;
}
.case-summary {
  margin-bottom: 8px;
  color: var(--ink-2);
  font-size: 1.05rem;
  text-align: center;
}
.fold h2 {
  font-size: 1.1rem;
}
.sides {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 18px;
}
.sides > article {
  padding: 20px 22px;
  border-radius: var(--radius);
  background: var(--surface);
}
.side-tag {
  display: inline-block;
  padding: 3px 13px;
  border-radius: 999px;
  background: var(--brown);
  color: #fff;
  font-size: 0.9rem;
}
.side-tag.D {
  background: #6c7a75;
}
.sides :is(ol, ul) {
  margin: 14px 0 0;
  padding-left: 20px;
}
.sides li + li {
  margin-top: 6px;
}
.full {
  margin-top: 12px;
  color: var(--ink-2);
}
.full summary {
  color: var(--brown);
  font-size: 0.92rem;
  font-weight: 700;
}
.reactions {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  margin-top: 18px;
}
.reactions [aria-pressed="true"] {
  background: var(--tint);
}
.reactions .ghost {
  margin-left: auto;
  color: var(--muted);
}
@media (max-width: 760px) {
  .sides {
    grid-template-columns: 1fr;
  }
  .court-tabs {
    width: 100%;
  }
  .court-tabs button {
    flex: 1;
    padding-inline: 6px;
  }
}
</style>
