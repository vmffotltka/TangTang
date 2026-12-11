<script setup>
// 탕탕 로고 - 의사봉. strike 가 켜지면(또는 부모에 hover 하면) 두 번 "탕탕" 내리칩니다.
defineProps({ strike: { type: Boolean, default: false } });
</script>

<template>
  <svg
    :class="['gavel-mark', { strike }]"
    viewBox="0 0 48 48"
    aria-hidden="true"
  >
    <rect class="block" x="4" y="37" width="22" height="6" rx="2" />
    <g class="gavel">
      <g transform="translate(19 17) rotate(-45)">
        <rect class="handle" x="-2.2" y="4" width="4.4" height="25" rx="2.2" />
        <rect class="head" x="-12" y="-6" width="24" height="12" rx="3" />
        <rect class="band" x="-8.5" y="-6" width="2.6" height="12" />
        <rect class="band" x="5.9" y="-6" width="2.6" height="12" />
      </g>
    </g>
  </svg>
</template>

<style scoped>
.gavel-mark {
  display: block;
  width: 100%;
  height: 100%;
  overflow: visible;
}
.block,
.head,
.handle {
  fill: currentColor;
}
.band {
  fill: var(--band, rgba(0, 0, 0, 0.22));
}
.gavel {
  transform-box: view-box;
  transform-origin: 39px 37px;
  transform: rotate(10deg);
}
.strike .gavel,
:global(.gavel-host:hover) .gavel {
  animation: tangtang 0.62s var(--ease) both;
}
@keyframes tangtang {
  0% {
    transform: rotate(10deg);
  }
  18% {
    transform: rotate(-6deg);
  }
  34% {
    transform: rotate(16deg);
  }
  52% {
    transform: rotate(-6deg);
  }
  100% {
    transform: rotate(10deg);
  }
}
@media (prefers-reduced-motion: reduce) {
  .gavel {
    animation: none !important;
  }
}
</style>
