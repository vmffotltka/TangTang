<script setup>
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AsyncState from "@/components/ui/AsyncState.vue";

import { onMounted, ref } from "vue";
import http from "@/api/http";
import { percent, rulingLabel } from "@/utils/format";

const tab = ref("cases");
const cases = ref([]);
const jurors = ref([]);
const match = ref(null),
  loading = ref(true),
  error = ref("");

async function load() {
  loading.value = true;
  error.value = "";
  try {
    [cases.value, jurors.value, match.value] = await Promise.all([
      http.get("/rankings/cases", { params: { limit: 10 } }),
      http.get("/rankings/jurors", { params: { limit: 10 } }),
      http.get("/stats/match-rate"),
    ]);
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
    <PageHeading title="인기 재판" />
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
      <section v-else-if="tab === 'jurors'" class="card">
        <p class="muted">다수 의견과 같은 표를 던지면 점수가 오릅니다.</p>
        <ol class="rank">
          <li v-for="(m, i) in jurors" :key="m.memberId" v-reveal="i">
            <span class="no">{{ i + 1 }}</span><b class="spacer">{{
              m.nickname
            }}</b
            ><span class="score">{{ m.elo }}</span>
          </li>
          <li v-if="!jurors.length" class="muted small">
            아직 참여 기록이 없습니다.
          </li>
        </ol>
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
