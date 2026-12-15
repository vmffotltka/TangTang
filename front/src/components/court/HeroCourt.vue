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
      <div class="bench">
        <i v-for="n in 3" :key="n" class="panel" /><GavelMark ref="gavel" />
      </div>
    </div>
    <AnimatedScales :lean="lean" class="court-scales" />
    <div v-for="side in ['P', 'D']" :key="side" :class="['seat', side]">
      <CourtCharacter :role="side" :talking="who === side" pose="point" />
      <div class="podium">
        <span class="panel"
          ><b class="plate">{{ side === "P" ? "원고" : "피고" }}</b></span
        >
      </div>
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
/* 법정 사진과 같은 짙은 호두나무 + 저울과 같은 황동 테두리 */
.bench,
.podium {
  position: relative;
  display: flex;
  gap: 7%;
  border-radius: 4px 4px 0 0;
  background:
    linear-gradient(90deg, #0000004d, transparent 10% 90%, #0000004d),
    repeating-linear-gradient(
      90deg,
      #ffffff06 0 3px,
      transparent 3px 11px,
      #0000000f 11px 12px
    ),
    linear-gradient(#6b3b22, #4b2816 55%, #361c10);
  box-shadow:
    inset 0 -10px 18px #0000004d,
    0 -1px 0 #00000040;
}
/* 위쪽 황동 몰딩 */
.bench::before,
.podium::before {
  content: "";
  position: absolute;
  left: -2.5%;
  right: -2.5%;
  bottom: 100%;
  height: 9px;
  border-radius: 3px 3px 1px 1px;
  background: linear-gradient(#fbeec8, #dcb878 40%, #a77b3c 75%, #74511f);
  box-shadow: 0 3px 4px #00000073;
}
/* 움푹 들어간 판넬 */
.panel {
  flex: 1;
  display: grid;
  place-items: center;
  border-radius: 2px;
  background: linear-gradient(#00000038, #0000001a);
  box-shadow:
    inset 2px 2px 3px #00000080,
    inset -1px -1px 0 #ffffff1f,
    0 0 0 1px #d6ae6a26;
}
.bench {
  width: 200%;
  height: calc(var(--seat) * 0.5);
  margin-left: -50%;
  padding: calc(var(--seat) * 0.07) 6% calc(var(--seat) * 0.06);
}
.bench .gavel-mark {
  position: absolute;
  right: 12%;
  bottom: calc(100% + 4px);
  width: calc(var(--seat) * 0.27);
  height: auto;
  --gavel-light: #f3dca6;
  --gavel-mid: #c99a52;
  --gavel-dark: #8a5f27;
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
  padding: 10px 9% 14px;
}
.podium .panel {
  padding: 9px 0;
}
/* 황동 명패 */
.plate {
  padding: 3px 16px 4px;
  border-radius: 3px;
  background: linear-gradient(#fff3cf, #e2c27f 45%, #b38646 100%);
  box-shadow:
    inset 0 1px 0 #ffffffb3,
    inset 0 -1px 0 #7a541f80,
    0 2px 3px #00000080;
  color: #3b2410;
  font-size: 0.98rem;
  font-weight: 800;
  letter-spacing: 0.32em;
  text-indent: 0.32em;
  text-shadow: 0 1px 0 #fff6;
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
