<script setup>
/**
 * 배심원석 - 법정 앞줄에서 뒤통수로 보이는 배심원들. 말하는 쪽으로 고개를 돌리고,
 * 라운드가 바뀌어 "탕!" 할 때는 웅성거립니다. 장식이라 화면 읽기에서는 뺍니다.
 */
import { computed } from "vue";

const props = defineProps({
  /** 지금 말하는 쪽 - P · D · J · null */
  active: { type: String, default: null },
  /** 라운드 제목처럼 웅성거릴 순간이면 그 장면 키 (바뀔 때마다 다시 웅성) */
  stir: { type: String, default: "" },
  /** 표지 화면처럼 아직 재판 전이면 고개를 두리번거립니다. */
  waiting: Boolean,
});

// 사람마다 머리 모양 · 색 · 앉은키를 조금씩 다르게 - 같은 실루엣이 줄지어 있으면 인형처럼 보입니다.
const JURORS = [
  { x: 34, hair: "#2b2118", shirt: "#5d7a6c", style: "short", h: 0 },
  { x: 86, hair: "#4a3424", shirt: "#8a7a5c", style: "bun", h: 4 },
  { x: 138, hair: "#1d1a17", shirt: "#47615a", style: "cap", h: -2 },
  { x: 190, hair: "#6b5440", shirt: "#7d6a58", style: "long", h: 3 },
  { x: 242, hair: "#24201c", shirt: "#55705f", style: "short", h: -1 },
  { x: 294, hair: "#3d2c20", shirt: "#6f6a60", style: "pony", h: 2 },
  { x: 346, hair: "#8a8580", shirt: "#4f665d", style: "short", h: 0 },
];

/** 원고(왼쪽) · 피고(오른쪽) 쪽으로 고개를 돌리는 정도 */
const turn = computed(() =>
  props.active === "P" ? -1 : props.active === "D" ? 1 : 0,
);
</script>

<template>
  <div
    :class="['gallery', { waiting, stirring: !!stir }]"
    :style="{ '--turn': turn }"
    aria-hidden="true"
  >
    <Transition name="murmur">
      <span v-if="stir" :key="stir" class="murmur">웅성웅성</span>
    </Transition>
    <svg viewBox="0 0 380 92" preserveAspectRatio="xMidYMax meet">
      <g
        v-for="(j, i) in JURORS"
        :key="i"
        class="juror"
        :style="{ '--i': i, '--x': `${j.x}px` }"
      >
        <g class="sway">
          <!-- 어깨 -->
          <path
            :fill="j.shirt"
            :d="`M${j.x - 24} 92c1-18 9-28 24-${30 + j.h}c15 ${2 - j.h} 23 12 24 30Z`"
          />
          <g class="head" :style="{ '--y': `${44 - j.h}px` }">
            <!-- 뒤통수 -->
            <circle :cx="j.x" :cy="44 - j.h" r="15" :fill="j.hair" />
            <ellipse
              class="ear"
              :cx="j.x - 14.5"
              :cy="47 - j.h"
              rx="3"
              ry="4.5"
            />
            <ellipse
              class="ear"
              :cx="j.x + 14.5"
              :cy="47 - j.h"
              rx="3"
              ry="4.5"
            />
            <circle
              v-if="j.style === 'bun'"
              :cx="j.x"
              :cy="26 - j.h"
              r="7"
              :fill="j.hair"
            />
            <path
              v-else-if="j.style === 'long'"
              :fill="j.hair"
              :d="`M${j.x - 15} ${44 - j.h}c0 14 2 22 6 26h18c4-4 6-12 6-26Z`"
            />
            <path
              v-else-if="j.style === 'pony'"
              :fill="j.hair"
              :d="`M${j.x - 3} ${52 - j.h}c-2 8 0 14 3 18 3-4 5-10 3-18Z`"
            />
            <path
              v-else-if="j.style === 'cap'"
              class="cap"
              :d="`M${j.x - 16} ${42 - j.h}a16 15 0 0 1 32 0Z`"
            />
          </g>
        </g>
      </g>
      <!-- 난간 -->
      <rect class="rail" x="0" y="78" width="380" height="14" rx="3" />
    </svg>
    <small class="sign">배심원석</small>
  </div>
</template>

<style scoped>
.gallery {
  position: absolute;
  left: 50%;
  bottom: 0;
  width: min(46%, 420px);
  translate: -50%;
  pointer-events: none;
}
svg {
  display: block;
  width: 100%;
  overflow: visible;
}
.ear {
  fill: #c99c7a;
}
.cap {
  fill: #3e5c50;
}
.rail {
  fill: var(--brown-2, #15372b);
  stroke: var(--gold, #a99166);
  stroke-width: 2;
}
.sign {
  position: absolute;
  left: 50%;
  bottom: 1px;
  translate: -50%;
  font-size: 0.66rem;
  letter-spacing: 0.2em;
  color: var(--gold-2, #d8c29e);
  opacity: 0.85;
  white-space: nowrap;
}
.juror {
  transform-box: fill-box;
}
/* 앉은 채로 조금씩 들썩 - 사람마다 박자가 다릅니다. */
.sway {
  transform-box: fill-box;
  transform-origin: 50% 100%;
  animation: breathe calc(3.2s + var(--i) * 0.37s) ease-in-out infinite;
  animation-delay: calc(var(--i) * -0.9s);
}
/* 말하는 쪽으로 고개를 돌립니다 - 앞사람부터 차례로. */
.head {
  transform-box: fill-box;
  transform-origin: 50% 90%;
  transform: translateX(calc(var(--turn) * 3px))
    rotate(calc(var(--turn) * 11deg));
  transition: transform 0.55s var(--ease, ease) calc(var(--i) * 45ms);
}
.waiting .head {
  animation: look calc(4s + var(--i) * 0.5s) ease-in-out infinite;
  animation-delay: calc(var(--i) * -1.3s);
}
.stirring .juror {
  animation: hop 0.5s var(--ease, ease) calc(var(--i) * 40ms) both;
}
.murmur {
  position: absolute;
  left: 50%;
  bottom: 88%;
  translate: -50%;
  padding: 3px 10px;
  border-radius: 999px;
  background: #fff;
  color: var(--ink, #1c3029);
  font-size: 0.72rem;
  font-weight: 700;
  white-space: nowrap;
  box-shadow: 0 4px 10px #0004;
}
.murmur-enter-active {
  animation: pop-up 0.35s var(--ease, ease) both;
}
.murmur-leave-active {
  transition: opacity 0.4s;
}
.murmur-leave-to {
  opacity: 0;
}
@keyframes breathe {
  0%,
  100% {
    transform: translateY(0);
  }
  50% {
    transform: translateY(-1.6px);
  }
}
@keyframes look {
  0%,
  100% {
    transform: rotate(0);
  }
  30% {
    transform: rotate(-10deg) translateX(-2px);
  }
  65% {
    transform: rotate(9deg) translateX(2px);
  }
}
@keyframes hop {
  0%,
  100% {
    transform: translateY(0);
  }
  40% {
    transform: translateY(-7px);
  }
}
@keyframes pop-up {
  from {
    opacity: 0;
    transform: translateY(6px) scale(0.85);
  }
}
@media (max-width: 560px) {
  .gallery {
    width: 40%;
  }
  .sign,
  .murmur {
    display: none;
  }
}
@media (prefers-reduced-motion: reduce) {
  .sway,
  .waiting .head,
  .stirring .juror {
    animation: none;
  }
  .head {
    transition: none;
  }
}
</style>
