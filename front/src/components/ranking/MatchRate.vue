<script setup>
/** 랭킹 - AI 판사와 배심원 다수 의견이 같은 결론을 낸 비율 (선고된 1심 기준) */
import { computed, onMounted, ref } from "vue";
import CategoryMark from "@/components/CategoryMark.vue";
import { categoryColor } from "@/utils/category";

const props = defineProps({ match: { type: Object, required: true } });

const total = computed(() => props.match.overall?.total || 0);
const matched = computed(() => props.match.overall?.matched || 0);
const rate = computed(() =>
  total.value ? Math.round((matched.value / total.value) * 100) : 0,
);
const rows = computed(() =>
  [...(props.match.byCategory || [])]
    .map((m) => ({ ...m, pct: Math.round((m.rate || 0) * 100) }))
    .sort((a, b) => b.pct - a.pct || b.total - a.total),
);
const split = computed(() => {
  const r = rows.value.filter((m) => m.total >= 2);
  return r.length > 1 ? r[r.length - 1] : null;
});

/** 원 그래프와 숫자를 0 에서부터 채웁니다 */
const shown = ref(0);
const R = 52,
  CIRC = 2 * Math.PI * R;
onMounted(() => {
  if (matchMedia("(prefers-reduced-motion: reduce)").matches) {
    shown.value = rate.value;
    return;
  }
  const start = performance.now();
  const step = (t) => {
    const k = Math.min(1, (t - start) / 1100);
    shown.value = Math.round(rate.value * (1 - Math.pow(1 - k, 3)));
    if (k < 1) requestAnimationFrame(step);
  };
  requestAnimationFrame(step);
});
</script>

<template>
  <section class="card match">
    <p class="eyebrow">AI 판사 vs 배심원</p>
    <h2>AI 판사의 판결, 사람들의 상식과 얼마나 같을까요?</h2>
    <p class="muted lead">
      선고된 재판마다 AI 판사의 판결과 배심원 다수 의견을 비교했어요. 둘이
      엇갈린 재판은 그만큼 판단이 어려웠다는 뜻이에요.
    </p>

    <div v-if="total" class="hero">
      <svg
        viewBox="0 0 120 120"
        class="ring"
        role="img"
        :aria-label="`일치율 ${rate}%`"
      >
        <circle class="track" cx="60" cy="60" :r="R" />
        <circle
          class="value"
          cx="60"
          cy="60"
          :r="R"
          :stroke-dasharray="CIRC"
          :stroke-dashoffset="CIRC * (1 - shown / 100)"
        />
        <text x="60" y="62" class="pct">{{ shown }}%</text>
        <text x="60" y="82" class="cap">같은 판단</text>
      </svg>
      <div class="facts">
        <p>
          <b>{{ total }}건</b> 중 <b class="same">{{ matched }}건</b>에서 같은
          결론
        </p>
        <p>
          <b class="diff">{{ total - matched }}건</b>은 AI와 배심원이 엇갈렸어요
        </p>
        <p v-if="split" class="note">
          <CategoryMark :name="split.category" class="mark" />
          가장 많이 엇갈린 분야는
          <b :style="{ color: categoryColor(split.category) }">{{
            split.category
          }}</b>
          ({{ split.pct }}%)
        </p>
      </div>
    </div>
    <p v-else class="muted">아직 선고된 재판이 없어요.</p>

    <ul v-if="rows.length" class="bars">
      <li
        v-for="(m, i) in rows"
        :key="m.category"
        v-reveal="i"
        :style="{ '--cat': categoryColor(m.category) }"
      >
        <span class="name"
          ><CategoryMark :name="m.category" class="mark" />{{
            m.category
          }}</span
        >
        <span class="track"><i :style="{ width: `${m.pct}%` }" /></span>
        <span class="num"
          >{{ m.pct }}% <small>{{ m.matched }}/{{ m.total }}</small></span
        >
      </li>
    </ul>
  </section>
</template>

<style scoped>
.match h2 {
  margin: 2px 0 6px;
  font-size: 1.25rem;
}
.eyebrow {
  margin: 0;
  font-size: 0.78rem;
  font-weight: 750;
  color: #a8812f;
}
.lead {
  margin: 0;
  font-size: 0.9rem;
  line-height: 1.6;
}
.hero {
  display: flex;
  align-items: center;
  gap: 28px;
  margin: 22px 0 8px;
  padding: 18px 22px;
  border-radius: 18px;
  background: var(--gold-soft);
}
.ring {
  width: 132px;
  height: 132px;
  flex: none;
}
.ring circle {
  fill: none;
  stroke-width: 12;
}
.ring .track {
  stroke: #fff;
}
.ring .value {
  stroke: var(--brown);
  stroke-linecap: round;
  transform: rotate(-90deg);
  transform-origin: 60px 60px;
}
.ring .pct {
  text-anchor: middle;
  font-size: 26px;
  font-weight: 850;
  fill: var(--ink);
  font-variant-numeric: tabular-nums;
}
.ring .cap {
  text-anchor: middle;
  font-size: 10px;
  fill: var(--muted);
}
.facts p {
  margin: 4px 0;
}
.same {
  color: var(--brown);
}
.diff {
  color: #b23a24;
}
.note {
  display: flex;
  align-items: center;
  gap: 6px;
  margin-top: 10px !important;
  font-size: 0.88rem;
  color: var(--muted);
}
.mark {
  width: 22px;
  height: 22px;
  flex: none;
}
.bars {
  list-style: none;
  margin: 18px 0 0;
  padding: 0;
  display: flex;
  flex-direction: column;
  gap: 12px;
}
.bars li {
  display: grid;
  grid-template-columns: 78px 1fr 86px;
  gap: 12px;
  align-items: center;
}
.name {
  display: flex;
  align-items: center;
  gap: 6px;
  font-weight: 700;
  font-size: 0.9rem;
}
.track {
  height: 12px;
  border-radius: 99px;
  background: var(--paper-2);
  overflow: hidden;
}
.track i {
  display: block;
  height: 100%;
  border-radius: inherit;
  background: var(--cat);
  transform-origin: left;
  animation: grow 1s var(--ease) both;
}
.num {
  white-space: nowrap;
  font-weight: 800;
  font-variant-numeric: tabular-nums;
}
.num small {
  margin-left: 4px;
  font-weight: 500;
  color: var(--muted);
}
@keyframes grow {
  from {
    transform: scaleX(0);
  }
}
@media (max-width: 640px) {
  .hero {
    flex-direction: column;
    align-items: flex-start;
    gap: 12px;
  }
  .bars li {
    grid-template-columns: 64px 1fr auto;
    gap: 8px;
  }
}
@media (prefers-reduced-motion: reduce) {
  .track i {
    animation: none;
  }
}
</style>
