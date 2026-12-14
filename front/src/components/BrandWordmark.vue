<script setup>
/** 로고 - 판사봉이 두 번 울리듯, 두 번째 '탕'이 더 크게 내려앉습니다. */
defineProps({ inverse: Boolean });
</script>
<template>
  <span :class="['brand-wordmark', { inverse }]"
    ><span class="sr-only">탕탕</span
    ><span class="strike first" aria-hidden="true">탕</span
    ><span class="strike second" aria-hidden="true"
      >탕<svg viewBox="0 0 20 20" class="impact">
        <path d="M3 12 1 3M9 11l4-9M12 17l7-4" /></svg></span
  ></span>
</template>
<style scoped>
.brand-wordmark {
  display: inline-flex;
  align-items: baseline;
  padding-right: 0.42em;
  color: var(--brown);
  font-weight: 900;
  letter-spacing: -0.04em;
  line-height: 1;
}
.inverse {
  color: #fff;
}
.strike {
  position: relative;
  display: inline-block;
  transform-origin: 20% 100%;
}
.second {
  font-size: 1.26em;
  rotate: 7deg;
  margin-left: -0.01em;
}
.impact {
  position: absolute;
  left: 92%;
  top: -0.2em;
  width: 0.42em;
  height: 0.42em;
  overflow: visible;
  fill: none;
  stroke: #c09a52;
  stroke-width: 3.6;
  stroke-linecap: round;
}
.inverse .impact {
  stroke: #ecd6ac;
}
.strike {
  animation: strike 0.42s var(--ease) both;
}
.second {
  animation-delay: 0.22s;
}
.impact path {
  stroke-dasharray: 12;
  animation: spark 0.3s 0.5s ease-out both;
}
:is(a:hover, a:focus-visible) > .brand-wordmark .strike {
  animation-name: strike-again;
}
@keyframes strike {
  from {
    opacity: 0;
    transform: translateY(-0.45em) scale(1.35);
  }
  60% {
    opacity: 1;
    transform: scale(1.08, 0.86);
  }
}
@keyframes strike-again {
  40% {
    transform: translateY(-0.22em);
  }
  70% {
    transform: scale(1.08, 0.86);
  }
}
@keyframes spark {
  from {
    stroke-dashoffset: 12;
  }
}
</style>
