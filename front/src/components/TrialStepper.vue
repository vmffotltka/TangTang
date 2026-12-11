<script setup>
import { computed } from "vue";

/** 사건이 지금 재판 몇 단계인지 - 현재 단계와 완료한 단계를 표시합니다. */
const props = defineProps({ status: { type: String, required: true } });
const STAGES = [
  { key: "FILED", label: "접수" },
  { key: "CONSULTING", label: "상담" },
  { key: "ARGUING", label: "변론" },
  { key: "DELIBERATING", label: "배심원 심리" },
  { key: "JUDGING", label: "판결" },
  { key: "SENTENCED", label: "선고" },
];
const current = computed(() => {
  const k = props.status === "RECESS" ? "JUDGING" : props.status;
  return Math.max(
    0,
    STAGES.findIndex((s) => s.key === k),
  );
});
const fill = computed(() => `${(current.value / (STAGES.length - 1)) * 100}%`);
</script>

<template>
  <p v-if="status === 'CLOSED'" class="muted small">
    합의 종료 · 판결 없이 재판을 마쳤습니다.
  </p>
  <ol
    v-else
    class="stepper"
    :aria-label="`재판 진행 ${current + 1}/${STAGES.length} 단계`"
  >
    <span class="rail" aria-hidden="true"
      ><span class="rail-fill" :style="{ width: fill }"
    /></span>
    <li
      v-for="(s, i) in STAGES"
      :key="s.key"
      :class="{ done: i < current, now: i === current }"
      :aria-current="i === current ? 'step' : undefined"
    >
      <span class="dot">{{ i < current ? "✓" : i + 1 }}</span>
      <span class="label">{{
        status === "RECESS" && i === current ? "휴정" : s.label
      }}</span>
    </li>
  </ol>
</template>

<style scoped>
.stepper {
  list-style: none;
  margin: 0;
  padding: 0;
  display: grid;
  grid-template-columns: repeat(6, 1fr);
  position: relative;
}
.rail {
  position: absolute;
  top: 13px;
  left: calc(100% / 12);
  right: calc(100% / 12);
  height: 3px;
  border-radius: 3px;
  background: linear-gradient(#c5ceca, #f5f7f6);
  overflow: hidden;
}
.rail-fill {
  display: block;
  height: 100%;
  background: var(--metal-dark);
  border-radius: 3px;
  animation: grow 0.9s var(--ease) both 0.15s;
}
@keyframes grow {
  from {
    width: 0;
  }
}
li {
  position: relative;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 6px;
}
.dot {
  width: 28px;
  height: 28px;
  border-radius: 50%;
  display: grid;
  place-items: center;
  font-size: 0.78rem;
  font-weight: 800;
  background: var(--metal-silver);
  border: 1px solid var(--metal-line);
  box-shadow: var(--metal-inset);
  color: var(--muted);
  transition: all var(--mid) var(--ease);
}
.label {
  font-size: 0.8rem;
  font-weight: 650;
  color: var(--muted);
  white-space: nowrap;
}
.done .dot {
  background: var(--metal-dark);
  border-color: var(--brown);
  color: #fff;
}
.done .label {
  color: var(--ink-2);
}
.now .dot {
  background: var(--metal-silver);
  border-color: #799082;
  color: var(--brown-2);
  box-shadow:
    var(--metal-inset),
    0 0 0 4px #23493b12;
}
.now .label {
  color: var(--seal);
}
@media (max-width: 520px) {
  .label {
    font-size: 0.7rem;
  }
  .dot {
    width: 24px;
    height: 24px;
  }
  .rail {
    top: 11px;
  }
}
</style>
