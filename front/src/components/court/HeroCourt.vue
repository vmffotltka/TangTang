<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from "vue";
import CourtCharacter from "./CourtCharacter.vue";
import GavelMark from "@/components/GavelMark.vue";
import AnimatedScales from "@/components/AnimatedScales.vue";

/**
 * 홈 첫 화면 - 원고 · 피고 · 판사가 짧은 다툼을 주고받는 법정. 내용은 예시입니다.
 * 판사석 저울은 말하는 쪽으로 기울고, 판사가 말하면 다시 수평이 됩니다.
 */
const LINES = [
  ["P", "빌려준 우산, 세\u00a0달째 안 돌아와요."],
  ["D", "비 맞길래 그냥 준 거 아니었어요?"],
  ["J", "탕탕! 정숙하세요."],
  ["P", "마지막 치킨 다리를 말도 없이 먹었어요."],
  ["D", "식는 걸 구해준 겁니다."],
  ["J", "탕탕! 증거를 보여주세요."],
  ["P", "새벽 두 시에 세탁기라뇨."],
  ["D", "그때 퇴근하는걸요!"],
  ["J", "탕탕! 양쪽 다 들어봅시다."],
];
const step = ref(0),
  gavel = ref(null);
const who = computed(() => LINES[step.value][0]);
const lean = computed(() => ({ P: -1, D: 1 })[who.value] ?? 0);
let timer;
onMounted(() => {
  if (window.matchMedia?.("(prefers-reduced-motion: reduce)").matches) return;
  timer = setInterval(() => {
    step.value = (step.value + 1) % LINES.length;
    if (who.value === "J") gavel.value?.knock();
  }, 3000);
});
onBeforeUnmount(() => clearInterval(timer));
</script>
<template>
  <div class="hero-court" :data-who="who" aria-hidden="true">
    <div class="seat judge">
      <CourtCharacter role="J" :talking="who === 'J'" />
      <div class="bench"><GavelMark ref="gavel" /></div>
    </div>
    <AnimatedScales :lean="lean" class="court-scales" />
    <div v-for="side in ['P', 'D']" :key="side" :class="['seat', side]">
      <CourtCharacter :role="side" :talking="who === side" pose="point" />
      <div class="podium">{{ side === "P" ? "원고" : "피고" }}</div>
    </div>
    <p :key="step" class="speech">{{ LINES[step][1] }}</p>
  </div>
</template>
<style scoped>
.hero-court {
  --seat: clamp(124px, min(19vw, 33svh), 250px);
  position: relative;
  width: 100%;
  min-height: calc(var(--seat) * 1.55);
}
.seat {
  position: absolute;
  bottom: 0;
  width: var(--seat);
  filter: brightness(0.86) saturate(0.85);
  transition: filter 0.3s;
}
.seat > .character {
  margin-bottom: -1px;
}
[data-who="J"] .judge,
[data-who="P"] .P,
[data-who="D"] .D {
  filter: none;
}
.P {
  left: 6%;
}
.D {
  right: 6%;
}
.judge {
  left: 50%;
  translate: -50%;
}
.bench,
.podium {
  background: #23493b;
  border-top: 6px solid var(--gold-2);
  border-radius: 8px 8px 0 0;
}
.bench {
  position: relative;
  width: 200%;
  height: calc(var(--seat) * 0.5);
  margin-left: -50%;
}
.bench .gavel-mark {
  position: absolute;
  right: 12%;
  bottom: calc(100% + 4px);
  width: calc(var(--seat) * 0.27);
  height: auto;
  --gavel-light: #ecd6ac;
  --gavel-mid: #ecd6ac;
  --gavel-dark: #c4a671;
}
/* 판사석 왼쪽 위 - 판사보다 앞, 원고 · 피고보다 뒤 */
.hero-court .court-scales {
  --tilt: 9deg;
  position: absolute;
  left: calc(50% - var(--seat) * 1.02);
  bottom: calc(var(--seat) * 0.46);
  width: calc(var(--seat) * 0.72);
}
.podium {
  width: 124%;
  margin-left: -12%;
  padding: 10px 0 18px;
  font-size: 1.05rem;
  font-weight: 800;
  text-align: center;
}
.speech {
  position: absolute;
  bottom: calc(var(--seat) * 1.36);
  width: max-content;
  max-width: 250px;
  text-wrap: balance;
  text-align: center;
  padding: 13px 18px;
  border-radius: 18px;
  background: #fff;
  color: var(--ink);
  font-size: 1.05rem;
  font-weight: 700;
  line-height: 1.45;
  word-break: keep-all;
  animation: say 0.32s var(--ease) both;
}
.speech::after {
  content: "";
  position: absolute;
  top: 100%;
  left: 50%;
  margin-left: -10px;
  border: solid transparent;
  border-width: 13px 10px 0;
  border-top-color: #fff;
}
[data-who="P"] .speech {
  left: calc(6% + var(--seat) * 0.5);
  translate: -42%;
}
[data-who="D"] .speech {
  right: calc(6% + var(--seat) * 0.5);
  translate: 42%;
}
[data-who="J"] .speech {
  left: calc(50% + var(--seat) * 0.5);
  bottom: calc(var(--seat) * 1);
}
[data-who="J"] .speech::after {
  top: 50%;
  left: 0;
  margin: -10px 0 0 -12px;
  border-width: 10px 13px 10px 0;
  border-color: transparent #fff transparent transparent;
}
/* 화면이 낮으면 빈 벽이 거의 없어 점처럼 작아지므로 숨김 */
@media (max-width: 800px) and (max-height: 650px) {
  .hero-court .court-scales {
    display: none;
  }
}
@keyframes say {
  from {
    opacity: 0;
    transform: translateY(10px) scale(0.92);
  }
}
@media (max-width: 800px) {
  .hero-court {
    --seat: clamp(118px, min(40vw, 21svh), 240px);
    min-height: calc(var(--seat) * 2.2);
  }
  .P {
    left: 2%;
  }
  .D {
    right: 2%;
  }
  .bench {
    width: 170%;
    height: calc(var(--seat) * 0.72);
    margin-left: -35%;
  }
  /* 좁은 화면에선 판사석 옆이 원고에 가려지니, 버튼과 말풍선 사이 빈 벽에 남는 높이만큼 */
  .hero-court .court-scales {
    top: 0;
    bottom: calc(var(--seat) * 1.78 + 64px);
    left: 50%;
    width: auto;
    max-height: 130px;
    margin-block: auto;
    translate: -50%;
  }
  .speech,
  [data-who="J"] .speech {
    bottom: calc(var(--seat) * 1.78);
    max-width: min(290px, 78vw);
    font-size: 1rem;
  }
  [data-who="P"] .speech {
    left: 3%;
    translate: none;
  }
  [data-who="D"] .speech {
    right: 3%;
    translate: none;
  }
  [data-who="P"] .speech::after {
    left: calc(var(--seat) * 0.45);
  }
  [data-who="D"] .speech::after {
    left: auto;
    right: calc(var(--seat) * 0.45);
  }
  [data-who="J"] .speech {
    left: 50%;
    translate: -50%;
  }
  [data-who="J"] .speech::after {
    top: 100%;
    left: 50%;
    margin: 0 0 0 -10px;
    border-width: 13px 10px 0;
    border-color: #fff transparent transparent;
  }
}
</style>
