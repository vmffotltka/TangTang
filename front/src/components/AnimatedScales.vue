<script setup>
/**
 * 저울 한 장을 기둥 · 저울대 · 접시로 잘라 움직이는 저울 (master 의 팀원 저울을 이어 씀).
 * lean 이 없으면 천천히 균형을 잡고, -1 · 0 · 1 을 주면 그쪽 접시가 내려갑니다.
 */
const props = defineProps({
  lean: { type: Number, default: null },
  label: { type: String, default: "천천히 균형을 잡는 저울" },
});
const SRC = "/images/justice-scales.webp";
</script>
<template>
  <div
    class="justice-scales"
    :class="{ leaning: props.lean !== null }"
    :style="props.lean !== null ? { '--lean': props.lean } : null"
    role="img"
    :aria-label="props.label"
  >
    <img class="scale-stand" :src="SRC" alt="" width="800" height="800" />
    <div class="scale-assembly">
      <img class="scale-beam" :src="SRC" alt="" width="800" height="800" /><img
        class="scale-pan scale-left"
        :src="SRC"
        alt=""
        width="800"
        height="800"
      /><img
        class="scale-pan scale-right"
        :src="SRC"
        alt=""
        width="800"
        height="800"
      />
    </div>
  </div>
</template>
<style scoped>
.justice-scales {
  --tilt: 7deg;
  position: relative;
  aspect-ratio: 1;
  width: 100%;
  /* 은색 원본을 판사석 금색 · 법정 휘장 색에 맞춘 황동 톤 */
  filter: sepia(0.75) saturate(1.5) brightness(1.08) hue-rotate(-8deg)
    drop-shadow(0 6px 10px #04100b80);
}
.justice-scales img,
.scale-assembly {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  object-fit: contain;
  pointer-events: none;
}
.scale-stand {
  z-index: 2;
  clip-path: polygon(
    46% 0,
    54% 0,
    54% 79%,
    70% 86%,
    70% 100%,
    30% 100%,
    30% 86%,
    46% 79%
  );
}
.scale-assembly {
  z-index: 1;
  will-change: transform;
  transform-origin: 50% 26.8%;
  animation: balance 8s ease-in-out infinite;
}
.scale-beam {
  clip-path: inset(22% 0 70.6% 0);
}
.scale-left {
  clip-path: inset(29% 64% 28% 0);
  transform-origin: 21.2% 29%;
}
.scale-right {
  clip-path: inset(29% 0 28% 64%);
  transform-origin: 78.7% 29%;
}
.scale-pan {
  will-change: transform;
  animation: counterbalance 8s ease-in-out infinite;
}
/* 말하는 쪽으로 기울기 - 접시는 늘 아래로 매달리게 반대로 돌림 */
.leaning .scale-assembly,
.leaning .scale-pan {
  animation: none;
  transition: transform 0.9s cubic-bezier(0.34, 1.4, 0.5, 1);
}
.leaning .scale-assembly {
  transform: rotate(calc(var(--lean) * var(--tilt)));
}
.leaning .scale-pan {
  transform: rotate(calc(var(--lean) * var(--tilt) * -1));
}
@keyframes balance {
  0%,
  100% {
    transform: rotate(0);
  }
  25% {
    transform: rotate(3deg);
  }
  50% {
    transform: rotate(0);
  }
  75% {
    transform: rotate(-3deg);
  }
}
@keyframes counterbalance {
  0%,
  100% {
    transform: rotate(0);
  }
  25% {
    transform: rotate(-3deg);
  }
  50% {
    transform: rotate(0);
  }
  75% {
    transform: rotate(3deg);
  }
}
@media (prefers-reduced-motion: reduce) {
  .scale-assembly,
  .scale-pan {
    animation: none;
    transition: none;
    will-change: auto;
  }
}
</style>
