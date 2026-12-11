<script setup>
import { onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import http from "@/api/http";
import { CATEGORIES, formatDate, rulingLabel } from "@/utils/format";
import LawList from "@/components/LawList.vue";
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
const route = useRoute(),
  router = useRouter(),
  tab = ref(
    ["weekly", "laws"].includes(route.query.tab) ? route.query.tab : "search",
  ),
  q = ref(String(route.query.q || "")),
  category = ref(String(route.query.category || ""));
const results = ref(null),
  reports = ref([]),
  loading = ref(false),
  reportLoading = ref(false),
  error = ref(""),
  reportError = ref("");
const lawQ = ref(String(route.query.lq || "")),
  lawResult = ref(null),
  lawLoading = ref(false),
  lawError = ref("");
async function searchLaws() {
  if (!lawQ.value.trim() || lawLoading.value) return;
  lawLoading.value = true;
  lawError.value = "";
  try {
    lawResult.value = await http.get("/legal/search", {
      params: { q: lawQ.value.trim(), k: 5 },
    });
  } catch (e) {
    lawError.value = e.message;
  } finally {
    lawLoading.value = false;
  }
}
async function search() {
  if (!q.value.trim()) return;
  loading.value = true;
  error.value = "";
  try {
    results.value = await http.get("/precedents", {
      params: { q: q.value.trim(), category: category.value || undefined },
    });
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
async function loadReports() {
  reportLoading.value = true;
  reportError.value = "";
  try {
    reports.value = await http.get("/reports/weekly");
  } catch (e) {
    reportError.value = e.message;
  } finally {
    reportLoading.value = false;
  }
}
async function submit() {
  if (!q.value.trim()) return;
  const query = { q: q.value.trim(), category: category.value || undefined };
  if (route.query.q === query.q && route.query.category === query.category)
    await search();
  else router.replace({ query });
}
onMounted(() => {
  loadReports();
  if (q.value) search();
  if (lawQ.value) searchLaws();
});
</script>
<template>
  <PageLayout
    ><PageHeading
      eyebrow="COURT ARCHIVE"
      title="판결 기록"
      description="비슷한 고민을 다룬 사건과 그 판단을 찾아보세요." />
    <div class="archive-note">
      <AppIcon name="document" :size="19" />
      <p>
        탕탕에서 진행된 <strong>AI 모의재판의 기록</strong>입니다. 실제 법원의
        판례와는 구분됩니다.
      </p>
    </div>
    <div class="tabs">
      <button
        :class="{ active: tab === 'search' }"
        :aria-pressed="tab === 'search'"
        @click="tab = 'search'"
      >
        기록 검색</button
      ><button
        :class="{ active: tab === 'laws' }"
        :aria-pressed="tab === 'laws'"
        @click="tab = 'laws'"
      >
        법령 검색</button
      ><button
        :class="{ active: tab === 'weekly' }"
        :aria-pressed="tab === 'weekly'"
        @click="tab = 'weekly'"
      >
        주간 판결 모음
      </button>
    </div>
    <section v-if="tab === 'search'">
      <form class="archive-search" @submit.prevent="submit">
        <div>
          <AppIcon name="search" :size="19" /><input
            v-model="q"
            aria-label="판결 기록 검색"
            placeholder="어떤 상황에 관한 판단을 찾고 있나요?"
            required
          />
        </div>
        <select v-model="category" class="select" aria-label="사건 분야">
          <option value="">모든 분야</option>
          <option v-for="c in CATEGORIES" :key="c">{{ c }}</option></select
        ><AppButton type="submit" :loading="loading">검색</AppButton>
      </form>
      <AsyncState
        :loading="loading"
        :error="error"
        :empty="results !== null && !results.length"
        title="비슷한 기록을 찾지 못했습니다"
        description="다른 표현이나 분야로 다시 검색해보세요."
        retry
        @retry="search"
        ><div v-if="results" class="archive-results">
          <p class="result-caption">관련 기록 {{ results.length }}건</p>
          <RouterLink
            v-for="p in results"
            :key="p.caseId"
            :to="`/cases/${p.caseId}/verdict`"
            class="archive-record"
            ><div class="archive-record-top">
              <span class="badge outline">{{ p.category }}</span><span>{{
                p.caseNo
              }}</span>
            </div>
            <h2>{{ p.title }}</h2>
            <p>{{ p.summary }}</p>
            <div class="archive-order">
              <span>주문</span>
              <p>{{ p.orderText }}</p>
            </div>
            <footer>
              <span>AI 판단 · {{ rulingLabel(p.ruling) }}</span
              ><span
                >판결문 읽기 <AppIcon name="arrow" :size="15"
              /></span></footer
          ></RouterLink>
        </div>
        <div v-else class="archive-start">
          <AppIcon name="search" :size="28" />
          <h2>당신의 상황과 닮은 기록</h2>
          <p>사건의 상황을 문장이나 단어로 검색해보세요.</p>
          <div class="row">
            <button
              v-for="example in ['빌려준 돈', '층간소음', '약속 취소']"
              :key="example"
              class="chip"
              @click="
                q = example;
                submit();
              "
            >
              {{ example }}
            </button>
          </div>
        </div></AsyncState
      >
    </section>
    <section v-else-if="tab === 'laws'" class="stack">
      <p class="info-box">
        국가법령정보센터에서 수집한 현행 법령 조문을 검색합니다. 관련 조문과
        공식 원문을 함께 확인하세요.
      </p>
      <form class="archive-search" @submit.prevent="searchLaws">
        <div>
          <AppIcon name="search" :size="19" /><input
            v-model="lawQ"
            aria-label="법령 검색"
            maxlength="300"
            placeholder="예: 층간소음 때문에 잠을 잘 수 없어요"
            required
          />
        </div>
        <AppButton type="submit" :loading="lawLoading">법령 찾기</AppButton>
      </form>
      <p v-if="lawError" class="error" role="alert">{{ lawError }}</p>
      <div v-if="lawResult?.items.length" class="card">
        <LawList :laws="lawResult.items" />
      </div>
      <p v-else-if="lawResult" class="empty">
        관련 조문을 찾지 못했습니다. 다른 표현으로 검색해주세요.
      </p>
    </section>
    <section v-else>
      <p class="muted small weekly-note">
        한 주 동안 선고된 모의재판을 모아 PDF로 제공합니다.
      </p>
      <AsyncState
        :loading="reportLoading"
        :error="reportError"
        :empty="!reports.length"
        title="아직 발행된 판결 모음이 없습니다"
        retry
        @retry="loadReports"
        ><div class="grid grid-3">
          <article v-for="r in reports" :key="r.reportId" class="weekly-record">
            <div class="report-cover">
              <AppIcon name="scale" :size="29" /><span>탕탕 주간 판결 모음</span
              ><strong>{{ formatDate(r.weekStart) }}</strong
              ><small>{{ r.caseCount }}개의 사건</small>
            </div>
            <p>{{ r.overview }}</p>
            <a
              :href="`/api/reports/weekly/${r.reportId}/pdf`"
              target="_blank"
              rel="noopener"
              class="btn secondary block"
              >PDF 열기 <AppIcon name="external" :size="15"
            /></a>
          </article></div
      ></AsyncState></section
  ></PageLayout>
</template>
<style scoped>
.archive-note {
  display: flex;
  align-items: center;
  gap: 12px;
  background: var(--metal-surface);
  border: 1px solid var(--metal-line);
  border-radius: 5px;
  padding: 17px 20px;
  color: var(--muted);
  font-size: 0.77rem;
  margin-bottom: 30px;
}
.archive-note svg {
  flex-shrink: 0;
}
.archive-note strong {
  font-weight: 550;
}
.archive-search {
  display: flex;
  align-items: center;
  gap: 12px;
  margin: 26px 0;
}
.archive-search > div {
  display: flex;
  align-items: center;
  gap: 12px;
  flex: 1;
  border: 1px solid var(--line);
  background: #fff;
  border-radius: 4px;
  padding: 0 16px;
  min-width: 0;
}
.archive-search svg {
  color: var(--muted);
  flex-shrink: 0;
}
.archive-search input {
  border: 0;
  background: none;
  outline: none;
  width: 100%;
  font: inherit;
  font-size: 0.84rem;
  padding: 15px 0;
  min-width: 0;
}
.archive-search > div:focus-within {
  outline: 2px solid var(--brown);
}
.archive-search > .select {
  width: 145px;
}
.result-caption {
  font-size: 0.72rem;
  color: var(--muted);
  margin-bottom: 16px;
}
.archive-record {
  display: block;
  background: #fff;
  border: 1px solid var(--line);
  border-radius: 5px;
  padding: 27px 30px;
  margin-bottom: 16px;
  transition: border-color 0.2s;
}
.archive-record:hover {
  border-color: var(--metal-line);
}
.archive-record-top {
  display: flex;
  align-items: center;
  gap: 12px;
  color: var(--muted);
  font-size: 0.7rem;
}
.archive-record h2 {
  font-family: var(--serif);
  font-size: 1.25rem;
  font-weight: 550;
  margin: 17px 0 12px;
}
.archive-record > p {
  font-size: 0.82rem;
  color: var(--muted);
  line-height: 1.8;
}
.archive-order {
  display: flex;
  gap: 14px;
  padding: 17px;
  background: var(--paper);
  margin: 20px 0;
  font-size: 0.82rem;
  line-height: 1.8;
}
.archive-order > span {
  color: var(--muted);
  white-space: nowrap;
}
.archive-record > footer {
  display: flex;
  justify-content: space-between;
  align-items: center;
  font-size: 0.73rem;
  color: var(--green);
  gap: 15px;
}
.archive-record footer > span:last-child {
  display: flex;
  gap: 8px;
  align-items: center;
}
.archive-start {
  text-align: center;
  padding: 65px 20px;
}
.archive-start > svg {
  margin: auto;
  color: var(--muted);
}
.archive-start h2 {
  font-family: var(--serif);
  font-size: 1.25rem;
  margin: 23px 0 12px;
}
.archive-start p {
  font-size: 0.82rem;
  color: var(--muted);
}
.archive-start .row {
  justify-content: center;
  margin-top: 23px;
}
.weekly-note {
  margin: 24px 0;
}
.weekly-record {
  background: #fff;
  border: 1px solid var(--line);
  border-radius: 5px;
  padding: 20px;
}
.report-cover {
  background: var(--paper-3);
  text-align: center;
  display: grid;
  gap: 15px;
  padding: 35px 15px;
  color: var(--ink-2);
  border: 1px solid var(--metal-line);
}
.report-cover svg {
  margin: auto;
}
.report-cover span {
  font-size: 0.7rem;
}
.report-cover strong {
  font-family: var(--serif);
  font-weight: 550;
  font-size: 1.3rem;
}
.report-cover small {
  font-size: 0.67rem;
  color: var(--muted);
}
.weekly-record > p {
  font-size: 0.8rem;
  color: var(--muted);
  line-height: 1.8;
  margin: 21px 0;
}
@media (max-width: 600px) {
  .archive-search {
    flex-wrap: wrap;
  }
  .archive-search > div {
    flex-basis: 100%;
  }
  .archive-search > .select {
    flex: 1;
  }
  .archive-record {
    padding: 23px 21px;
  }
  .archive-record footer {
    align-items: flex-start;
  }
  .archive-record footer > span:last-child {
    white-space: nowrap;
  }
  .archive-note {
    align-items: flex-start;
  }
}
</style>
