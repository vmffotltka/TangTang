<script setup>
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppDialog from "@/components/ui/AppDialog.vue";
import AsyncState from "@/components/ui/AsyncState.vue";

import { computed, onMounted, ref } from "vue";
import { useRouter } from "vue-router";
import http from "@/api/http";
import { useAuthStore } from "@/stores/auth";
import CaseCard from "@/components/CaseCard.vue";
import { formatDate, percent } from "@/utils/format";

const auth = useAuthStore();
const router = useRouter();
const page = ref(null);
const tab = ref("cases");
const form = ref({
  nickname: "",
  bio: "",
  currentPassword: "",
  newPassword: "",
});
const msg = ref("");
const error = ref(""),
  loading = ref(true),
  busy = ref(false),
  withdrawOpen = ref(false),
  withdrawPassword = ref(""),
  withdrawError = ref("");

// Elo 변화 꺾은선 (오래된 순)
const chart = computed(() => {
  const h = [...(page.value?.eloHistory || [])].reverse();
  if (!h.length) return null;
  const values = [h[0].beforeElo, ...h.map((x) => x.afterElo)];
  const min = Math.min(...values) - 10;
  const max = Math.max(...values) + 10;
  const W = 600;
  const H = 160;
  const pts = values.map((v, i) => [
    values.length === 1 ? W / 2 : (i / (values.length - 1)) * W,
    H - ((v - min) / (max - min)) * H,
  ]);
  return {
    W,
    H,
    min,
    max,
    path: pts
      .map((p, i) => `${i ? "L" : "M"}${p[0].toFixed(1)},${p[1].toFixed(1)}`)
      .join(" "),
    pts,
    values,
  };
});

async function load() {
  try {
    page.value = await http.get("/members/me");
    form.value.nickname = page.value.member.nickname;
    form.value.bio = page.value.member.bio || "";
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
async function update() {
  if (busy.value) return;
  busy.value = true;
  msg.value = "";
  error.value = "";
  try {
    const body = { nickname: form.value.nickname, bio: form.value.bio };
    if (form.value.newPassword)
      Object.assign(body, {
        currentPassword: form.value.currentPassword,
        newPassword: form.value.newPassword,
      });
    const m = await http.put("/members/me", body);
    auth.setMember({ ...auth.member, nickname: m.nickname, bio: m.bio });
    form.value.currentPassword = form.value.newPassword = "";
    msg.value = "저장했습니다.";
    await load();
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
async function withdraw() {
  if (busy.value) return;
  if (!withdrawPassword.value) {
    withdrawError.value = "비밀번호를 입력해주세요.";
    return;
  }
  busy.value = true;
  withdrawError.value = "";
  try {
    await http.delete("/members/me", {
      data: { password: withdrawPassword.value },
    });
    auth.clear();
    router.push("/");
  } catch (e) {
    withdrawError.value = e.message;
  } finally {
    busy.value = false;
  }
}
onMounted(load);
</script>

<template>
  <PageLayout
    ><AsyncState
      :loading="loading"
      :error="!page ? error : ''"
      retry
      @retry="load"
    >
      <template v-if="page">
        <PageHeading
          eyebrow="MY ACCOUNT"
          :title="`${page.member.nickname} 님의 기록`"
          :description="`${page.member.email} · 가입 ${formatDate(page.member.createdAt)}`"
          ><AppButton to="/my-cases" variant="secondary" icon="briefcase"
            >내 사건 모두 보기</AppButton
          ></PageHeading
        >
        <p v-if="page.member.bio" class="muted" style="margin-bottom: 24px">
          {{ page.member.bio }}
        </p>
        <div class="grid stats">
          <div class="card center">
            <p class="muted small">배심원 참여 점수</p>
            <p class="num">{{ page.member.elo }}</p>
          </div>
          <div class="card center">
            <p class="muted small">다수 의견과의 일치</p>
            <p class="num">
              {{ percent(page.jury.matched, page.jury.total) }}%
            </p>
            <p class="muted small">
              {{ page.jury.total }}건 중 {{ page.jury.matched }}건
            </p>
          </div>
          <div class="card center">
            <p class="muted small">내 사건 결과</p>
            <p class="num">{{ page.record.win }} / {{ page.record.lose }}</p>
            <p class="muted small">
              승소 · 패소 / 화해 {{ page.record.settle }}
            </p>
          </div>
        </div>

        <div class="tabs section">
          <button :class="{ active: tab === 'cases' }" @click="tab = 'cases'">
            내 사건
          </button>
          <button :class="{ active: tab === 'elo' }" @click="tab = 'elo'">
            참여 점수 변화
          </button>
          <button
            :class="{ active: tab === 'account' }"
            @click="tab = 'account'"
          >
            계정
          </button>
        </div>

        <div v-if="tab === 'cases'">
          <div v-if="page.cases.length" class="grid grid-3">
            <CaseCard
              v-for="(c, i) in page.cases"
              :key="c.caseId"
              v-reveal="i"
              :c="c"
              mine
            />
          </div>
          <p v-else class="empty">
            아직 접수하거나 응한 사건이 없습니다.
            <RouterLink to="/cases/new" class="side-p"
              >사건 접수하기</RouterLink
            >
          </p>
        </div>

        <div v-else-if="tab === 'elo'" class="card">
          <template v-if="chart">
            <svg
              :viewBox="`-10 -10 ${chart.W + 20} ${chart.H + 20}`"
              class="chart"
              role="img"
              aria-label="Elo 변화 그래프"
            >
              <path
                :d="chart.path"
                fill="none"
                stroke="var(--brown)"
                stroke-width="2.5"
              />
              <circle
                v-for="(p, i) in chart.pts"
                :key="i"
                :cx="p[0]"
                :cy="p[1]"
                r="4"
                fill="var(--seal)"
              >
                <title>{{ chart.values[i] }}</title>
              </circle>
            </svg>
            <table class="table">
              <thead>
                <tr>
                  <th>사건</th>
                  <th>변화</th>
                  <th>정산</th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="h in page.eloHistory" :key="h.caseId">
                  <td>
                    <RouterLink :to="`/cases/${h.caseId}/verdict`">{{
                      h.title
                    }}</RouterLink>
                  </td>
                  <td :class="h.afterElo >= h.beforeElo ? 'side-p' : 'side-d'">
                    {{ h.beforeElo }} → {{ h.afterElo }} ({{
                      h.afterElo >= h.beforeElo ? "+" : ""
                    }}{{ h.afterElo - h.beforeElo }})
                  </td>
                  <td class="muted small">{{ formatDate(h.createdAt) }}</td>
                </tr>
              </tbody>
            </table>
          </template>
          <p v-else class="empty">
            아직 정산된 투표가 없습니다. 투표한 사건이 선고되면 다음 날 새벽
            정산됩니다.
          </p>
        </div>

        <form v-else class="card stack narrow-form" @submit.prevent="update">
          <h3>기본 정보</h3>
          <label class="field"
            ><span>이메일</span
            ><input class="input" :value="page.member.email" readonly disabled
          /></label>
          <p class="small muted">
            가입 {{ formatDate(page.member.createdAt) }} · 배심원 점수
            {{ page.member.elo }}점. 이 정보는 직접 바꿀 수 없습니다.
          </p>
          <h3>정보 수정</h3>
          <label class="field"
            ><span>한 줄 소개 <small>선택</small></span
            ><input v-model="form.bio" class="input" maxlength="60"
          /></label>
          <label class="field"
            ><span>닉네임</span
            ><input
              v-model="form.nickname"
              class="input"
              minlength="2"
              maxlength="12"
          /></label>
          <label class="field"
            ><span>현재 비밀번호</span
            ><input
              v-model="form.currentPassword"
              class="input"
              type="password"
              autocomplete="current-password"
          /></label>
          <label class="field"
            ><span>새 비밀번호</span
            ><input
              v-model="form.newPassword"
              class="input"
              type="password"
              minlength="8"
              autocomplete="new-password"
            /><small>바꿀 때만 입력하세요.</small></label
          >
          <p v-if="error" class="error">{{ error }}</p>
          <p v-if="msg" class="info-box">{{ msg }}</p>
          <div class="row">
            <AppButton type="submit" :loading="busy">저장</AppButton
            ><span class="spacer" /><button
              type="button"
              class="btn ghost"
              @click="withdrawOpen = true"
            >
              회원 탈퇴
            </button>
          </div>
        </form>
      </template>
      <AppDialog
        v-model="withdrawOpen"
        title="정말 탈퇴하시겠어요?"
        confirm-label="회원 탈퇴"
        :busy="busy"
        @confirm="withdraw"
        ><p>
          계정은 복구할 수 없습니다. 이메일과 닉네임은 익명 처리하며, 종료된
          사건·투표·댓글은 기록으로 남습니다. 진행 중인 재판과 상담을 먼저
          종료해주세요. 같은 이메일로 다시 가입해도 기존 기록은 연결되지
          않습니다.
        </p>
        <label class="field section"
          ><span>현재 비밀번호</span
          ><input
            v-model="withdrawPassword"
            class="input"
            type="password"
            autocomplete="current-password"
        /></label>
        <p v-if="withdrawError" class="error" role="alert">
          {{ withdrawError }}
        </p></AppDialog
      ></AsyncState
    ></PageLayout
  >
</template>

<style scoped>
.stats {
  grid-template-columns: repeat(3, 1fr);
}
.num {
  font-family: var(--serif);
  font-size: 1.8rem;
  font-weight: 550;
  color: var(--brown);
}
.chart {
  width: 100%;
  height: auto;
  margin-bottom: 16px;
}
.narrow-form {
  max-width: 600px;
  padding: 32px;
}
@media (max-width: 640px) {
  .stats {
    grid-template-columns: 1fr;
  }
}
</style>
