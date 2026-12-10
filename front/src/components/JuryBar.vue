<script setup>
import { computed } from 'vue'
import { percent } from '@/utils/format'

/** 배심원 평결 막대 - P(원고) · D(피고) · SETTLE(화해) */
const props = defineProps({ p: { type: Number, default: 0 }, d: { type: Number, default: 0 }, s: { type: Number, default: 0 } })
const total = computed(() => props.p + props.d + props.s)
const parts = computed(() => [
  { key: 'p', label: '원고 승', n: props.p, color: 'var(--p)' },
  { key: 'd', label: '피고 승', n: props.d, color: 'var(--d)' },
  { key: 's', label: '화해 권고', n: props.s, color: 'var(--s)' },
])
</script>

<template>
  <div class="jury">
    <div class="bar" role="img" :aria-label="parts.map((x) => `${x.label} ${x.n}명`).join(', ')">
      <span v-for="x in parts" :key="x.key" :style="{ width: percent(x.n, total) + '%', background: x.color }" />
    </div>
    <div class="legend small">
      <span v-for="x in parts" :key="x.key"><i :style="{ background: x.color }" />{{ x.label }} <b>{{ x.n }}</b>명 ({{ percent(x.n, total) }}%)</span>
    </div>
  </div>
</template>

<style scoped>
.bar { display: flex; height: 14px; border-radius: 999px; overflow: hidden; background: var(--paper-2); gap: 2px; }
.bar span { transition: width 0.4s ease; }
.legend { display: flex; gap: 14px; flex-wrap: wrap; margin-top: 8px; color: var(--ink-2); }
.legend i { display: inline-block; width: 10px; height: 10px; border-radius: 3px; margin-right: 5px; vertical-align: -1px; }
</style>
