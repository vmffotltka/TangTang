<template>
  <div
    class="justice-scales"
    role="img"
    aria-label="천천히 균형을 잡는 은색 저울"
  >
    <img
      class="scale-stand"
      src="/images/justice-scales.png"
      alt=""
      width="1254"
      height="1254"
    />
    <div class="scale-assembly">
      <img
        class="scale-beam"
        src="/images/justice-scales.png"
        alt=""
        width="1254"
        height="1254"
      /><img
        class="scale-pan scale-left"
        src="/images/justice-scales.png"
        alt=""
        width="1254"
        height="1254"
      /><img
        class="scale-pan scale-right"
        src="/images/justice-scales.png"
        alt=""
        width="1254"
        height="1254"
      />
    </div>
  </div>
</template>
<style scoped>
.justice-scales {
  position: relative;
  aspect-ratio: 1;
  width: 100%;
}
.justice-scales::after {
  content: "";
  position: absolute;
  bottom: 3.8%;
  left: 28%;
  width: 44%;
  height: 5%;
  border-radius: 50%;
  background: radial-gradient(
    ellipse,
    #020a06e6 0%,
    #07170f99 35%,
    transparent 72%
  );
  filter: blur(5px);
  z-index: 0;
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
    will-change: auto;
  }
}
</style>
