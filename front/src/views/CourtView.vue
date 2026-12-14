<script setup>
import { computed, nextTick, onBeforeUnmount, onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import http from "@/api/http";
import { useAuthStore } from "@/stores/auth";
import PageLayout from "@/layouts/PageLayout.vue";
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
  instruction = ref(""),
  clock = ref(Date.now());
const openedAt = Date.now();
let timer,
  fetching = false,
  entered = false;
const c = computed(() => data.value?.case);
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
const tab = computed(
  () => picked.value || (c.value.status === "DELIBERATING" ? "jury" : "record"),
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
    // 법정에 있는 동안 선고되면 보던 장면을 끊지 않고 판결 버튼으로 안내합니다.
    if (
      !entered &&
      detail.case.status === "SENTENCED" &&
      route.query.stay !== "1"
    )
      router.replace(`/cases/${id}/verdict`);
    entered = true;
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
    fetching = false;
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
        <details
          v-if="isParty && c.status === 'ARGUING' && c.currentRound < 3"
          class="fold whisper"
        >
          <summary>
            {{
              instructionUsed
                ? "변호사가 귓속말을 들었어요. 다음 변론에 반영합니다."
                : "변호사에게 귓속말하기"
            }}
          </summary>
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
        </details>

        <div class="tabs court-tabs">
          <button
            v-for="[key, label] in [
              ['jury', '배심원석'],
              ['record', '재판 기록'],
              ['talk', '방청석'],
            ]"
            :key="key"
            :class="{ active: tab === key }"
            :aria-pressed="tab === key"
            @click="picked = key"
          >
            {{ label }}
          </button>
        </div>

        <div v-show="tab === 'jury'">
          <JuryConsent
            v-if="data.jury && c.status !== 'CLOSED'"
            :id="id"
            :jury="data.jury"
            :status="c.status"
            @changed="juryChanged"
          />
          <JuryVote
            v-if="!data.jury || data.jury.published || votes.length"
            :trial="data"
            :closed="!!voteClosed"
            :logged-in="auth.loggedIn"
            :busy="busy"
            :now="clock"
            @submit="submitVote"
            @login="login"
          />
          <section v-if="votes.length" class="opinions">
            <h2>배심원 의견 {{ votes.length }}</h2>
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
                      <p class="pre">{{ round[side].content }}</p>
                    </details></template
                  >
                  <p v-else class="muted">변론을 준비하고 있어요.</p>
                </article>
              </div>
            </details>
          </template>
        </div>

        <div v-if="tab === 'talk'" class="card">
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
          <CommentSection
            target-type="CASE"
            :target-id="id"
            title="방청석 이야기"
          />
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
.whisper {
  margin-top: 14px;
  background: var(--gold-soft);
  box-shadow: none;
}
.whisper form {
  display: grid;
  grid-template-columns: 1fr auto;
  align-items: end;
  gap: 12px;
}
.whisper .textarea {
  min-height: 60px;
}
.court-tabs {
  margin: 28px auto 20px;
}
.consent + .jury {
  margin-top: 14px;
}
.opinions {
  margin-top: 26px;
}
.opinions h2 {
  margin-bottom: 14px;
  font-size: 1.2rem;
}
.jury-opinion {
  padding: 18px 22px;
  border-radius: 20px 20px 20px 5px;
  background: #fff;
}
.jury-opinion + .jury-opinion {
  margin-top: 10px;
}
.jury-opinion > div {
  display: flex;
  align-items: center;
  gap: 10px;
  margin-top: 6px;
  color: var(--muted);
  font-size: 0.88rem;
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
  margin-bottom: 26px;
}
.reactions [aria-pressed="true"] {
  background: var(--tint);
}
.reactions .ghost {
  margin-left: auto;
  color: var(--muted);
}
@media (max-width: 760px) {
  .sides,
  .whisper form {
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
