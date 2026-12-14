<script setup>
import { computed, onBeforeUnmount, onMounted, ref, watch } from "vue";
import AppButton from "@/components/ui/AppButton.vue";
import GavelMark from "@/components/GavelMark.vue";
import JuryBar from "@/components/JuryBar.vue";
import CourtCharacter from "./CourtCharacter.vue";
import { rulingLabel } from "@/utils/format";

/** 선고 장면 - 탕 · 탕 · 탕 → AI 판사의 결론 → 배심원의 결론. 언제든 건너뛸 수 있습니다. */
const props = defineProps({ verdict: { type: Object, required: true } });
const emit = defineEmits(["read", "revealed"]);
const reduced = window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;
/** 0 개정 · 1~3 탕 · 4 AI 결론 · 5 배심원 결론 */
const LAST = 5;
const STEPS = [900, 520, 520, 900, 1500];
const step = ref(0),
  gavel = ref(null);
let timer;
const ruling = computed(() => props.verdict.ruling);
const jury = computed(() => props.verdict.jury);
const juryCount = computed(
  () => (jury.value?.P || 0) + (jury.value?.D || 0) + (jury.value?.SETTLE || 0),
);
const poseOf = (side) =>
  step.value < 4
    ? "idle"
    : ruling.value === side || ruling.value === "SETTLE"
      ? "win"
      : "lose";
function play() {
  clearTimeout(timer);
  step.value = reduced ? LAST : 0;
  if (!reduced) tick();
}
function tick() {
  if (step.value >= LAST) return;
  timer = setTimeout(() => {
    step.value++;
    if (step.value <= 3) gavel.value?.knock();
    tick();
  }, STEPS[step.value]);
}
function skip() {
  clearTimeout(timer);
  step.value = LAST;
}
watch(step, (now) => now >= LAST && emit("revealed"));
onMounted(play);
watch(() => props.verdict.instance, play);
onBeforeUnmount(() => clearTimeout(timer));
</script>

<template>
  <section class="reveal-stage" aria-label="선고">
    <div class="cast" aria-hidden="true">
      <div :class="['person', { dim: step >= 4 && poseOf('P') === 'lose' }]">
        <CourtCharacter role="P" :pose="poseOf('P')" /><b>원고</b>
      </div>
      <div class="person judge">
        <CourtCharacter role="J" :talking="step >= 4 && step < LAST" />
        <span class="gavel"><GavelMark ref="gavel" /></span><b>AI 판사</b>
      </div>
      <div :class="['person', { dim: step >= 4 && poseOf('D') === 'lose' }]">
        <CourtCharacter role="D" :pose="poseOf('D')" /><b>피고</b>
      </div>
    </div>
    <div class="announce">
      <div v-if="step < 4" class="countdown" aria-hidden="true">
        <p v-if="step === 0">판결을 선고하겠습니다</p>
        <template v-else><span v-for="n in step" :key="n">탕!</span></template>
      </div>
      <div v-else class="result">
        <small>AI 판사의 판단</small>
        <strong>{{ rulingLabel(ruling) }}</strong>
      </div>
      <div v-if="step >= LAST" class="jury-result">
        <template v-if="juryCount">
          <p>
            <span :class="['match', { same: verdict.isMatched }]">{{
              verdict.isMatched ? "일치" : "엇갈림"
            }}</span>배심원 {{ juryCount }}명의 판단은
            <b>{{ rulingLabel(jury.result) }}</b>
          </p>
          <div class="bar">
            <JuryBar :p="jury.P || 0" :d="jury.D || 0" :s="jury.SETTLE || 0" />
          </div>
        </template>
        <p v-else>이 재판에는 배심원 의견이 없었습니다.</p>
      </div>
    </div>
    <div class="reveal-actions">
      <button v-if="step < LAST" class="text-button" @click="skip">
        바로 결과 보기
      </button>
      <template v-else
        ><AppButton variant="metal" trailing="down" @click="emit('read')"
          >판결 이유 읽기</AppButton
        ><button v-if="!reduced" class="text-button" @click="play">
          선고 다시 보기
        </button></template
      >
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
  width: min(100%, 520px);
  min-height: 176px;
  padding-top: 26px;
}
.countdown p {
  font-size: 1.25rem;
  font-weight: 700;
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
.jury-result {
  width: 100%;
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
  gap: 6px 16px;
  min-height: 46px;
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
