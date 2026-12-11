<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from "vue";
import { percent } from "@/utils/format";

/** 배심원 평결 막대 - P(원고) · D(피고) · SETTLE(화해) */
const props = defineProps({
  p: { type: Number, default: 0 },
  d: { type: Number, default: 0 },
  s: { type: Number, default: 0 },
});
const total = computed(() => props.p + props.d + props.s);
// 처음엔 0 에서 시작해 실제 비율까지 차오릅니다.
const ready = ref(false);
const root = ref(null);
let io = null;
onMounted(() => {
  if (typeof IntersectionObserver === "undefined") return (ready.value = true);
  io = new IntersectionObserver(
    ([e]) => {
      if (!e.isIntersecting) return;
      ready.value = true;
      io.disconnect();
    },
    { threshold: 0.4 },
  );
  io.observe(root.value);
});
onBeforeUnmount(() => io?.disconnect());
const parts = computed(() => [
  { key: "p", label: "원고 승", n: props.p, color: "var(--p)" },
  { key: "d", label: "피고 승", n: props.d, color: "var(--d)" },
  { key: "s", label: "화해 권고", n: props.s, color: "var(--s)" },
]);
</script>

<template>
  <div ref="root" class="jury">
    <div
      class="bar"
      role="img"
      :aria-label="parts.map((x) => `${x.label} ${x.n}명`).join(', ')"
    >
      <span
        v-for="x in parts"
        :key="x.key"
        :style="{
          width: (ready ? percent(x.n, total) : 0) + '%',
          background: x.color,
        }"
      />
    </div>
    <div class="legend small">
      <span v-for="x in parts" :key="x.key"
        ><i :style="{ background: x.color }" />{{ x.label }} <b>{{ x.n }}</b>명
        ({{ percent(x.n, total) }}%)</span
      >
    </div>
  </div>
</template>

<style scoped>
.bar {
  display: flex;
  height: 14px;
  border-radius: 999px;
  overflow: hidden;
  background: var(--paper-2);
  gap: 2px;
}
.bar span {
  transition: width 1.2s var(--ease);
}
.bar span:nth-child(2) {
  transition-delay: 0.1s;
}
.bar span:nth-child(3) {
  transition-delay: 0.2s;
}
.legend {
  display: flex;
  gap: 14px;
  flex-wrap: wrap;
  margin-top: 8px;
  color: var(--ink-2);
}
.legend i {
  display: inline-block;
  width: 10px;
  height: 10px;
  border-radius: 3px;
  margin-right: 5px;
  vertical-align: -1px;
}
</style>
