<script setup>
import { onMounted, onBeforeUnmount, ref, useId } from "vue";
const props = defineProps({ strike: { type: Boolean, default: false } });
const head = ref(null);
const metalId = `gavel-metal-${useId()}`;
let animation, preference, observer;
function knock() {
  if (!head.value || preference?.matches) return;
  animation?.cancel();
  animation = head.value.animate(
    [
      { transform: "rotate(10deg)", offset: 0 },
      { transform: "rotate(-6deg)", offset: 0.18 },
      { transform: "rotate(16deg)", offset: 0.34 },
      { transform: "rotate(-6deg)", offset: 0.52 },
      { transform: "rotate(10deg)", offset: 1 },
    ],
    { duration: 620, easing: "cubic-bezier(0.2, 0.8, 0.2, 1)" },
  );
}
function cancelMotion() {
  if (preference.matches) animation?.cancel();
}
onMounted(() => {
  preference = window.matchMedia("(prefers-reduced-motion: reduce)");
  preference.addEventListener("change", cancelMotion);
  if (props.strike && typeof IntersectionObserver !== "undefined") {
    observer = new IntersectionObserver((entries) => {
      if (!entries.some((entry) => entry.isIntersecting)) return;
      knock();
      observer.disconnect();
    });
    observer.observe(head.value.ownerSVGElement);
  } else if (props.strike) knock();
});
onBeforeUnmount(() => {
  animation?.cancel();
  observer?.disconnect();
  preference?.removeEventListener("change", cancelMotion);
});
defineExpose({ knock });
</script>

<template>
  <svg class="gavel-mark" viewBox="0 0 48 48" aria-hidden="true">
    <defs>
      <linearGradient :id="metalId" x1="0" y1="0" x2="1" y2="1">
        <stop offset="0" stop-color="var(--gavel-light, #ecf2ee)" />
        <stop offset="0.38" stop-color="var(--gavel-mid, #a3b4a9)" />
        <stop offset="0.53" stop-color="var(--gavel-light, #ecf2ee)" />
        <stop offset="1" stop-color="var(--gavel-dark, #71887b)" />
      </linearGradient>
    </defs>
    <g :fill="`url(#${metalId})`">
      <rect class="block" x="4" y="37" width="22" height="6" rx="2" />
      <g ref="head" class="gavel">
        <g transform="translate(19 17) rotate(-45)">
          <rect
            class="handle"
            x="-2.2"
            y="4"
            width="4.4"
            height="25"
            rx="2.2"
          />
          <rect class="head" x="-12" y="-6" width="24" height="12" rx="3" />
          <rect class="band" x="-8.5" y="-6" width="2.6" height="12" />
          <rect class="band" x="5.9" y="-6" width="2.6" height="12" />
        </g>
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
.band {
  fill: var(--band, rgba(0, 0, 0, 0.22));
}
.gavel {
  transform-box: view-box;
  transform-origin: 39px 37px;
  transform: rotate(10deg);
}
</style>
