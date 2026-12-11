<script setup>
defineProps({ inverse: Boolean });
</script>
<template>
  <span :class="['brand-wordmark', { inverse }]"
    >탕탕<span class="wordmark-glint" aria-hidden="true">탕탕</span></span
  >
</template>
<style scoped>
.brand-wordmark {
  position: relative;
  display: inline-block;
  width: max-content;
  font-weight: 750;
  letter-spacing: -0.045em;
  color: #294b3c;
  background: linear-gradient(
    160deg,
    #142f22 12%,
    #567362 43%,
    #233f2e 56%,
    #54755e 83%
  );
  -webkit-background-clip: text;
  background-clip: text;
  -webkit-text-fill-color: transparent;
}
.brand-wordmark.inverse {
  color: #e2e9e3;
  background-image: linear-gradient(
    160deg,
    #fcfdfb 10%,
    #acbdb1 42%,
    #e4ece5 55%,
    #c7d5cb 88%
  );
}
.wordmark-glint {
  position: absolute;
  inset: 0;
  background: linear-gradient(
    110deg,
    transparent 40%,
    #ffffffd9 49%,
    #fff 50%,
    transparent 60%
  );
  background-size: 260% 100%;
  background-position: 180% 0;
  -webkit-background-clip: text;
  background-clip: text;
  -webkit-text-fill-color: transparent;
  pointer-events: none;
  animation: wordmark-light 8s ease-in-out infinite;
}
@keyframes wordmark-light {
  0%,
  65% {
    background-position: 180% 0;
  }
  88%,
  100% {
    background-position: -80% 0;
  }
}
@media (prefers-reduced-motion: reduce) {
  .wordmark-glint {
    animation: none;
    display: none;
  }
}
</style>
