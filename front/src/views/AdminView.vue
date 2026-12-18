<script setup>
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AsyncState from "@/components/ui/AsyncState.vue";

import { computed, onMounted, ref } from "vue";
import http from "@/api/http";
import { useRouter } from "vue-router";
import { createLive } from "@/api/live";
import { STATUS, formatDate, timeAgo } from "@/utils/format";

const tab = ref("dashboard");
const router = useRouter();
const liveBusy = ref(false);
/** 발표용 라이브 배심 - 새 세션을 만들고 발표 화면을 새 탭으로 엽니다. */
async function startLive() {
  liveBusy.value = true;
  try {
    const { code } = await createLive();
    const href = router.resolve({ name: "live-screen", params: { code } }).href;
    window.open(href, "_blank");
  } catch (e) {
    error.value = e.message;
  } finally {
    liveBusy.value = false;
  }
}
const dash = ref(null);
const jobs = ref([]);
const running = ref("");
const runDate = ref("");
const lastRun = ref(null);
const news = ref([]);
const newsStatus = ref("REVIEW");
const reports = ref([]);
const msg = ref(""),
  error = ref(""),
  loading = ref(true);

const JOB_INFO = {
  legalCorpusJob: {
    label: "법령 근거 자료",
    cron: "매주 일 05:30",
    desc: "국가법령정보 조문 수집 → 상황 설명 · 임베딩 → 법령 검색 색인 갱신",
  },
  todayCaseJob: {
    label: "오늘의 사건",
    cron: "매일 07:00",
    desc: "사회면 RSS 수집 → 가공 · 필터 → AI 논쟁 후보 변환 → 공개 사건 등록 → 데이터셋 CSV",
  },
  weeklyReportJob: {
    label: "주간 판례집",
    cron: "매주 월 06:00",
    desc: "지난주 화제 판결 5건 → AI 요약 → PDF 생성 → 저장",
  },
  publicDefenderJob: {
    label: "국선변호인 배정",
    cron: "10분마다",
    desc: "24시간 무응답 사건에 AI 국선변호인 배정 → 다음 라운드 변론 진행",
  },
  verdictJob: {
    label: "판결 확정",
    cron: "매시 정각",
    desc: "투표 마감 사건 → AI 판사 판결 · 선고 (실패 시 휴정 후 재시도)",
  },
  rankingJob: {
    label: "랭킹 정산",
    cron: "매일 04:00",
    desc: "Elo 정산 → Wilson score → 일치율 → 판례 TF-IDF 벡터",
  },
};
const caseTotal = computed(() =>
  (dash.value?.casesByStatus || []).reduce((s, x) => s + x.cnt, 0),
);

async function loadDash() {
  try {
    dash.value = await http.get("/admin/dashboard");
  } catch (e) {
    error.value = e.message;
  }
}
async function loadNews() {
  try {
    news.value = await http.get("/admin/news", {
      params: { status: newsStatus.value },
    });
  } catch (e) {
    error.value = e.message;
  }
}
async function loadReports() {
  try {
    reports.value = await http.get("/admin/reports");
  } catch (e) {
    error.value = e.message;
  }
}
async function run(job) {
  running.value = job;
  lastRun.value = null;
  try {
    lastRun.value = await http.post(`/admin/batch/${job}/run`, null, {
      params: { date: runDate.value || undefined },
      timeout: 300000,
    });
    await loadDash();
  } catch (e) {
    lastRun.value = { job, status: "ERROR", message: e.message };
  } finally {
    running.value = "";
  }
}
async function approve(n) {
  if (!confirm(`「${n.title}」을(를) 공개 사건으로 등록할까요?`)) return;
  try {
    const res = await http.post(`/admin/news/${n.newsId}/approve`);
    msg.value = `${res.caseNo} 공개 사건으로 등록했습니다.`;
    await loadNews();
  } catch (e) {
    error.value = e.message;
  }
}
async function rejectNews(n) {
  try {
    await http.post(`/admin/news/${n.newsId}/reject`);
    await loadNews();
  } catch (e) {
    error.value = e.message;
  }
}
async function handle(r, status) {
  try {
    await http.put(`/admin/reports/${r.reportId}`, { status });
    await loadReports();
  } catch (e) {
    error.value = e.message;
  }
}
const memberEmail = ref(""),
  temporary = ref("");
async function issuePassword() {
  error.value = "";
  temporary.value = "";
  try {
    const res = await http.post("/admin/members/temporary-password", {
      email: memberEmail.value.trim(),
    });
    temporary.value = res.temporaryPassword;
  } catch (e) {
    error.value = e.message;
  }
}
const candidate = (n) => {
  try {
    return JSON.parse(n.issueCandidate || "{}");
  } catch {
    return {};
  }
};

async function load() {
  loading.value = true;
  error.value = "";
  try {
    await Promise.all([
      loadDash(),
      loadNews(),
      loadReports(),
      http.get("/admin/batch/jobs").then((value) => (jobs.value = value)),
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
  <PageLayout wide>
    <PageHeading
      eyebrow="OPERATIONS"
      title="서비스 운영"
      description="사건과 신고를 검토하고 서비스 운영 현황을 확인합니다."
    />
    <p v-if="error" class="error" role="alert">{{ error }}</p>
    <div class="card live-card">
      <div>
        <h2>발표용 라이브 배심</h2>
        <p class="muted">
          청중이 QR 로 들어와 심리 중인 공개 사건에 투표하고, 마감하면 AI 판결과
          함께 공개됩니다. 사건 하나를 마감할 때마다 AI 판결을 한 번 부릅니다.
        </p>
      </div>
      <AppButton :disabled="liveBusy" @click="startLive"
        >발표 화면 열기</AppButton
      >
    </div>
    <AsyncState :loading="loading">
      <div class="tabs">
        <button
          :class="{ active: tab === 'dashboard' }"
          @click="tab = 'dashboard'"
        >
          대시보드
        </button>
        <button :class="{ active: tab === 'batch' }" @click="tab = 'batch'">
          배치 실행
        </button>
        <button :class="{ active: tab === 'news' }" @click="tab = 'news'">
          오늘의 사건 후보
        </button>
        <button :class="{ active: tab === 'reports' }" @click="tab = 'reports'">
          신고 처리
          <span
            v-if="reports.filter((r) => r.status === 'PENDING').length"
            class="badge red"
            >{{ reports.filter((r) => r.status === "PENDING").length }}</span
          >
        </button>
        <button :class="{ active: tab === 'members' }" @click="tab = 'members'">
          회원 비밀번호
        </button>
      </div>
      <p v-if="msg" class="info-box" style="margin-bottom: 12px">{{ msg }}</p>

      <section v-if="tab === 'members'" class="card">
        <h2>임시 비밀번호 발급</h2>
        <p class="muted">
          본인이 맞는지 먼저 확인하세요. 발급하면 기존 비밀번호는 쓸 수
          없습니다.
        </p>
        <form class="row issue" @submit.prevent="issuePassword">
          <input
            v-model="memberEmail"
            class="input"
            type="email"
            aria-label="회원 이메일"
            placeholder="회원 이메일"
            required
          /><AppButton type="submit">발급하기</AppButton>
        </form>
        <p v-if="temporary" class="info-box" role="status">
          임시 비밀번호 <b>{{ temporary }}</b> · 로그인한 뒤 내 정보에서
          바꾸도록 안내하세요.
        </p>
      </section>

      <!-- 대시보드 (F27) -->
      <section v-if="tab === 'dashboard' && dash" class="stack">
        <div class="grid grid-3">
          <div class="card">
            <p class="muted small">회원</p>
            <p class="num">{{ dash.members }}</p>
          </div>
          <div class="card">
            <p class="muted small">사건</p>
            <p class="num">{{ caseTotal }}</p>
            <p class="row small">
              <span
                v-for="s in dash.casesByStatus"
                :key="s.status"
                class="badge"
                >{{ STATUS[s.status]?.label || s.status }} {{ s.cnt }}</span
              >
            </p>
          </div>
          <div class="card">
            <p class="muted small">AI 호출 (LLM)</p>
            <p class="num">
              {{ dash.llm.calls }}<small class="muted"> 회</small>
            </p>
            <p class="small">
              실패율 {{ (dash.llm.failureRate * 100).toFixed(1) }}% ·
              <span :class="['badge', dash.aiConnected ? 'green' : 'gray']">{{
                dash.aiConnected ? "AI 연결됨" : "AI 꺼짐 (규칙 기반 동작)"
              }}</span>
            </p>
          </div>
        </div>
        <div v-if="dash.llm.byAgent.length" class="card">
          <h3>에이전트별 호출</h3>
          <div class="table-wrap">
            <table class="table">
              <thead>
                <tr>
                  <th>에이전트</th>
                  <th>호출</th>
                  <th>실패</th>
                  <th>평균 지연</th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="a in dash.llm.byAgent" :key="a.agent">
                  <td>{{ a.agent }}</td>
                  <td>{{ a.calls }}</td>
                  <td>{{ a.failures }}</td>
                  <td>
                    {{ Math.round(a.avgLatency || a.avg_latency || 0) }}ms
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>
        <div class="card">
          <div class="between">
            <h3>배치 실행 기록</h3>
            <button class="btn sm" @click="loadDash">새로고침</button>
          </div>
          <div class="table-wrap">
            <table class="table">
              <thead>
                <tr>
                  <th>Job / Step</th>
                  <th>상태</th>
                  <th>읽음</th>
                  <th>씀</th>
                  <th>실패</th>
                  <th>내용</th>
                  <th>시작</th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="l in dash.batchLogs" :key="l.log_id">
                  <td>
                    <b>{{ l.job_name }}</b><br v-if="l.step_name" /><span
                      class="muted small"
                      >{{ l.step_name }}</span
                    >
                  </td>
                  <td>
                    <span
                      :class="[
                        'badge',
                        l.status === 'COMPLETED'
                          ? 'green'
                          : l.status === 'SKIPPED'
                            ? 'amber'
                            : 'red',
                      ]"
                      >{{ l.status }}</span
                    >
                  </td>
                  <td>{{ l.read_count }}</td>
                  <td>{{ l.write_count }}</td>
                  <td>{{ l.fail_count }}</td>
                  <td class="small msg">{{ l.message }}</td>
                  <td class="small muted">{{ timeAgo(l.started_at) }}</td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>
      </section>

      <!-- 배치 즉시 실행 -->
      <section v-if="tab === 'batch'" class="stack">
        <div class="card row">
          <label class="field"
            ><span>기준일 (선택)</span
            ><input v-model="runDate" class="input" type="date"
          /></label>
          <p class="muted small spacer">
            비우면 오늘 기준. 주간 판례집은 기준일이 속한 주(월~일)를 대상으로
            합니다. 스케줄 실행과 달리 관리자 실행은 매번 새 JobInstance 로
            돕니다.
          </p>
        </div>
        <div class="grid grid-2">
          <div v-for="j in jobs" :key="j" class="card stack-sm">
            <div class="between">
              <h3>{{ JOB_INFO[j]?.label || j }}</h3>
              <span class="badge outline">{{ JOB_INFO[j]?.cron }}</span>
            </div>
            <p class="muted small">{{ j }}</p>
            <p class="small">{{ JOB_INFO[j]?.desc }}</p>
            <button class="btn primary" :disabled="!!running" @click="run(j)">
              {{ running === j ? "실행 중…" : "지금 실행" }}
            </button>
          </div>
        </div>
        <div v-if="lastRun" class="card">
          <h3>
            {{ lastRun.job }} ·
            <span
              :class="[
                'badge',
                lastRun.status === 'COMPLETED' ? 'green' : 'red',
              ]"
              >{{ lastRun.status }}</span
            >
          </h3>
          <p class="small">{{ lastRun.message }}</p>
          <pre v-if="lastRun.context" class="ctx">{{
            JSON.stringify(lastRun.context, null, 2)
          }}</pre>
        </div>
      </section>

      <!-- 오늘의 사건 후보 검토 -->
      <section v-if="tab === 'news'" class="stack">
        <p class="info-box">
          AI 가 꺼져 있을 때 키워드 규칙으로만 고른 후보는 바로 공개하지 않고
          여기서 검토합니다. 실제 피해자가 있는 무거운 사건이 "사소한 분쟁"으로
          올라가지 않도록 하기 위해서입니다.
        </p>
        <div class="row">
          <button
            v-for="(label, key) in {
              REVIEW: '검토 대기',
              CONVERTED: 'AI 적합',
              REGISTERED: '등록됨',
              FAILED: 'AI 실패',
            }"
            :key="key"
            :class="['chip', { active: newsStatus === key }]"
            @click="
              newsStatus = key;
              loadNews();
            "
          >
            {{ label }}
          </button>
        </div>
        <div v-for="n in news" :key="n.newsId" class="card stack-sm">
          <div class="row small">
            <span class="badge outline">{{ n.press }}</span><span
              class="badge"
              >{{ n.keyword }}</span
            ><span class="muted">{{ formatDate(n.runDate) }} 수집</span
            ><span class="spacer" /><span class="badge blue"
              >논쟁 점수 {{ n.debateScore ?? "-" }}</span
            >
          </div>
          <a :href="n.url" target="_blank" rel="noopener" class="side-p"
            ><b>{{ n.title }}</b></a
          >
          <template v-if="n.issueCandidate">
            <p class="small">
              <b>사건 제목 후보</b> {{ candidate(n).title }} ·
              {{ candidate(n).category }}
            </p>
            <p class="small muted">{{ candidate(n).summary }}</p>
          </template>
          <div v-if="['REVIEW', 'CONVERTED'].includes(n.status)" class="row">
            <button class="btn primary sm" @click="approve(n)">
              공개 사건으로 등록
            </button>
            <button class="btn sm" @click="rejectNews(n)">반려</button>
          </div>
        </div>
        <p v-if="!news.length" class="empty">해당 상태의 후보가 없습니다.</p>
      </section>

      <!-- 신고 처리 (F26) -->
      <section v-if="tab === 'reports'" class="card">
        <div class="table-wrap">
          <table class="table">
            <thead>
              <tr>
                <th>대상</th>
                <th>내용</th>
                <th>사유</th>
                <th>신고자</th>
                <th>상태</th>
                <th />
              </tr>
            </thead>
            <tbody>
              <tr v-for="r in reports" :key="r.reportId">
                <td>
                  <span class="badge">{{ r.targetType }}</span> #{{
                    r.targetId
                  }}
                </td>
                <td class="small">{{ r.targetPreview }}</td>
                <td class="small">{{ r.reason }}</td>
                <td class="small">
                  {{ r.reporterNickname }}<br /><span class="muted">{{
                    formatDate(r.createdAt)
                  }}</span>
                </td>
                <td>
                  <span
                    :class="[
                      'badge',
                      r.status === 'PENDING'
                        ? 'amber'
                        : r.status === 'BLINDED'
                          ? 'red'
                          : 'gray',
                    ]"
                    >{{ r.status }}</span
                  >
                </td>
                <td>
                  <div v-if="r.status === 'PENDING'" class="row">
                    <button class="btn seal sm" @click="handle(r, 'BLINDED')">
                      가리기</button
                    ><button class="btn sm" @click="handle(r, 'REJECTED')">
                      기각
                    </button>
                  </div>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
        <p v-if="!reports.length" class="empty">신고가 없습니다.</p>
      </section>
    </AsyncState></PageLayout
  >
</template>

<style scoped>
.live-card {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 20px;
  margin-bottom: 18px;
}
.live-card h2 {
  margin: 0 0 4px;
}
.live-card p {
  margin: 0;
}
.issue {
  margin: 16px 0;
}
.issue .input {
  flex: 1;
  min-width: 220px;
}
.num {
  font-family: var(--serif);
  font-size: 2rem;
  font-weight: 800;
  color: var(--brown);
}
.msg {
  max-width: 420px;
  color: var(--ink-2);
}
.ctx {
  background: var(--paper);
  border: 1px solid var(--line);
  border-radius: 8px;
  padding: 10px;
  font-size: 0.82rem;
  overflow-x: auto;
}
</style>
