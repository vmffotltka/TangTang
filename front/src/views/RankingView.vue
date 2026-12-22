<script setup>
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AsyncState from "@/components/ui/AsyncState.vue";

import JuryTier from "@/components/court/JuryTier.vue";
import { computed, onMounted, ref } from "vue";
import { useRoute } from "vue-router";
import http from "@/api/http";
import { useAuthStore } from "@/stores/auth";
import { percent, rulingLabel } from "@/utils/format";
import { signed, tierOf, TIERS } from "@/utils/jury";

const route = useRoute();
const auth = useAuthStore();
const tab = ref(
  ["cases", "jurors", "match"].includes(route.query.tab)
    ? route.query.tab
    : "cases",
);
const cases = ref([]);
const jurors = ref([]);
const me = ref(null);
const match = ref(null),
  loading = ref(true),
  error = ref("");
const podium = computed(() =>
  [jurors.value[1], jurors.value[0], jurors.value[2]].filter(Boolean),
);
const rest = computed(() => jurors.value.slice(3));
const top = computed(() => jurors.value[0]?.elo || 1500);
const meTier = computed(() => me.value && tierOf(me.value.elo));
const hitRate = (j) =>
  j.settled ? `${Math.round((j.hits / j.settled) * 100)}%` : "-";
const isMe = (j) => auth.member?.memberId === j.memberId;

async function load() {
  loading.value = true;
  error.value = "";
  try {
    [cases.value, jurors.value, match.value] = await Promise.all([
      http.get("/rankings/cases", { params: { limit: 10 } }),
      http.get("/rankings/jurors", { params: { limit: 20 } }),
      http.get("/stats/match-rate"),
    ]);
    if (auth.loggedIn && !auth.isGuest)
      me.value = await http.get("/rankings/me").catch(() => null);
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
onMounted(load);
</script>

<template>
  <PageLayout narrow>
    <PageHeading title="랭킹" />
    <div class="tabs">
      <button
        v-for="[key, label] in [
          ['cases', '인기 재판'],
          ['jurors', '배심원 순위'],
          ['match', 'AI와 배심원'],
        ]"
        :key="key"
        :class="{ active: tab === key }"
        :aria-pressed="tab === key"
        @click="tab = key"
      >
        {{ label }}
      </button>
    </div>
    <AsyncState :loading="loading" :error="error" retry @retry="load">
      <section v-if="tab === 'cases'" class="card">
        <ol class="rank">
          <li v-for="(c, i) in cases" :key="c.caseId" v-reveal="i">
            <span class="no">{{ i + 1 }}</span>
            <RouterLink
              :to="
                c.status === 'SENTENCED'
                  ? `/cases/${c.caseId}/verdict`
                  : `/cases/${c.caseId}`
              "
              class="spacer"
            >
              <b>{{ c.title }}</b><br /><span class="muted small"
                >{{ c.category }} · 관심 {{ c.upCount
                }}<template v-if="c.ruling">
                  · {{ rulingLabel(c.ruling) }}</template
                ></span
              >
            </RouterLink>
          </li>
          <li v-if="!cases.length" class="muted small">
            아직 집계된 사건이 없습니다.
          </li>
        </ol>
      </section>
      <section v-else-if="tab === 'jurors'" class="jurors">
        <div v-if="me" class="card my-standing" v-reveal>
          <div>
            <p class="eyebrow">내 배심원 기록</p>
            <div class="me-line">
              <JuryTier :elo="me.elo" size="md" />
              <strong class="me-elo">{{ me.elo }}</strong>
              <span
                v-if="me.weekDelta"
                :class="['week', me.weekDelta > 0 ? 'up' : 'down']"
                >이번 주 {{ signed(Number(me.weekDelta)) }}</span
              >
            </div>
            <div class="me-gauge">
              <div
                class="fill"
                :style="{ width: `${meTier.progress * 100}%` }"
              />
            </div>
            <p class="small muted">
              <template v-if="meTier.next"
                >{{ meTier.next.name }}까지 {{ meTier.toNext }}점</template
              ><template v-else>최고 등급에 올랐어요</template>
            </p>
          </div>
          <dl>
            <div>
              <dt>순위</dt>
              <dd v-if="me.rank">
                {{ me.rank }}<small>위 / {{ me.jurors }}</small>
              </dd>
              <dd v-else class="small">{{ me.minVotes - me.votes }}표 더</dd>
            </div>
            <div>
              <dt>적중률</dt>
              <dd>
                {{ hitRate(me)
                }}<small v-if="me.settled">
                  {{ me.hits }}/{{ me.settled }}</small
                >
              </dd>
            </div>
            <div>
              <dt>투표</dt>
              <dd>{{ me.votes }}<small>건</small></dd>
            </div>
          </dl>
        </div>

        <div v-if="podium.length" class="podium">
          <div
            v-for="j in podium"
            :key="j.memberId"
            :class="[
              'step',
              `place-${jurors.indexOf(j) + 1}`,
              { mine: isMe(j) },
            ]"
          >
            <span
              v-if="jurors.indexOf(j) === 0"
              class="crown"
              aria-hidden="true"
              >♛</span
            >
            <span class="medal">{{ jurors.indexOf(j) + 1 }}</span>
            <b class="name">{{ j.nickname }}</b>
            <JuryTier :elo="j.elo" />
            <strong class="elo">{{ j.elo }}</strong>
            <span class="small muted">적중 {{ hitRate(j) }}</span>
            <div class="block" />
          </div>
        </div>

        <div class="card">
          <ol class="rank" start="4">
            <li
              v-for="(m, i) in rest"
              :key="m.memberId"
              v-reveal="i"
              :class="{ mine: isMe(m) }"
            >
              <span class="no">{{ i + 4 }}</span><span class="spacer who"
                ><b>{{ m.nickname }}</b
                ><JuryTier :elo="m.elo"
              /></span>
              <span class="hit small muted">적중 {{ hitRate(m) }}</span>
              <span
                v-if="Number(m.weekDelta)"
                :class="['week', m.weekDelta > 0 ? 'up' : 'down']"
                >{{ m.weekDelta > 0 ? "▲" : "▼"
                }}{{ Math.abs(m.weekDelta) }}</span
              >
              <span class="score-col"
                ><span class="score">{{ m.elo }}</span
                ><span class="bar"
                  ><i
                    :style="{
                      width: `${Math.max(8, 100 - (top - m.elo) * 0.8)}%`,
                    }" /></span
              ></span>
            </li>
            <li v-if="!jurors.length" class="muted small">
              아직 참여 기록이 없습니다.
            </li>
          </ol>
        </div>

        <details class="card rules">
          <summary>점수는 이렇게 움직여요</summary>
          <ul>
            <li>
              투표는 블라인드입니다. 선고되면 <b>배심원 다수 의견</b>과 같은
              표를 던진 사람의 논리력이 오르고, 다른 표는 내려갑니다.
            </li>
            <li>
              의견이 반반으로 팽팽했던 사건일수록 맞혔을 때 크게 오르고,
              한쪽으로 쏠린 사건을 틀리면 크게 내려갑니다.
            </li>
            <li>투표 3번부터 순위에 오릅니다. 점수는 선고 즉시 정산됩니다.</li>
          </ul>
          <div class="tiers">
            <span v-for="t in TIERS" :key="t.key"
              ><JuryTier :elo="Number.isFinite(t.min) ? t.min : 1400" />
              <small class="muted">{{
                Number.isFinite(t.min) ? `${t.min}+` : "시작"
              }}</small></span
            >
          </div>
        </details>
      </section>
      <section v-else-if="match" class="card">
        <h2>
          AI 판사와 배심원은
          {{ percent(match.overall.matched, match.overall.total) }}% 같은 판단을
          했어요
        </h2>
        <p class="muted">
          재판 {{ match.overall.total }}건 중 {{ match.overall.matched }}건
        </p>
        <div class="bars">
          <div v-for="m in match.byCategory" :key="m.category" class="bar-row">
            <span>{{ m.category }}</span>
            <div class="track">
              <div
                class="fill"
                :style="{ width: Math.round(m.rate * 100) + '%' }"
              />
            </div>
            <span class="small"
              >{{ Math.round(m.rate * 100) }}%
              <span class="muted">({{ m.matched }}/{{ m.total }})</span></span
            >
          </div>
        </div>
      </section>
    </AsyncState>
  </PageLayout>
</template>

<style scoped>
.rank {
  list-style: none;
  padding: 0;
  margin: 12px 0 0;
}
.rank li {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 10px 0;
  border-bottom: 1px solid var(--line);
}
.no {
  width: 28px;
  height: 28px;
  border-radius: 50%;
  display: grid;
  place-items: center;
  background: var(--paper-2);
  font-weight: 800;
  font-size: 0.85rem;
  flex: none;
}
.rank li:nth-child(-n + 3) .no {
  background: var(--brown);
  color: #fff;
}
.score {
  font-variant-numeric: tabular-nums;
  font-weight: 700;
  color: var(--brown);
}
.jurors {
  display: grid;
  gap: 18px;
}
.eyebrow {
  font-size: 0.78rem;
  font-weight: 750;
  letter-spacing: 0.08em;
  color: var(--gold);
}
.my-standing {
  display: grid;
  grid-template-columns: 1fr auto;
  gap: 24px;
  align-items: center;
  background: linear-gradient(110deg, #fbf6ea, #fff 60%);
  border-color: #ece0c3;
}
.me-line {
  display: flex;
  align-items: center;
  gap: 12px;
  margin: 6px 0 10px;
}
.me-elo {
  font-size: 2rem;
  font-weight: 850;
  color: var(--brown);
  font-variant-numeric: tabular-nums;
}
.me-gauge {
  height: 8px;
  border-radius: 99px;
  background: var(--paper-2, #e9eeeb);
  overflow: hidden;
  margin-bottom: 6px;
}
.me-gauge .fill {
  height: 100%;
  border-radius: inherit;
  background: linear-gradient(90deg, #315b49, #c9a55b);
  animation: grow 1.1s var(--ease) both;
  transform-origin: left;
}
.my-standing dl {
  display: flex;
  gap: 22px;
  margin: 0;
}
.my-standing dt {
  font-size: 0.78rem;
  color: var(--muted);
}
.my-standing dd {
  margin: 0;
  font-size: 1.4rem;
  font-weight: 800;
  font-variant-numeric: tabular-nums;
}
.my-standing dd small {
  font-size: 0.78rem;
  font-weight: 600;
  color: var(--muted);
}
.week {
  font-size: 0.8rem;
  font-weight: 750;
  font-variant-numeric: tabular-nums;
}
.week.up {
  color: #9a7631;
}
.week.down {
  color: var(--muted);
}
.podium {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  align-items: end;
  gap: 12px;
  padding-top: 18px;
}
.step {
  position: relative;
  display: grid;
  justify-items: center;
  gap: 4px;
  text-align: center;
  animation: rise 0.7s var(--ease) both;
}
.place-1 {
  animation-delay: 0.25s;
}
.place-3 {
  animation-delay: 0.12s;
}
.step .name {
  font-size: 1rem;
  max-width: 100%;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.step .elo {
  font-size: 1.35rem;
  font-weight: 850;
  color: var(--brown);
  font-variant-numeric: tabular-nums;
}
.medal {
  display: grid;
  place-items: center;
  width: 46px;
  height: 46px;
  border-radius: 50%;
  font-weight: 900;
  font-size: 1.15rem;
  color: #fff;
  background: #9aa5a0;
  box-shadow: inset 0 -3px 0 #0002;
}
.place-1 .medal {
  width: 58px;
  height: 58px;
  font-size: 1.4rem;
  background: linear-gradient(140deg, #e7c878, #a8812f);
  box-shadow:
    inset 0 -3px 0 #0002,
    0 8px 22px #a8812f55;
}
.place-3 .medal {
  background: linear-gradient(140deg, #d6a77f, #9b6a43);
}
.crown {
  font-size: 1.6rem;
  color: #c9a55b;
  line-height: 1;
  animation: bob 2.4s ease-in-out infinite;
}
.block {
  width: 100%;
  margin-top: 8px;
  border-radius: 12px 12px 0 0;
  background: linear-gradient(#e9efeb, #dfe8e3);
  height: 60px;
}
.place-1 .block {
  height: 96px;
  background: linear-gradient(#f6ecd6, #ead9b0);
}
.place-3 .block {
  height: 40px;
}
.step.mine .name::after,
.rank li.mine .who b::after {
  content: " (나)";
  color: var(--gold);
  font-weight: 800;
}
.rank li.mine {
  background: linear-gradient(90deg, #fbf6ea, transparent);
  border-radius: 10px;
}
.who {
  display: flex;
  align-items: center;
  gap: 8px;
  min-width: 0;
}
.score-col {
  display: grid;
  justify-items: end;
  gap: 3px;
  width: 92px;
}
.bar {
  width: 100%;
  height: 4px;
  border-radius: 99px;
  background: var(--paper-2, #eef2ef);
  overflow: hidden;
}
.bar i {
  display: block;
  height: 100%;
  background: #c9b07a;
  border-radius: inherit;
}
.rules summary {
  cursor: pointer;
  font-weight: 700;
}
.rules ul {
  margin: 12px 0;
  padding-left: 18px;
  display: grid;
  gap: 6px;
  color: var(--muted);
}
.tiers {
  display: flex;
  flex-wrap: wrap;
  gap: 10px 16px;
}
.tiers > span {
  display: inline-flex;
  align-items: center;
  gap: 6px;
}
@keyframes rise {
  from {
    opacity: 0;
    transform: translateY(24px);
  }
}
@keyframes grow {
  from {
    transform: scaleX(0);
  }
}
@keyframes bob {
  50% {
    transform: translateY(-4px) rotate(-6deg);
  }
}
@media (max-width: 640px) {
  .my-standing {
    grid-template-columns: 1fr;
  }
  .hit {
    display: none;
  }
  .score-col {
    width: 64px;
  }
}
@media (prefers-reduced-motion: reduce) {
  .step,
  .crown,
  .me-gauge .fill {
    animation: none;
  }
}
.bars {
  margin-top: 14px;
  display: flex;
  flex-direction: column;
  gap: 10px;
}
.bar-row {
  display: grid;
  grid-template-columns: 48px 1fr 110px;
  gap: 12px;
  align-items: center;
}
.track {
  height: 12px;
  border-radius: 999px;
  background: var(--paper-2);
  overflow: hidden;
}
.fill {
  height: 100%;
  background: var(--brown);
  border-radius: 999px;
}
</style>
