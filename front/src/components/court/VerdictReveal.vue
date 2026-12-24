<script setup>
import { computed, onBeforeUnmount, onMounted, ref, watch } from "vue";
import AppButton from "@/components/ui/AppButton.vue";
import GavelMark from "@/components/GavelMark.vue";
import JuryBar from "@/components/JuryBar.vue";
import CourtCharacter from "./CourtCharacter.vue";
import { rulingLabel } from "@/utils/format";
import { stripMarkdown as md } from "@/utils/richText";
import { juryTied } from "@/utils/jury";

/**
 * 선고 장면 - 드라마의 선고처럼 판사가 사건의 경위와 이유를 먼저 읽고,
 * "이상의 이유로 다음과 같이 선고합니다" 뒤에 탕 · 탕 · 탕 → 결론 → 배심원의 결론.
 * 화면을 누르면 다음 문장으로 넘어가고, 언제든 바로 결과를 볼 수 있습니다.
 */
const props = defineProps({
  verdict: { type: Object, required: true },
  title: { type: String, default: "" },
  replayTo: { type: [String, Object], default: null },
  reasonsOpen: Boolean,
});
const emit = defineEmits(["read", "revealed"]);
const reduced = window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;

const ruling = computed(() => props.verdict.ruling);
const jury = computed(() => props.verdict.jury);
const juryCount = computed(
  () => (jury.value?.P || 0) + (jury.value?.D || 0) + (jury.value?.SETTLE || 0),
);
const tied = computed(() => juryTied(jury.value));

const sentences = (text) =>
  md(text || "")
    .replace(/\s+/g, " ")
    .split(/(?<=[.!?])\s+/)
    .map((s) => s.trim())
    .filter(Boolean);
const ORDINAL = ["첫째", "둘째", "셋째"];
/** 판사가 읽는 문장들 - 경위(첫 쟁점의 첫 문장) → 쟁점마다 결론 문장 → 선고 직전 한마디 */
const lines = computed(() => {
  const reasons = (props.verdict.reasons || []).slice(0, 3);
  const out = [
    {
      label: "선고",
      text: props.title
        ? `지금부터 「${props.title}」 사건의 판결을 선고하겠습니다.`
        : "지금부터 이 사건의 판결을 선고하겠습니다.",
    },
  ];
  const first = sentences(reasons[0]?.judgment);
  if (first.length > 1) out.push({ label: "사건의 경위", text: first[0] });
  reasons.forEach((r, i) => {
    const all = sentences(r.judgment);
    if (!all.length) return;
    out.push({
      label: reasons.length > 1 ? `${ORDINAL[i]}, ${md(r.issue)}` : md(r.issue),
      text: all[all.length - 1],
    });
  });
  out.push({
    label: "주문",
    text: "이상의 이유로, 본 재판부는 다음과 같이 선고합니다.",
  });
  return out;
});
/** 판사의 문장들 다음 - 탕 × 3, 결론, 배심원 */
const KNOCK = 3;
const total = computed(() => lines.value.length + KNOCK + 2);
const last = computed(() => total.value - 1);
const step = ref(0);
const typed = ref(0);
const gavel = ref(null);
let timer;

const line = computed(() => lines.value[step.value]);
const speaking = computed(() => step.value < lines.value.length);
const knocks = computed(() =>
  Math.min(KNOCK, Math.max(0, step.value - lines.value.length + 1)),
);
const knocking = computed(
  () => !speaking.value && step.value < lines.value.length + KNOCK,
);
const decided = computed(() => step.value >= lines.value.length + KNOCK);
const done = computed(() => step.value >= last.value);
const order = computed(() => sentences(props.verdict.orderText)[0] || "");

const poseOf = (side) =>
  !decided.value
    ? "idle"
    : ruling.value === side || ruling.value === "SETTLE"
      ? "win"
      : "lose";

function play() {
  clearTimeout(timer);
  step.value = reduced ? last.value : 0;
  typed.value = 0;
  if (!reduced) run();
}
/** 지금 단계를 진행하고, 다 되면 다음 단계로 */
function run() {
  clearTimeout(timer);
  if (step.value >= last.value) return;
  if (speaking.value) {
    const text = line.value.text;
    if (typed.value < text.length) {
      timer = setTimeout(() => {
        typed.value++;
        run();
      }, 42);
      return;
    }
    // 다 읽은 문장은 잠시 머물렀다가 - 마지막 "선고합니다" 는 숨 한 번 더 고르고
    const hold =
      step.value === lines.value.length - 1
        ? 1500
        : Math.max(1300, text.length * 22);
    timer = setTimeout(next, hold);
    return;
  }
  const wait = knocking.value ? 560 : 1600;
  timer = setTimeout(next, wait);
}
function next() {
  if (step.value >= last.value) return;
  step.value++;
  typed.value = 0;
  if (knocking.value) gavel.value?.knock();
  run();
}
/** 화면을 누르면 - 읽는 중이면 문장을 다 보여주고, 다 읽었으면 다음 문장으로 */
function advance() {
  if (done.value || !speaking.value) return;
  if (typed.value < line.value.text.length) {
    typed.value = line.value.text.length;
    run();
  } else next();
}
function skip() {
  clearTimeout(timer);
  step.value = last.value;
}
watch(step, (now) => now >= last.value && emit("revealed"));
onMounted(play);
watch(() => props.verdict.instance, play);
onBeforeUnmount(() => clearTimeout(timer));
</script>

<template>
  <section class="reveal-stage" aria-label="선고">
    <div class="cast" aria-hidden="true" @click="advance">
      <div :class="['person', { dim: decided && poseOf('P') === 'lose' }]">
        <CourtCharacter role="P" :pose="poseOf('P')" /><b>원고</b>
      </div>
      <div class="person judge">
        <CourtCharacter
          role="J"
          :talking="speaking && typed < (line?.text.length || 0)"
        />
        <span class="gavel"><GavelMark ref="gavel" /></span><b>AI 판사</b>
      </div>
      <div :class="['person', { dim: decided && poseOf('D') === 'lose' }]">
        <CourtCharacter role="D" :pose="poseOf('D')" /><b>피고</b>
      </div>
    </div>
    <div class="announce">
      <button
        v-if="speaking"
        :key="step"
        class="narration"
        type="button"
        aria-live="polite"
        @click="advance"
      >
        <small>{{ line.label }}</small>
        <span class="said"
          >{{ line.text.slice(0, typed)
          }}<span class="unsaid" aria-hidden="true">{{
            line.text.slice(typed)
          }}</span></span
        >
        <span class="progress" aria-hidden="true"
          ><i v-for="(_, i) in lines" :key="i" :class="{ on: i <= step }"
        /></span>
      </button>
      <div v-else-if="knocking" class="countdown" aria-hidden="true">
        <span v-for="n in knocks" :key="n">탕!</span>
      </div>
      <div v-else class="result">
        <small>AI 판사의 판단</small>
        <strong>{{ rulingLabel(ruling) }}</strong>
        <p v-if="order" class="order">{{ order }}</p>
      </div>
      <div v-if="done" class="jury-result">
        <template v-if="juryCount">
          <p>
            <span :class="['match', { same: verdict.isMatched }]">{{
              verdict.isMatched ? "일치" : "엇갈림"
            }}</span><template v-if="tied"
              >배심원 {{ juryCount }}명의 의견이
              <b>팽팽하게 갈렸어요</b></template
            ><template v-else
              >배심원 {{ juryCount }}명의 판단은
              <b>{{ rulingLabel(jury.result) }}</b></template
            >
          </p>
          <div class="bar">
            <JuryBar :p="jury.P || 0" :d="jury.D || 0" :s="jury.SETTLE || 0" />
          </div>
        </template>
        <p v-else>배심원 없이 진행한 재판이에요.</p>
      </div>
    </div>
    <div class="reveal-actions">
      <button v-if="!done" class="text-button" @click="skip">
        바로 결과 보기
      </button>
      <template v-else>
        <AppButton
          v-if="replayTo"
          :to="replayTo"
          variant="gold"
          size="lg"
          icon="play"
          >재판 다시 보기</AppButton
        ><AppButton
          variant="on-dark"
          trailing="down"
          :class="{ flip: reasonsOpen }"
          :aria-expanded="reasonsOpen"
          aria-controls="judgment-reasons"
          @click="emit('read')"
          >{{ reasonsOpen ? "판결 이유 접기" : "판결 이유 읽기" }}</AppButton
        >
        <button v-if="!reduced" class="text-button replay" @click="play">
          선고 다시 보기
        </button>
      </template>
    </div>
  </section>
</template>

<style scoped>
.reveal-stage {
  display: grid;
  justify-items: center;
  gap: 18px;
  margin-bottom: 26px;
  padding: 30px 24px 24px;
  border-radius: var(--radius);
  color: #f2f6f3;
  text-align: center;
  background:
    radial-gradient(ellipse 46% 62% at 50% 26%, #fff3d42e, transparent 74%),
    linear-gradient(#1d3d30, #10231b);
  box-shadow: var(--shadow-lift);
}
.cast {
  display: flex;
  justify-content: center;
  align-items: flex-end;
  gap: clamp(10px, 5vw, 64px);
  width: 100%;
  border-bottom: 4px solid #8d7a55;
}
.person {
  position: relative;
  width: clamp(84px, 15vw, 142px);
  transition: filter 0.5s;
}
.person b {
  position: absolute;
  top: 100%;
  left: 0;
  right: 0;
  margin-top: 9px;
  font-size: 0.86rem;
  color: #c7d6cd;
}
.person.dim {
  filter: brightness(0.7) saturate(0.7);
}
.judge {
  width: clamp(104px, 19vw, 178px);
}
.gavel {
  position: absolute;
  right: -20%;
  bottom: 2px;
  width: 34%;
  --gavel-light: #f1dfbb;
  --gavel-mid: #c2a372;
  --gavel-dark: #84693e;
}
.announce {
  display: grid;
  align-content: center;
  justify-items: center;
  gap: 12px;
  width: min(100%, 620px);
  min-height: 196px;
  padding-top: 26px;
}
/* 판사가 읽는 문장 - 글자가 한 자씩 나오고, 아직 안 나온 글자는 자리만 차지해서 줄이 흔들리지 않게 */
.narration {
  display: grid;
  gap: 10px;
  width: 100%;
  padding: 18px 22px 14px;
  border: 0;
  border-radius: 14px;
  background: #0b1a1399;
  box-shadow: inset 0 0 0 1px #d7b36f40;
  color: inherit;
  font: inherit;
  text-align: center;
  cursor: pointer;
  animation: rise 0.35s var(--ease) both;
}
.narration small {
  color: var(--gold-2);
  font-size: 0.84rem;
  font-weight: 700;
  letter-spacing: 0.02em;
}
.said {
  font-size: clamp(1.05rem, 2.3vw, 1.25rem);
  font-weight: 650;
  line-height: 1.65;
  word-break: keep-all;
}
.unsaid {
  visibility: hidden;
}
.progress {
  display: flex;
  justify-content: center;
  gap: 5px;
}
.progress i {
  width: 16px;
  height: 3px;
  border-radius: 2px;
  background: #ffffff26;
  transition: background 0.3s;
}
.progress i.on {
  background: var(--gold-2);
}
.countdown {
  display: flex;
  gap: 18px;
}
.countdown span {
  color: var(--gold-2);
  font-size: clamp(2.2rem, 7vw, 3.6rem);
  font-weight: 900;
  line-height: 1.2;
  rotate: -7deg;
  animation: stamp 0.3s var(--ease) both;
}
.result small {
  display: block;
  color: var(--gold-2);
  font-weight: 650;
}
.result strong {
  display: block;
  font-size: clamp(2.3rem, 7vw, 3.9rem);
  font-weight: 850;
  letter-spacing: -0.05em;
  line-height: 1.2;
  animation: stamp 0.45s var(--ease) both;
}
.result .order {
  max-width: 560px;
  margin-top: 8px;
  color: #dfe8e2;
  font-size: 0.98rem;
  line-height: 1.6;
  word-break: keep-all;
  animation: rise 0.4s 0.35s var(--ease) both;
}
.jury-result {
  width: min(100%, 520px);
  animation: rise 0.4s var(--ease) both;
}
.match {
  margin-right: 9px;
  padding: 3px 12px;
  border-radius: 99px;
  background: #ffffff1f;
  font-size: 0.84rem;
  font-weight: 700;
}
.match.same {
  background: var(--gold-2);
  color: var(--ink);
}
.bar {
  margin-top: 12px;
  padding: 12px 16px;
  border-radius: 9px;
  background: #fff;
  color: var(--ink);
}
.reveal-actions {
  display: flex;
  align-items: center;
  justify-content: center;
  flex-wrap: wrap;
  gap: 10px 14px;
  min-height: 46px;
}
.reveal-actions .replay {
  flex-basis: 100%;
  padding-top: 0;
}
.flip :deep(.button-trailing) {
  rotate: 180deg;
}
.text-button {
  border: 0;
  background: none;
  color: #dfe8e2;
  font-size: 0.9rem;
  text-decoration: underline;
  text-underline-offset: 4px;
  padding: 8px;
}
@keyframes stamp {
  from {
    transform: scale(2.3);
    opacity: 0;
  }
}
@keyframes rise {
  from {
    transform: translateY(12px);
    opacity: 0;
  }
}
@media (prefers-reduced-motion: reduce) {
  .reveal-stage * {
    animation: none !important;
  }
}
</style>
