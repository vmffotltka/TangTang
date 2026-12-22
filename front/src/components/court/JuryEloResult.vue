<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from "vue";
import JuryTier from "./JuryTier.vue";
import { closeness, signed, tierOf } from "@/utils/jury";
import { rulingLabel } from "@/utils/format";

/**
 * 선고 뒤 "내 표의 결과" - 다수 의견 적중 여부, 논리력 점수가 오르는 모습, 등급 게이지, 순위 변동.
 * 화면에 들어올 때 한 번 재생됩니다.
 */
const props = defineProps({
  result: { type: Object, required: true },
  compact: Boolean,
});

const root = ref(null);
const played = ref(false);
const score = ref(props.result.beforeElo ?? props.result.elo);
const gauge = ref(tierOf(score.value).progress);
const rankShown = ref(props.result.rankBefore ?? props.result.rankAfter);
let raf = 0,
  io = null;
const timers = [];

const r = computed(() => props.result);
const delta = computed(() => r.value.delta ?? 0);
const up = computed(() => delta.value > 0);
const before = computed(() => tierOf(r.value.beforeElo ?? r.value.elo));
const after = computed(() => tierOf(r.value.afterElo ?? r.value.elo));
const live = computed(() => tierOf(score.value));
const promoted = computed(() => after.value.index > before.value.index);
const demoted = computed(() => after.value.index < before.value.index);
const firstRanked = computed(
  () => r.value.rankBefore == null && r.value.rankAfter != null,
);
const rankGain = computed(() =>
  r.value.rankBefore && r.value.rankAfter
    ? r.value.rankBefore - r.value.rankAfter
    : 0,
);
const celebrate = computed(
  () =>
    played.value &&
    up.value &&
    (promoted.value || firstRanked.value || rankGain.value >= 3),
);
const headline = computed(() => {
  if (!r.value.juryResult) return "아직 배심원 집계가 끝나지 않았어요";
  if (r.value.matched) return "다수 배심원과 같은 판단이었어요";
  return "이번엔 다수 의견과 달랐어요";
});
const confetti = Array.from({ length: 22 }, (_, i) => ({
  "--x": `${Math.round(Math.cos((i / 22) * Math.PI * 2) * (60 + (i % 4) * 22))}px`,
  "--y": `${Math.round(Math.sin((i / 22) * Math.PI * 2) * (40 + (i % 3) * 20) - 30)}px`,
  "--r": `${(i * 47) % 360}deg`,
  "--d": `${(i % 5) * 40}ms`,
  "--c": ["#c9a55b", "#315b49", "#e5d0a2", "#43665a", "#f1e3bf"][i % 5],
}));

const reduced = () =>
  window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;

function animate(from, to, duration, step) {
  return new Promise((resolve) => {
    if (reduced() || from === to) {
      step(to, 1);
      return resolve();
    }
    const start = performance.now();
    const tick = (now) => {
      const t = Math.min(1, (now - start) / duration);
      const eased = 1 - Math.pow(1 - t, 3);
      step(from + (to - from) * eased, t);
      if (t < 1) raf = requestAnimationFrame(tick);
      else resolve();
    };
    raf = requestAnimationFrame(tick);
  });
}
const wait = (ms) =>
  new Promise((ok) => timers.push(setTimeout(ok, reduced() ? 0 : ms)));

async function play() {
  if (played.value) return;
  await wait(450);
  played.value = true;
  if (!r.value.settled) return;
  const from = r.value.beforeElo,
    to = r.value.afterElo;
  // 등급이 바뀌면 게이지가 끝까지 찼다가 다음 등급에서 다시 차오릅니다.
  await animate(from, to, 1400, (v) => {
    score.value = Math.round(v);
    gauge.value = tierOf(v).progress;
  });
  if (r.value.rankAfter != null) {
    const rf = r.value.rankBefore ?? r.value.jurors ?? r.value.rankAfter;
    await animate(
      rf,
      r.value.rankAfter,
      700,
      (v) => (rankShown.value = Math.round(v)),
    );
  }
}

onMounted(() => {
  if (typeof IntersectionObserver === "undefined") return play();
  io = new IntersectionObserver(
    ([e]) => {
      if (e.isIntersecting) {
        io.disconnect();
        play();
      }
    },
    { threshold: 0.35 },
  );
  if (root.value) io.observe(root.value);
});
onBeforeUnmount(() => {
  cancelAnimationFrame(raf);
  timers.forEach(clearTimeout);
  io?.disconnect();
});
</script>

<template>
  <section
    ref="root"
    :class="[
      'elo-result',
      { compact, hit: r.matched, miss: r.juryResult && !r.matched, played },
    ]"
    aria-live="polite"
  >
    <div class="stamp-col">
      <div
        v-if="r.juryResult"
        :class="['verdict-stamp', r.matched ? 'ok' : 'no']"
      >
        <span>{{ r.matched ? "적중" : "빗나감" }}</span>
      </div>
      <div v-if="celebrate" class="confetti" aria-hidden="true">
        <i v-for="(style, i) in confetti" :key="i" :style="style" />
      </div>
    </div>
    <div class="body">
      <p class="eyebrow">내 배심원 성적표</p>
      <h3>{{ headline }}</h3>
      <p class="picks">
        <span
          >내 선택 <b>{{ rulingLabel(r.choice) }}</b></span
        >
        <span v-if="r.juryResult"
          >배심원 다수 <b>{{ rulingLabel(r.juryResult) }}</b></span
        >
        <span v-if="r.aiRuling && r.aiRuling === r.choice" class="ai-same"
          >AI 판사와도 같은 판단</span
        >
      </p>

      <div v-if="r.settled" class="score-row">
        <div class="score">
          <span class="label">논리력</span>
          <strong class="num">{{ score }}</strong>
          <Transition name="pop">
            <span v-if="played" :class="['delta', up ? 'plus' : 'minus']">{{
              signed(delta)
            }}</span>
          </Transition>
        </div>
        <div class="gauge-col">
          <div class="gauge-head">
            <JuryTier :elo="score" size="md" />
            <span v-if="live.next" class="small muted"
              >{{ live.next.name }}까지 {{ live.toNext }}점</span
            ><span v-else class="small muted">최고 등급</span>
          </div>
          <div
            class="gauge"
            role="progressbar"
            :aria-valuenow="Math.round(gauge * 100)"
            aria-valuemin="0"
            aria-valuemax="100"
          >
            <div class="fill" :style="{ width: `${gauge * 100}%` }" />
          </div>
        </div>
        <div v-if="r.rankAfter != null" class="rank">
          <span class="label">배심원 순위</span>
          <strong class="num">{{ rankShown }}<small>위</small></strong>
          <span v-if="played && firstRanked" class="rank-move new"
            >랭킹 첫 등재</span
          >
          <span v-else-if="played && rankGain > 0" class="rank-move up"
            >▲ {{ rankGain }}</span
          >
          <span v-else-if="played && rankGain < 0" class="rank-move down"
            >▼ {{ -rankGain }}</span
          >
        </div>
      </div>
      <p v-else-if="r.juryResult" class="small muted">점수는 곧 정산됩니다.</p>

      <Transition name="pop">
        <p v-if="played && promoted" class="banner up">
          승급! 이제 <b>{{ after.name }}</b>입니다.
        </p>
        <p v-else-if="played && demoted" class="banner down">
          {{ after.name }}으로 내려왔어요. 다음 사건에서 되찾아 보세요.
        </p>
      </Transition>
      <p v-if="r.settled && !compact" class="note small muted">
        {{ closeness(r.difficulty) }}이라
        {{
          r.matched
            ? delta >= 20
              ? "맞힌 보람이 컸어요."
              : "점수가 조금 올랐어요."
            : delta <= -20
              ? "점수가 크게 빠졌어요."
              : "점수가 조금만 빠졌어요."
        }}
        <template v-if="r.rankAfter == null && r.votes < r.minVotes">
          투표 {{ r.minVotes - r.votes }}번 더 하면 랭킹에 올라요.</template
        >
        <RouterLink to="/rankings?tab=jurors">랭킹 보기</RouterLink>
      </p>
    </div>
  </section>
</template>

<style scoped>
.elo-result {
  position: relative;
  display: grid;
  grid-template-columns: auto 1fr;
  gap: 26px;
  align-items: center;
  padding: 26px 30px;
  border-radius: var(--radius);
  border: 1px solid var(--line);
  background: #fff;
  overflow: hidden;
}
.elo-result.hit {
  border-color: #d9c48f;
  background: linear-gradient(120deg, #fffaf0, #fff 55%);
}
.elo-result.compact {
  padding: 18px 20px;
  gap: 18px;
}
.stamp-col {
  position: relative;
  display: grid;
  place-items: center;
}
.verdict-stamp {
  display: grid;
  place-items: center;
  width: 104px;
  height: 104px;
  border-radius: 50%;
  border: 4px double currentColor;
  rotate: -10deg;
  font-weight: 900;
  font-size: 1.45rem;
  opacity: 0;
}
.compact .verdict-stamp {
  width: 78px;
  height: 78px;
  font-size: 1.1rem;
}
.verdict-stamp.ok {
  color: #9a7631;
  background: #fff8e8;
}
.verdict-stamp.no {
  color: var(--muted);
  background: var(--surface);
}
.played .verdict-stamp {
  animation: slam 0.5s var(--ease) both;
}
.played.miss .verdict-stamp {
  animation:
    slam 0.5s var(--ease) both,
    wobble 0.5s 0.5s ease-in-out;
}
.confetti {
  position: absolute;
  inset: 50% auto auto 50%;
  pointer-events: none;
}
.confetti i {
  position: absolute;
  width: 8px;
  height: 12px;
  border-radius: 2px;
  background: var(--c);
  opacity: 0;
  animation: burst 1.3s var(--d) var(--ease) forwards;
}
.eyebrow {
  font-size: 0.78rem;
  font-weight: 750;
  letter-spacing: 0.08em;
  color: var(--gold);
}
h3 {
  font-size: 1.25rem;
  font-weight: 750;
  margin-top: 2px;
}
.compact h3 {
  font-size: 1.05rem;
}
.picks {
  display: flex;
  flex-wrap: wrap;
  gap: 6px 14px;
  margin-top: 6px;
  color: var(--muted);
  font-size: 0.9rem;
}
.picks b {
  color: var(--ink);
}
.ai-same {
  color: #1f6a5a;
  font-weight: 650;
}
.score-row {
  display: grid;
  grid-template-columns: auto 1fr auto;
  gap: 24px;
  align-items: end;
  margin-top: 16px;
}
.compact .score-row {
  gap: 16px;
}
.label {
  display: block;
  font-size: 0.76rem;
  color: var(--muted);
}
.score,
.rank {
  position: relative;
}
.num {
  font-size: 2.3rem;
  font-weight: 850;
  line-height: 1;
  font-variant-numeric: tabular-nums;
  color: var(--brown);
}
.compact .num {
  font-size: 1.8rem;
}
.num small {
  font-size: 0.95rem;
  margin-left: 2px;
}
.delta {
  position: absolute;
  top: -6px;
  right: -46px;
  padding: 2px 8px;
  border-radius: 99px;
  font-weight: 800;
  font-size: 0.9rem;
  font-variant-numeric: tabular-nums;
}
.delta.plus {
  color: #fff;
  background: #a8812f;
  box-shadow: 0 6px 14px #a8812f40;
  animation: float-up 1.6s var(--ease) both;
}
.delta.minus {
  color: #6b6f6d;
  background: #e9ecea;
}
.gauge-col {
  min-width: 0;
  padding-left: 30px;
}
.gauge-head {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 8px;
  margin-bottom: 7px;
}
.gauge {
  height: 10px;
  border-radius: 99px;
  background: var(--paper-2, #e9eeeb);
  overflow: hidden;
}
.fill {
  height: 100%;
  border-radius: inherit;
  background: linear-gradient(90deg, #315b49, #c9a55b);
}
.rank-move {
  display: inline-block;
  margin-left: 6px;
  font-weight: 800;
  font-size: 0.86rem;
  animation: pop-in 0.4s var(--ease) both;
}
.rank-move.up {
  color: #a8812f;
}
.rank-move.down {
  color: var(--muted);
}
.rank-move.new {
  color: #fff;
  background: #315b49;
  padding: 2px 8px;
  border-radius: 99px;
}
.banner {
  margin-top: 14px;
  padding: 10px 14px;
  border-radius: 12px;
  font-weight: 650;
}
.banner.up {
  background: linear-gradient(90deg, #f6ecd6, #fffaf0);
  color: #6d5220;
}
.banner.down {
  background: var(--surface);
  color: var(--muted);
}
.note {
  margin-top: 12px;
}
.note a {
  margin-left: 6px;
  font-weight: 650;
  color: var(--green);
}
.pop-enter-active {
  transition:
    opacity 0.35s,
    transform 0.35s var(--ease);
}
.pop-enter-from {
  opacity: 0;
  transform: translateY(8px) scale(0.9);
}
@keyframes slam {
  from {
    opacity: 0;
    transform: scale(2.4);
  }
  to {
    opacity: 1;
    transform: scale(1);
  }
}
@keyframes wobble {
  25% {
    transform: translateX(-4px);
  }
  75% {
    transform: translateX(4px);
  }
}
@keyframes burst {
  0% {
    opacity: 1;
    transform: translate(0, 0) rotate(0);
  }
  70% {
    opacity: 1;
  }
  100% {
    opacity: 0;
    transform: translate(var(--x), calc(var(--y) + 60px)) rotate(var(--r));
  }
}
@keyframes float-up {
  0% {
    opacity: 0;
    transform: translateY(14px) scale(0.7);
  }
  30% {
    opacity: 1;
    transform: translateY(-4px) scale(1.12);
  }
  100% {
    transform: translateY(0) scale(1);
  }
}
@keyframes pop-in {
  from {
    opacity: 0;
    transform: scale(0.6);
  }
}
@media (max-width: 640px) {
  .elo-result {
    grid-template-columns: 1fr;
    justify-items: start;
    padding: 22px 18px;
  }
  .stamp-col {
    position: absolute;
    top: 14px;
    right: 14px;
  }
  .verdict-stamp {
    width: 70px;
    height: 70px;
    font-size: 1rem;
  }
  .score-row {
    grid-template-columns: auto auto;
    width: 100%;
  }
  .delta {
    position: static;
    display: inline-block;
    margin-left: 8px;
    vertical-align: 6px;
  }
  .gauge-col {
    grid-column: 1 / -1;
    grid-row: 2;
    padding-left: 0;
  }
}
@media (prefers-reduced-motion: reduce) {
  .verdict-stamp {
    opacity: 1;
  }
  .played .verdict-stamp,
  .delta.plus,
  .rank-move,
  .confetti i {
    animation: none;
  }
}
</style>
