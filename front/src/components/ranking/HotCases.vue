<script setup>
/** 랭킹 - 인기 재판. 상위 3건은 크게, 나머지는 열기 막대와 함께 목록으로 보여 줍니다. */
import { computed } from "vue";
import CategoryMark from "@/components/CategoryMark.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import { remaining, rulingLabel } from "@/utils/format";
import { categoryColor } from "@/utils/category";

const props = defineProps({ cases: { type: Array, default: () => [] } });

const top = computed(() => props.cases.slice(0, 3));
const rest = computed(() => props.cases.slice(3));
const hottest = computed(() => Math.max(1, ...props.cases.map((c) => heat(c))));
const voting = (c) =>
  c.status === "DELIBERATING" &&
  new Date(c.voteDeadline).getTime() > Date.now();
const liveCount = computed(() => props.cases.filter(voting).length);

/** 열기 - 관심 · 배심원 · 조회수를 섞은 값 (막대 길이용) */
function heat(c) {
  return (c.upCount || 0) * 3 + (c.voteCount || 0) * 4 + (c.viewCount || 0) / 5;
}
const heatPct = (c) => Math.max(8, Math.round((heat(c) / hottest.value) * 100));
const agree = (c) => {
  const up = c.upCount || 0,
    all = up + (c.downCount || 0);
  return all ? Math.round((up / all) * 100) : 0;
};
const to = (c) =>
  c.status === "SENTENCED"
    ? `/cases/${c.caseId}/verdict`
    : `/cases/${c.caseId}`;
const state = (c) =>
  voting(c)
    ? { live: true, text: `투표 중 · ${remaining(c.voteDeadline)}` }
    : c.ruling
      ? { live: false, text: `판결 ${rulingLabel(c.ruling)}` }
      : { live: false, text: "진행 중" };
const compact = (n) =>
  n >= 1000 ? `${(n / 1000).toFixed(1).replace(/\.0$/, "")}천` : `${n || 0}`;
</script>

<template>
  <div class="hot">
    <RouterLink v-if="liveCount" to="/cases" class="live-strip">
      <span class="dot" aria-hidden="true" />
      지금 배심원 투표가 열린 인기 재판 <b>{{ liveCount }}건</b>
      <span class="muted">로그인 없이도 한 표 보탤 수 있어요</span>
    </RouterLink>

    <div class="top3">
      <RouterLink
        v-for="(c, i) in top"
        :key="c.caseId"
        v-reveal="i"
        :to="to(c)"
        :class="['hot-card', `place-${i + 1}`]"
        :style="{ '--cat': categoryColor(c.category) }"
      >
        <div class="card-head">
          <span class="place" aria-label="순위">{{ i + 1 }}</span>
          <CategoryMark :name="c.category" class="mark" />
          <span class="cat">{{ c.category }}</span>
          <span :class="['state', { live: state(c).live }]">
            <span v-if="state(c).live" class="dot" aria-hidden="true" />{{
              state(c).text
            }}</span
          >
        </div>
        <p v-if="i === 0" class="flame">
          <span aria-hidden="true">🔥</span> 이번 주 가장 뜨거운 재판
        </p>
        <h3>{{ c.title }}</h3>
        <p class="summary">{{ c.summary }}</p>
        <div class="agree">
          <div class="agree-bar">
            <i :style="{ width: `${agree(c)}%` }" />
          </div>
          <span
            >흥미로워요 <b>{{ agree(c) }}%</b></span
          >
        </div>
        <dl class="stats">
          <div>
            <dt><AppIcon name="eye" :size="14" /> 조회</dt>
            <dd>{{ compact(c.viewCount) }}</dd>
          </div>
          <div>
            <dt><AppIcon name="people" :size="14" /> 배심원</dt>
            <dd>{{ c.voteCount || 0 }}명</dd>
          </div>
          <div>
            <dt>관심</dt>
            <dd>{{ c.upCount || 0 }}</dd>
          </div>
        </dl>
      </RouterLink>
    </div>

    <ol v-if="rest.length" class="hot-list" start="4">
      <li
        v-for="(c, i) in rest"
        :key="c.caseId"
        v-reveal="i"
        :style="{ '--cat': categoryColor(c.category) }"
      >
        <RouterLink :to="to(c)">
          <span class="no">{{ i + 4 }}</span>
          <CategoryMark :name="c.category" class="mark sm" />
          <span class="body">
            <b>{{ c.title }}</b>
            <span class="meta">
              <span :class="['state', 'sm', { live: state(c).live }]"
                ><span v-if="state(c).live" class="dot" aria-hidden="true" />{{
                  state(c).text
                }}</span
              >
              {{ c.category }} · 배심원 {{ c.voteCount || 0 }}명 · 조회
              {{ compact(c.viewCount) }}
            </span>
            <span class="heat" aria-hidden="true"
              ><i :style="{ width: `${heatPct(c)}%` }"
            /></span>
          </span>
          <AppIcon name="chevron" :size="16" class="go" />
        </RouterLink>
      </li>
    </ol>
    <p v-if="!cases.length" class="card muted small">
      아직 집계된 사건이 없습니다.
    </p>
  </div>
</template>

<style scoped>
.hot {
  display: flex;
  flex-direction: column;
  gap: 14px;
}
.live-strip {
  display: flex;
  align-items: center;
  gap: 8px;
  flex-wrap: wrap;
  padding: 11px 16px;
  border-radius: 14px;
  background: #fff3f0;
  border: 1px solid #f1d0c8;
  color: #8a3324;
  font-size: 0.92rem;
  text-decoration: none;
}
.live-strip .muted {
  color: #a5675b;
  margin-left: 4px;
}
.dot {
  width: 8px;
  height: 8px;
  border-radius: 50%;
  background: #d9452b;
  flex: none;
  animation: pulse 1.4s ease-out infinite;
}

/* ---------- 상위 3건 ---------- */
.top3 {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 14px;
}
.hot-card {
  position: relative;
  display: flex;
  flex-direction: column;
  gap: 8px;
  padding: 20px 20px 18px;
  border-radius: 20px;
  background: #fff;
  border: 1px solid var(--line);
  color: var(--ink);
  text-decoration: none;
  overflow: hidden;
  transition:
    transform 0.25s var(--ease),
    box-shadow 0.25s var(--ease);
}
.hot-card::before {
  content: "";
  position: absolute;
  inset: 0 0 auto;
  height: 5px;
  background: var(--cat);
}
.hot-card:hover {
  transform: translateY(-4px);
  box-shadow: 0 16px 34px #1c302922;
}
.hot-card:hover .mark {
  transform: rotate(-8deg) scale(1.1);
}
.place-1 {
  grid-column: 1 / -1;
  padding: 24px 26px 22px;
  background:
    radial-gradient(circle at 100% 0, #fbe9c6 0, transparent 46%),
    linear-gradient(135deg, #fffdf7, #fff);
  border-color: #e9d6ad;
  box-shadow: 0 10px 30px #a8812f1f;
}
.place-1 h3 {
  font-size: 1.32rem;
}
.card-head {
  display: flex;
  align-items: center;
  gap: 8px;
}
.place {
  display: grid;
  place-items: center;
  width: 30px;
  height: 30px;
  border-radius: 50%;
  font-weight: 850;
  color: #fff;
  background: var(--brown);
  flex: none;
}
.place-1 .place {
  background: linear-gradient(135deg, #d9b45a, #a8812f);
  box-shadow: 0 4px 12px #a8812f66;
}
.place-2 .place {
  background: linear-gradient(135deg, #b9c2c0, #7d8a87);
}
.place-3 .place {
  background: linear-gradient(135deg, #d59a6a, #9a5d34);
}
.mark {
  width: 30px;
  height: 30px;
  transition: transform 0.3s var(--ease);
}
.mark.sm {
  width: 24px;
  height: 24px;
  flex: none;
}
.cat {
  font-size: 0.8rem;
  font-weight: 700;
  color: var(--cat);
}
.state {
  margin-left: auto;
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 3px 10px;
  border-radius: 99px;
  font-size: 0.76rem;
  font-weight: 700;
  color: var(--muted);
  background: var(--paper-2);
  white-space: nowrap;
}
.state.live {
  color: #b23a24;
  background: #fde9e4;
}
.state.sm {
  margin: 0 4px 0 0;
  padding: 1px 8px;
  font-size: 0.72rem;
}
.state.sm .dot {
  width: 6px;
  height: 6px;
}
.flame {
  margin: 2px 0 -2px;
  font-size: 0.8rem;
  font-weight: 750;
  color: #a8812f;
}
.flame span {
  display: inline-block;
  animation: flicker 1.8s ease-in-out infinite;
}
.hot-card h3 {
  margin: 0;
  font-size: 1.06rem;
  line-height: 1.4;
}
.summary {
  margin: 0;
  color: var(--muted);
  font-size: 0.88rem;
  line-height: 1.55;
  display: -webkit-box;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
}
.agree {
  display: flex;
  align-items: center;
  gap: 10px;
  margin-top: auto;
  padding-top: 6px;
  font-size: 0.8rem;
  color: var(--muted);
}
.agree b {
  color: var(--ink);
}
.agree-bar {
  flex: 1;
  height: 7px;
  border-radius: 99px;
  background: var(--paper-2);
  overflow: hidden;
}
.agree-bar i {
  display: block;
  height: 100%;
  border-radius: inherit;
  background: linear-gradient(90deg, var(--cat), #d9b45a);
  animation: grow 1.1s var(--ease) both;
  transform-origin: left;
}
.stats {
  display: flex;
  gap: 18px;
  margin: 2px 0 0;
}
.stats div {
  display: flex;
  flex-direction: column;
}
.stats dt {
  display: flex;
  align-items: center;
  gap: 4px;
  font-size: 0.72rem;
  color: var(--muted);
}
.stats dd {
  margin: 0;
  font-weight: 800;
  font-variant-numeric: tabular-nums;
}

/* ---------- 4위부터 ---------- */
.hot-list {
  list-style: none;
  margin: 0;
  padding: 6px 0;
  background: #fff;
  border: 1px solid var(--line);
  border-radius: 20px;
}
.hot-list li + li {
  border-top: 1px solid var(--line);
}
.hot-list a {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 12px 18px;
  color: var(--ink);
  text-decoration: none;
  transition: background 0.2s;
}
.hot-list a:hover {
  background: var(--gold-soft);
}
.hot-list a:hover .go {
  transform: translateX(3px);
  color: var(--ink);
}
.no {
  width: 22px;
  text-align: center;
  font-weight: 800;
  color: var(--muted);
  flex: none;
}
.body {
  flex: 1;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 4px;
}
.body b {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.meta {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  font-size: 0.8rem;
  color: var(--muted);
}
.heat {
  height: 4px;
  border-radius: 99px;
  background: var(--paper-2);
  overflow: hidden;
}
.heat i {
  display: block;
  height: 100%;
  border-radius: inherit;
  background: linear-gradient(90deg, var(--cat), #e0a34a);
  animation: grow 1s var(--ease) both;
  transform-origin: left;
}
.go {
  color: var(--muted);
  transition:
    transform 0.2s,
    color 0.2s;
}

@keyframes pulse {
  0% {
    box-shadow: 0 0 0 0 #d9452b88;
  }
  100% {
    box-shadow: 0 0 0 9px #d9452b00;
  }
}
@keyframes grow {
  from {
    transform: scaleX(0);
  }
}
@keyframes flicker {
  0%,
  100% {
    transform: scale(1) rotate(0);
  }
  40% {
    transform: scale(1.18) rotate(-6deg);
  }
  70% {
    transform: scale(0.95) rotate(4deg);
  }
}
@media (max-width: 640px) {
  .top3 {
    grid-template-columns: 1fr;
  }
  .place-1 {
    padding: 20px;
  }
  .place-1 h3 {
    font-size: 1.15rem;
  }
  .hot-list a {
    padding: 12px 14px;
  }
}
@media (prefers-reduced-motion: reduce) {
  .dot,
  .flame span,
  .agree-bar i,
  .heat i {
    animation: none;
  }
  .hot-card,
  .mark {
    transition: none;
  }
}
</style>
