<script setup>
import {
  computed,
  nextTick,
  onBeforeUnmount,
  onMounted,
  ref,
  watch,
} from "vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import LawSource from "@/components/LawSource.vue";
import GavelMark from "@/components/GavelMark.vue";
import CourtCharacter from "./CourtCharacter.vue";
import { buildScript } from "@/utils/trialScript";
import { playGavel } from "@/utils/gavelSound";

/**
 * 살아 있는 법정 - 재판 기록을 대화처럼 한 장면씩 재생합니다.
 * 새 변론이 도착하면 마지막 장면에 이어서 바로 들려줍니다.
 */
const props = defineProps({
  trial: { type: Object, required: true },
  plaintiff: String,
  defendant: String,
  /** 당사자가 아니면 라운드마다 마음이 기우는 쪽을 골라 볼 수 있습니다 (이 브라우저에만 저장). */
  lean: Boolean,
  /** 당사자가 보면 휴정 때 작전 회의를 안내합니다. */
  party: Boolean,
  /** 지금 바로 할 일이 있을 때 입장 화면에서 그리로 바로 가는 버튼 글자 */
  urgent: { type: String, default: "" },
});

const SPEEDS = [1, 1.5, 2];
const storageKey = computed(() => `tangtang.trial.${props.trial.case.caseId}`);
const reduced = window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;
const entered = ref(false),
  index = ref(0),
  playing = ref(false),
  typed = ref(0),
  speed = ref(1),
  sound = ref(false),
  leans = ref({}),
  gavel = ref(null),
  scene = ref(null),
  stage = ref(null);
let typing, waiting;

const beats = computed(() =>
  buildScript(props.trial, { lean: props.lean, party: props.party }),
);
const beat = computed(() => beats.value[index.value] || beats.value.at(-1));
const atEnd = computed(() => index.value >= beats.value.length - 1);
const text = computed(() => beat.value?.text || "");
const shown = computed(() => text.value.slice(0, typed.value));
const speaking = computed(
  () =>
    entered.value &&
    beat.value.kind === "line" &&
    typed.value < text.value.length,
);
const active = computed(() => (entered.value ? beat.value.who : null));
const saved = computed(() => read().key);
const chapters = computed(() =>
  [
    ["open", "개정"],
    [1, "모두진술"],
    [2, "반박"],
    [3, "최종변론"],
    ["now", "지금"],
  ].map(([id, label]) => ({
    id,
    label,
    at: beats.value.findIndex((b) => b.chapter === id),
  })),
);
/** 원고 -1 ~ 피고 +1 */
const balance = computed(() => {
  const picks = Object.values(leans.value);
  if (!picks.length) return 0;
  return (
    picks.reduce((sum, p) => sum + (p === "D" ? 1 : p === "P" ? -1 : 0), 0) /
    picks.length
  );
});
const nameOf = (who) =>
  who === "J" ? "AI 판사" : `${who === "P" ? "원고" : "피고"} 측 AI 변호사`;

function safeUrl(value) {
  try {
    const url = new URL(value);
    return ["https:", "http:"].includes(url.protocol) ? url.href : null;
  } catch {
    return null;
  }
}
function read() {
  try {
    return JSON.parse(localStorage.getItem(storageKey.value)) || {};
  } catch {
    return {};
  }
}
function save() {
  try {
    localStorage.setItem(
      storageKey.value,
      JSON.stringify({ key: beat.value.key, leans: leans.value }),
    );
  } catch {
    // 저장소를 쓸 수 없는 환경에서는 이어보기만 되지 않습니다.
  }
}
function stopTimers() {
  clearInterval(typing);
  clearTimeout(waiting);
}
function show() {
  stopTimers();
  if (!entered.value) return;
  save();
  if (beat.value.gavel) strike();
  const plain = beat.value.kind !== "line" || reduced || !playing.value;
  typed.value = plain ? text.value.length : 0;
  if (plain) return hold();
  typing = setInterval(() => {
    typed.value++;
    if (typed.value >= text.value.length) {
      clearInterval(typing);
      hold();
    }
  }, 38 / speed.value);
}
function hold() {
  if (!playing.value || atEnd.value) {
    if (atEnd.value) playing.value = false;
    return;
  }
  // 고르는 장면은 충분히 기다렸다가 넘어갑니다.
  const base =
    beat.value.kind === "lean"
      ? 9000
      : beat.value.kind === "title"
        ? 1700
        : 900 + text.value.length * 26;
  waiting = setTimeout(() => go(index.value + 1), base / speed.value);
}
function strike() {
  if (sound.value) playGavel();
  nextTick(() => {
    gavel.value?.knock();
    if (!reduced)
      scene.value?.animate(
        [
          { transform: "none" },
          { transform: "translateY(5px)" },
          { transform: "translateY(-3px)" },
          { transform: "none" },
        ],
        { duration: 340 },
      );
  });
}
function go(to) {
  const next = Math.max(0, Math.min(to, beats.value.length - 1));
  if (next === index.value) show();
  else index.value = next;
}
/** 말하는 중이면 끝까지 보여주고, 다 말했으면 다음 장면으로 */
function advance() {
  if (typed.value < text.value.length) {
    stopTimers();
    typed.value = text.value.length;
    hold();
  } else if (!atEnd.value) go(index.value + 1);
}
function enter(resume) {
  entered.value = true;
  playing.value = !reduced;
  const at = resume ? beats.value.findIndex((b) => b.key === saved.value) : 0;
  go(at < 0 ? 0 : at);
  nextTick(() => {
    stage.value?.focus({ preventScroll: true });
    stage.value?.scrollIntoView({
      block: "center",
      behavior: reduced ? "auto" : "smooth",
    });
  });
}
function toggle() {
  if (atEnd.value && !playing.value) {
    playing.value = true;
    return go(0);
  }
  playing.value = !playing.value;
  if (!playing.value) {
    stopTimers();
    typed.value = text.value.length;
  } else if (typed.value >= text.value.length) go(index.value + 1);
  else show();
}
function jump(chapter) {
  if (chapter.at < 0) return;
  entered.value = true;
  playing.value = !reduced && chapter.id !== "now";
  go(chapter.at);
}
function pick(side) {
  leans.value = { ...leans.value, [beat.value.round]: side };
  save();
  stopTimers();
  waiting = setTimeout(() => go(index.value + 1), 900);
}
function cycleSpeed() {
  speed.value = SPEEDS[(SPEEDS.indexOf(speed.value) + 1) % SPEEDS.length];
}
function toggleSound() {
  sound.value = !sound.value;
  if (sound.value) playGavel();
}
function onKey(e) {
  if (!entered.value) return;
  if (e.key === "ArrowRight") go(index.value + 1);
  else if (e.key === "ArrowLeft") go(index.value - 1);
  else if (e.key === " " && e.target === stage.value) toggle();
  else return;
  e.preventDefault();
}

watch(index, show);
watch(beats, (next, prev) => {
  if (!entered.value) return;
  const key = prev[index.value]?.key;
  if (key === "now" && next.length > prev.length) {
    // 기다리던 새 변론이 도착 - 마지막 장면 자리에 새 장면이 들어왔습니다.
    playing.value = !reduced;
    return show();
  }
  const at = next.findIndex((b) => b.key === key);
  if (at >= 0 && at !== index.value) index.value = at;
  else if (key === "now" && next.at(-1).text !== prev.at(-1).text) show();
});
onMounted(() => {
  leans.value = read().leans || {};
});
onBeforeUnmount(stopTimers);
defineExpose({ enter });
</script>

<template>
  <section
    ref="stage"
    class="stage"
    tabindex="-1"
    aria-label="법정"
    @keydown="onKey"
  >
    <div
      ref="scene"
      :class="['scene', { idle: !entered }]"
      :data-active="active"
    >
      <div class="wall" aria-hidden="true">
        <i v-for="n in 4" :key="n" class="column" />
        <svg class="emblem" viewBox="0 0 80 64">
          <path
            d="M40 8v46M26 56h28M12 18h56M12 18 4 38h16L12 18ZM68 18l-8 20h16l-8-20Z"
          />
          <path d="M4 38c0 9 16 9 16 0M60 38c0 9 16 9 16 0" />
        </svg>
      </div>
      <div class="spot" aria-hidden="true" />
      <div :class="['seat seat-J', { on: active === 'J' }]">
        <CourtCharacter role="J" :talking="speaking && active === 'J'" />
        <div class="bench">
          <span class="bench-gavel"><GavelMark ref="gavel" /></span>
          <b>AI 판사</b>
        </div>
      </div>
      <div
        v-for="side in ['P', 'D']"
        :key="side"
        :class="[`seat seat-${side}`, { on: active === side }]"
      >
        <CourtCharacter
          :role="side"
          :talking="speaking && active === side"
          :pose="active === side ? beat.pose : 'idle'"
        />
        <div class="podium">
          <b>{{ side === "P" ? "원고" : "피고" }} 측</b>
          <span>{{ side === "P" ? plaintiff : defendant }}</span>
        </div>
      </div>
      <Transition name="burst">
        <div
          v-if="entered && beat.kind === 'title'"
          :key="beat.key"
          class="round-title"
        >
          <span class="bang" aria-hidden="true">탕!</span>
          <small>ROUND {{ beat.round }}</small>
          <strong>{{ beat.text }}</strong>
        </div>
      </Transition>
      <div v-if="!entered" class="cover">
        <p>
          {{
            trial.arguments?.length ? "재판이 열렸습니다" : "곧 재판이 열립니다"
          }}
        </p>
        <div class="cover-actions">
          <AppButton
            v-if="urgent"
            variant="gold"
            trailing="arrow"
            @click="jump(chapters.find((c) => c.id === 'now'))"
            >{{ urgent }}</AppButton><AppButton
            :variant="urgent ? 'secondary' : 'gold'"
            icon="play"
            @click="enter(false)"
            >재판 입장하기</AppButton
          ><button
            v-if="saved && saved !== 'open'"
            class="text-button"
            @click="enter(true)"
          >
            보던 곳부터 이어 보기
          </button>
        </div>
      </div>
    </div>

    <div v-if="entered" :class="['dialogue', `from-${beat.who}`]">
      <div :key="beat.key" class="bubble">
        <header>
          <b>{{ nameOf(beat.who) }}</b><span v-if="beat.label">{{
            beat.label
          }}</span
          ><span v-if="beat.instructed">보충 의견 반영</span
          ><i v-if="beat.steps > 1" aria-hidden="true"
            ><em
              v-for="n in beat.steps"
              :key="n"
              :class="{ past: n <= beat.step }"
          /></i>
        </header>
        <p class="line">
          <span class="sr-only" aria-live="polite">{{ text }}</span><span
            aria-hidden="true"
            >{{ shown }}<span class="ghost">{{ text.slice(typed) }}</span></span
          >
        </p>
        <Transition name="evidence">
          <aside
            v-if="beat.ground && typed >= text.length"
            :key="beat.key"
            class="evidence"
          >
            <small>{{
              beat.ground.type === "COURT"
                ? "대법원 유사 판례"
                : beat.ground.type === "CASE"
                  ? "탕탕 모의재판"
                  : "근거 제시"
            }}</small>
            <div>
              <a
                v-if="safeUrl(beat.ground.url)"
                :href="safeUrl(beat.ground.url)"
                target="_blank"
                rel="noopener"
                >{{ beat.ground.ref }}</a><RouterLink
                v-else-if="beat.ground.caseId"
                :to="`/cases/${beat.ground.caseId}/verdict`"
                >{{ beat.ground.ref }}</RouterLink
              ><b v-else>{{ beat.ground.ref }}</b>
              <span v-if="beat.ground.title">{{ beat.ground.title }}</span>
            </div>
            <p v-if="beat.ground.plain">{{ beat.ground.plain }}</p>
            <LawSource :law="beat.ground" />
          </aside>
        </Transition>
        <div v-if="beat.preparing" class="preparing" aria-hidden="true">
          <i v-for="n in 3" :key="n" />
        </div>
        <div v-if="beat.kind === 'lean'" class="lean-picks">
          <button
            v-for="[key, label] in [
              ['P', '원고 쪽'],
              ['E', '팽팽해요'],
              ['D', '피고 쪽'],
            ]"
            :key="key"
            :class="{ picked: leans[beat.round] === key }"
            :aria-pressed="leans[beat.round] === key"
            @click="pick(key)"
          >
            {{ label }}
          </button>
          <small>나만 볼 수 있어요. 배심원 투표와는 별개입니다.</small>
        </div>
        <div v-if="beat.kind === 'now'" class="now-actions">
          <slot name="now" />
        </div>
        <button
          v-if="!atEnd && beat.kind !== 'lean'"
          class="tap"
          aria-label="다음 장면"
          @click="advance"
        />
      </div>
    </div>

    <div v-if="entered" class="controls">
      <div class="transport">
        <button
          aria-label="이전 장면"
          :disabled="index === 0"
          @click="go(index - 1)"
        >
          <AppIcon name="prev" :size="18" />
        </button>
        <button
          class="play"
          :aria-label="playing ? '멈추기' : atEnd ? '처음부터 보기' : '재생'"
          @click="toggle"
        >
          <AppIcon
            :name="playing ? 'pause' : atEnd ? 'refresh' : 'play'"
            :size="20"
          />
        </button>
        <button aria-label="다음 장면" :disabled="atEnd" @click="advance">
          <AppIcon name="next" :size="18" />
        </button>
      </div>
      <nav class="chapters" aria-label="재판 순서">
        <button
          v-for="chapter in chapters"
          :key="chapter.id"
          :disabled="chapter.at < 0"
          :class="{
            now: beat.chapter === chapter.id,
            past: chapter.at >= 0 && chapter.at < index,
          }"
          :aria-current="beat.chapter === chapter.id ? 'step' : undefined"
          @click="jump(chapter)"
        >
          {{ chapter.label }}
        </button>
      </nav>
      <div class="options">
        <span
          v-if="lean && Object.keys(leans).length"
          class="my-balance"
          :title="
            balance < 0
              ? '내 마음은 원고 쪽'
              : balance > 0
                ? '내 마음은 피고 쪽'
                : '내 마음은 팽팽'
          "
        >
          <svg viewBox="0 0 48 34" aria-hidden="true">
            <path d="M24 6v24M17 31h14" />
            <g :style="{ transform: `rotate(${balance * 15}deg)` }">
              <path d="M6 9h36M6 9l-4 9h8L6 9ZM42 9l-4 9h8l-4-9Z" />
            </g></svg
          ><span class="sr-only">내 마음의 저울</span
          >{{ balance < 0 ? "원고" : balance > 0 ? "피고" : "팽팽" }}
        </span>
        <button :aria-label="`재생 속도 ${speed}배`" @click="cycleSpeed">
          {{ speed }}×</button
        ><button
          :aria-label="sound ? '소리 끄기' : '소리 켜기'"
          :aria-pressed="sound"
          @click="toggleSound"
        >
          <AppIcon :name="sound ? 'sound' : 'mute'" :size="18" />
        </button>
      </div>
    </div>
  </section>
</template>

<style scoped>
.stage {
  --seat: clamp(112px, min(19vw, 24vh), 208px);
  background: var(--night);
  border-radius: var(--radius);
  overflow: hidden;
  color: #f2f6f3;
  box-shadow: var(--shadow-lift);
  outline: none;
}
.stage:focus-visible {
  box-shadow: 0 0 0 3px var(--gold-2);
}
.scene {
  position: relative;
  height: clamp(260px, min(38vw, 48vh), 430px);
  overflow: hidden;
  background: linear-gradient(#1b3a2d, #234a39 62%, #14291f 62%, #10231b);
}
.wall {
  position: absolute;
  inset: 0 0 38%;
  display: flex;
  justify-content: space-between;
  padding: 0 3%;
  background: repeating-linear-gradient(
    90deg,
    transparent 0 8%,
    #0000001c 8% 8.3%
  );
  border-bottom: 5px solid #8d7a55;
}
.column {
  width: 5.2%;
  background: #2e5a48;
}
.column:nth-child(2) {
  margin-right: 33%;
}
.emblem {
  position: absolute;
  top: 5%;
  left: 50%;
  width: 60px;
  translate: -50%;
  fill: none;
  stroke: var(--gold-2);
  stroke-width: 2.4;
  stroke-linejoin: round;
  opacity: 0.8;
}
.spot {
  position: absolute;
  inset: 0;
  background: radial-gradient(
    ellipse 27% 70% at var(--x, 50%) var(--y, 46%),
    #fff3d438,
    transparent 72%
  );
  transition: --x 0.5s;
}
[data-active="P"] .spot {
  --x: 19%;
  --y: 66%;
}
[data-active="D"] .spot {
  --x: 81%;
  --y: 66%;
}
.seat {
  position: absolute;
  bottom: 0;
  width: var(--seat);
  filter: brightness(0.8) saturate(0.72);
  transition:
    filter 0.35s,
    scale 0.35s var(--ease);
  transform-origin: bottom;
}
.seat.on,
.idle .seat {
  filter: none;
}
.seat.on {
  scale: 1.06;
}
.idle .bench b {
  visibility: hidden;
}
.seat > .character {
  margin-bottom: -1px;
}
.seat-J {
  left: 50%;
  bottom: 24%;
  width: calc(var(--seat) * 0.86);
  translate: -50%;
}
.seat-P {
  left: 8%;
}
.seat-D {
  right: 8%;
}
.bench,
.podium {
  position: relative;
  border-radius: 5px 5px 0 0;
  background: var(--brown);
  border-top: 5px solid var(--gold);
  text-align: center;
  line-height: 1.35;
}
.bench {
  width: 190%;
  margin-left: -45%;
  padding: 11px 0 13px;
  font-size: 0.86rem;
  box-shadow: 0 12px 24px #0005;
}
.bench-gavel {
  position: absolute;
  right: 11%;
  bottom: 100%;
  width: 46px;
  height: 46px;
  --gavel-light: #f1dfbb;
  --gavel-mid: #c2a372;
  --gavel-dark: #84693e;
}
.podium {
  width: 116%;
  margin-left: -8%;
  padding: 10px 8px 14px;
}
.podium b,
.podium span {
  display: block;
}
.podium b {
  font-size: 0.95rem;
}
.podium span {
  font-size: 0.8rem;
  color: #c7d6cd;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
.round-title {
  position: absolute;
  inset: 0;
  display: grid;
  place-content: center;
  justify-items: center;
  background: #0c1d16c9;
  text-align: center;
}
.round-title small {
  color: var(--gold-2);
  letter-spacing: 0.22em;
  font-size: 0.8rem;
  font-weight: 700;
}
.round-title strong {
  font-size: clamp(2rem, 5.4vw, 3.5rem);
  letter-spacing: -0.04em;
  line-height: 1.25;
}
.bang {
  font-size: clamp(2.2rem, 6vw, 4rem);
  font-weight: 900;
  color: var(--gold-2);
  rotate: -8deg;
  line-height: 1.1;
  animation: stamp 0.45s var(--ease) both;
}
.burst-enter-active strong,
.burst-enter-active small {
  animation: rise 0.45s 0.16s var(--ease) both;
}
.burst-leave-active {
  transition: opacity 0.25s;
}
.burst-leave-to {
  opacity: 0;
}
.cover {
  position: absolute;
  inset: 0;
  display: grid;
  place-content: end center;
  justify-items: center;
  gap: 12px;
  padding: 0 20px 26px;
  text-align: center;
  background: linear-gradient(#0c1d1620 30%, #0c1d16e8 88%);
}
.cover p {
  font-size: 1.15rem;
  font-weight: 700;
}
.cover-actions {
  display: grid;
  justify-items: center;
  gap: 8px;
}
.text-button {
  border: 0;
  background: none;
  color: #dfe8e2;
  font-size: 0.9rem;
  text-decoration: underline;
  text-underline-offset: 4px;
  padding: 6px;
}
.dialogue {
  padding: 18px clamp(14px, 4vw, 44px) 10px;
  background: #10231b;
}
.bubble {
  position: relative;
  min-height: 124px;
  padding: 18px 24px 20px;
  background: #fff;
  color: var(--ink);
  border-radius: 14px;
  animation: pop 0.28s var(--ease);
}
.bubble::before {
  content: "";
  position: absolute;
  top: -12px;
  left: var(--tail, 50%);
  translate: -50%;
  border: solid transparent;
  border-width: 0 12px 13px;
  border-bottom-color: #fff;
}
.from-P {
  --tail: 13%;
}
.from-D {
  --tail: 87%;
}
.bubble header {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 8px;
  margin-bottom: 7px;
  font-size: 0.88rem;
}
.from-P header b {
  color: var(--green);
}
.bubble header span {
  background: var(--paper-2);
  color: var(--ink-2);
  border-radius: 99px;
  padding: 1px 10px;
  font-size: 0.76rem;
}
.bubble header i {
  display: flex;
  gap: 4px;
  margin-left: auto;
}
.bubble header em {
  width: 14px;
  height: 4px;
  border-radius: 4px;
  background: var(--paper-3);
}
.bubble header em.past {
  background: var(--gold);
}
.line {
  font-size: clamp(1.08rem, 2vw, 1.32rem);
  font-weight: 600;
  line-height: 1.6;
  letter-spacing: -0.02em;
}
.ghost {
  visibility: hidden;
}
.tap {
  position: absolute;
  inset: 0;
  border: 0;
  border-radius: inherit;
  background: none;
}
.evidence {
  position: relative;
  z-index: 1;
  display: grid;
  gap: 3px;
  margin-top: 12px;
  padding: 11px 15px 12px;
  border-left: 4px solid var(--gold);
  border-radius: 4px 10px 10px 4px;
  background: var(--gold-soft);
}
.evidence small {
  color: var(--gold);
  font-size: 0.74rem;
  font-weight: 800;
  letter-spacing: 0.08em;
}
.evidence div {
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 4px 9px;
}
.evidence a,
.evidence b {
  color: var(--brown);
  font-weight: 800;
}
.evidence a {
  text-decoration: underline;
  text-underline-offset: 3px;
}
.evidence span {
  color: var(--ink-2);
  font-size: 0.86rem;
}
.evidence p {
  color: var(--ink-2);
  font-size: 0.92rem;
  line-height: 1.5;
}
.evidence-enter-active {
  animation: slap 0.4s var(--ease) both;
}
@keyframes slap {
  from {
    transform: translateY(10px) rotate(-1.5deg);
    opacity: 0;
  }
}
.preparing {
  display: flex;
  gap: 7px;
  padding-top: 14px;
}
.preparing i {
  width: 9px;
  height: 9px;
  border-radius: 50%;
  background: var(--gold);
  animation: wait 0.9s ease-in-out infinite alternate;
}
.preparing i:nth-child(2) {
  animation-delay: 0.2s;
}
.preparing i:nth-child(3) {
  animation-delay: 0.4s;
}
.lean-picks {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 9px;
  margin-top: 12px;
}
.lean-picks button {
  min-height: 46px;
  border: 1.5px solid var(--line-strong);
  border-radius: 9px;
  background: var(--surface);
  color: var(--ink);
  font-weight: 700;
  transition: transform 0.15s var(--ease);
}
.lean-picks button:hover {
  transform: translateY(-2px);
  border-color: var(--green);
}
.lean-picks .picked {
  background: var(--brown);
  border-color: var(--brown);
  color: #fff;
}
.lean-picks small {
  grid-column: 1 / -1;
  color: var(--muted);
  font-size: 0.8rem;
}
.now-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 9px;
  margin-top: 14px;
}
.now-actions:empty {
  display: none;
}
.controls {
  display: grid;
  grid-template-columns: auto 1fr auto;
  align-items: center;
  gap: 18px;
  padding: 8px clamp(14px, 4vw, 44px) 18px;
  background: #10231b;
}
.controls button {
  min-width: 40px;
  height: 40px;
  display: inline-grid;
  place-items: center;
  border: 0;
  border-radius: 99px;
  background: none;
  color: #e5ede8;
  font-size: 0.88rem;
  font-weight: 600;
}
.controls button:hover:not(:disabled) {
  background: #ffffff17;
}
.controls button:disabled {
  opacity: 0.32;
}
.transport,
.options {
  display: flex;
  align-items: center;
  gap: 4px;
}
.controls .play {
  width: 46px;
  height: 46px;
  background: var(--tint);
  color: var(--ink);
}
.controls .play:hover:not(:disabled) {
  background: #fff;
}
.chapters {
  display: flex;
  justify-content: center;
  gap: 2px;
}
.controls .chapters button {
  position: relative;
  padding: 0 14px;
  color: #a9bbb1;
}
.controls .chapters button::after {
  content: "";
  position: absolute;
  inset: auto 12px 3px;
  height: 3px;
  border-radius: 3px;
  background: #ffffff1c;
}
.controls .chapters .past::after {
  background: #8d7a55;
}
.controls .chapters .now {
  color: #fff;
}
.controls .chapters .now::after {
  background: var(--gold-2);
}
.my-balance {
  display: flex;
  align-items: center;
  gap: 6px;
  color: var(--gold-2);
  font-size: 0.82rem;
  font-weight: 700;
  margin-right: 4px;
}
.my-balance svg {
  width: 34px;
  fill: none;
  stroke: currentColor;
  stroke-width: 2.2;
  stroke-linejoin: round;
  stroke-linecap: round;
}
.my-balance g {
  transform-origin: 24px 9px;
  transition: transform 0.6s var(--ease);
}
@keyframes stamp {
  from {
    transform: scale(2.6);
    opacity: 0;
  }
}
@keyframes rise {
  from {
    transform: translateY(14px);
    opacity: 0;
  }
}
@keyframes pop {
  from {
    transform: translateY(7px) scale(0.985);
    opacity: 0.4;
  }
}
@keyframes wait {
  to {
    transform: translateY(-6px);
    opacity: 0.45;
  }
}
@media (max-width: 760px) {
  .scene {
    height: 292px;
  }
  .stage {
    --seat: 112px;
  }
  .seat-J {
    bottom: 40%;
    width: 96px;
  }
  .seat-P {
    left: 5%;
  }
  .seat-D {
    right: 5%;
  }
  .bench {
    padding: 6px 0 8px;
    width: 170%;
    margin-left: -35%;
  }
  .bench-gavel {
    width: 34px;
    height: 34px;
    right: 4%;
  }
  .emblem {
    display: none;
  }
  .bubble {
    padding: 15px 17px 17px;
    min-height: 168px;
  }
  .from-P {
    --tail: 18%;
  }
  .from-D {
    --tail: 82%;
  }
  .controls {
    grid-template-columns: 1fr auto;
    gap: 6px 10px;
  }
  .chapters {
    grid-row: 2;
    grid-column: 1 / -1;
    justify-content: space-between;
  }
  .controls .chapters button {
    padding: 0 6px;
    font-size: 0.82rem;
  }
  .controls .chapters button::after {
    inset-inline: 5px;
  }
}
@media (prefers-reduced-motion: reduce) {
  .bubble,
  .evidence-enter-active,
  .bang,
  .preparing i,
  .round-title * {
    animation: none !important;
  }
}
</style>
