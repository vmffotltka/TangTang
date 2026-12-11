<script setup>
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import http from '@/api/http'
import { useAuthStore } from '@/stores/auth'
import CaseCard from '@/components/CaseCard.vue'
import { formatDate, percent } from '@/utils/format'

const auth = useAuthStore()
const router = useRouter()
const page = ref(null)
const tab = ref('cases')
const form = ref({ nickname: '', bio: '', currentPassword: '', newPassword: '' })
const msg = ref('')
const error = ref('')

// Elo 변화 꺾은선 (오래된 순)
const chart = computed(() => {
  const h = [...(page.value?.eloHistory || [])].reverse()
  if (!h.length) return null
  const values = [h[0].beforeElo, ...h.map((x) => x.afterElo)]
  const min = Math.min(...values) - 10
  const max = Math.max(...values) + 10
  const W = 600
  const H = 160
  const pts = values.map((v, i) => [values.length === 1 ? W / 2 : (i / (values.length - 1)) * W, H - ((v - min) / (max - min)) * H])
  return { W, H, min, max, path: pts.map((p, i) => `${i ? 'L' : 'M'}${p[0].toFixed(1)},${p[1].toFixed(1)}`).join(' '), pts, values }
})

async function load() {
  page.value = await http.get('/members/me')
  form.value.nickname = page.value.member.nickname
  form.value.bio = page.value.member.bio || ''
}
async function update() {
  msg.value = ''
  error.value = ''
  try {
    const body = { nickname: form.value.nickname, bio: form.value.bio }
    if (form.value.newPassword) Object.assign(body, { currentPassword: form.value.currentPassword, newPassword: form.value.newPassword })
    const m = await http.put('/members/me', body)
    auth.setMember({ ...auth.member, nickname: m.nickname })
    form.value.currentPassword = form.value.newPassword = ''
    msg.value = '저장했습니다.'
    await load()
  } catch (e) {
    error.value = e.message
  }
}
async function withdraw() {
  const notice = [
    '정말 탈퇴할까요?',
    '',
    '· 이메일 · 닉네임은 지워지고 "탈퇴회원"으로 바뀝니다.',
    '· 선고된 사건, 배심원 투표, 글 · 댓글은 익명으로 남습니다.',
    '· 선고 전 사건이 있으면 탈퇴할 수 없습니다 (변론 전 사건은 먼저 취하).',
    '· 같은 이메일로 다시 가입할 수 있지만 기록은 이어지지 않습니다.',
  ].join('\n')
  if (!confirm(notice)) return
  const password = prompt('비밀번호를 입력해 주세요.')
  if (!password) return
  try {
    await http.delete('/members/me', { data: { password } })
    auth.clear()
    router.push('/')
  } catch (e) {
    alert(e.message)
  }
}
onMounted(load)
</script>

<template>
  <div class="container">
    <template v-if="page">
      <div class="page-head"><p class="eyebrow">마이페이지</p><h1>{{ page.member.nickname }}</h1><p>{{ page.member.email }} · 가입 {{ formatDate(page.member.createdAt) }}</p><p v-if="page.member.bio" class="muted">{{ page.member.bio }}</p></div>
      <div class="grid stats">
        <div class="card center"><p class="muted small">배심원 논리력</p><p class="num">{{ page.member.elo }}</p></div>
        <div class="card center"><p class="muted small">배심원 적중</p><p class="num">{{ percent(page.jury.matched, page.jury.total) }}%</p><p class="muted small">{{ page.jury.total }}건 중 {{ page.jury.matched }}건</p></div>
        <div class="card center"><p class="muted small">내 재판 전적</p><p class="num">{{ page.record.win }}승 {{ page.record.lose }}패</p><p class="muted small">화해 {{ page.record.settle }}</p></div>
      </div>

      <div class="tabs section">
        <button :class="{ active: tab === 'cases' }" @click="tab = 'cases'">내 사건</button>
        <button :class="{ active: tab === 'elo' }" @click="tab = 'elo'">논리력 변화</button>
        <button :class="{ active: tab === 'account' }" @click="tab = 'account'">계정</button>
      </div>

      <div v-if="tab === 'cases'">
        <div v-if="page.cases.length" class="grid grid-3"><CaseCard v-for="(c, i) in page.cases" :key="c.caseId" v-reveal="i" :c="c" /></div>
        <p v-else class="empty">아직 접수하거나 응한 사건이 없습니다. <RouterLink to="/cases/new" class="side-p">사건 접수하기</RouterLink></p>
      </div>

      <div v-else-if="tab === 'elo'" class="card">
        <template v-if="chart">
          <svg :viewBox="`-10 -10 ${chart.W + 20} ${chart.H + 20}`" class="chart" role="img" aria-label="Elo 변화 그래프">
            <path :d="chart.path" fill="none" stroke="var(--brown)" stroke-width="2.5" />
            <circle v-for="(p, i) in chart.pts" :key="i" :cx="p[0]" :cy="p[1]" r="4" fill="var(--seal)"><title>{{ chart.values[i] }}</title></circle>
          </svg>
          <table class="table">
            <thead><tr><th>사건</th><th>변화</th><th>정산</th></tr></thead>
            <tbody>
              <tr v-for="h in page.eloHistory" :key="h.caseId">
                <td><RouterLink :to="`/cases/${h.caseId}/verdict`">{{ h.title }}</RouterLink></td>
                <td :class="h.afterElo >= h.beforeElo ? 'side-p' : 'side-d'">{{ h.beforeElo }} → {{ h.afterElo }} ({{ h.afterElo >= h.beforeElo ? '+' : '' }}{{ h.afterElo - h.beforeElo }})</td>
                <td class="muted small">{{ formatDate(h.createdAt) }}</td>
              </tr>
            </tbody>
          </table>
        </template>
        <p v-else class="empty">아직 정산된 투표가 없습니다. 투표한 사건이 선고되면 다음 날 새벽 정산됩니다.</p>
      </div>

      <form v-else class="card stack narrow-form" @submit.prevent="update">
        <h3>바꿀 수 없는 정보</h3>
        <label class="field"><span>이메일 (로그인 아이디)</span><input class="input" :value="page.member.email" readonly disabled /></label>
        <label class="field"><span>가입일 · 배심원 논리력</span><input class="input" :value="`${formatDate(page.member.createdAt)} · ${page.member.elo}점`" readonly disabled /><small>논리력 점수는 배심원 투표 결과로만 바뀝니다.</small></label>
        <h3>바꿀 수 있는 정보</h3>
        <label class="field"><span>닉네임</span><input v-model="form.nickname" class="input" minlength="2" maxlength="12" /></label>
        <label class="field"><span>한 줄 소개 <span class="muted small">선택</span></span><input v-model="form.bio" class="input" maxlength="60" placeholder="비워 두면 지워집니다" /></label>
        <label class="field"><span>현재 비밀번호</span><input v-model="form.currentPassword" class="input" type="password" autocomplete="current-password" /></label>
        <label class="field"><span>새 비밀번호</span><input v-model="form.newPassword" class="input" type="password" minlength="8" autocomplete="new-password" /><small>바꿀 때만 입력하세요.</small></label>
        <p v-if="error" class="error">{{ error }}</p>
        <p v-if="msg" class="info-box">{{ msg }}</p>
        <div class="row"><button class="btn primary">저장</button><span class="spacer" /><button type="button" class="btn ghost" @click="withdraw">회원 탈퇴</button></div>
      </form>
    </template>
  </div>
</template>

<style scoped>
.stats { grid-template-columns: repeat(3, 1fr); }
.num { font-family: var(--serif); font-size: 1.8rem; font-weight: 800; color: var(--brown); }
.chart { width: 100%; height: auto; margin-bottom: 16px; }
.narrow-form { max-width: 480px; }
@media (max-width: 640px) { .stats { grid-template-columns: 1fr; } }
</style>
