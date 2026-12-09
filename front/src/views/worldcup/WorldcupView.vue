<script setup>
/**
 * 여행지 월드컵 (AI 취향 분석)
 * 시작 → 취향 질문(한 번에 하나) → 고른 취향 확인 → 대결(16강 · 32강) → 리포트(+ 여행 코스 → 나의 여행계획에 저장)
 * 대진과 순위는 서버가 관리하고(대진 id 로 찾음), 완성된 리포트만 이 브라우저에 최근 5개까지 보관.
 * /worldcup?start=1 : 시작 화면을 건너뛰고 첫 질문부터, /worldcup/report?id= : 저장된 리포트
 */
import '@/assets/css/worldcup.css'
import { computed, nextTick, onBeforeUnmount, onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { fetchCurrent, fetchQuestions, fetchReport, startWorldcup, undoVote, vote as sendVote } from '@/api/worldcup'
import { getSidoList } from '@/api/regions'
import {
  HERO_IMAGE, currentTournamentId, dateLabel, loadReports, rememberTournament, removeReport, roundName, storeReport, symbolOf,
} from '@/utils/worldcup'
import WcPhoto from '@/components/worldcup/WcPhoto.vue'
import WcTags from '@/components/worldcup/WcTags.vue'
import WcWhy from '@/components/worldcup/WcWhy.vue'
import WcCandidateCard from '@/components/worldcup/WcCandidateCard.vue'
import WcBracket from '@/components/worldcup/WcBracket.vue'
import WcCourse from '@/components/worldcup/WcCourse.vue'

const route = useRoute()
const router = useRouter()
const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches
const wait = (ms) => new Promise((resolve) => setTimeout(resolve, reduceMotion ? 0 : ms))

const screen = ref('none') // intro | quiz | review | loading | match | report
const messageText = ref('')
const messageEl = ref(null)
const busy = ref(false)

function show(name) {
  screen.value = name
  window.scrollTo({ top: 0, behavior: 'instant' })
}

async function message(text = '') {
  messageText.value = text
  if (text) {
    await nextTick()
    messageEl.value?.focus({ preventScroll: true })
  }
}

const loadingText = reactive({ title: '여행지를 고르는 중이에요', text: '' })
function loading(title, text) {
  Object.assign(loadingText, { title, text })
  show('loading')
}

// 제목으로 초점 이동 (화면이 바뀐 것을 화면 낭독기에도 알림)
async function focusEl(id) {
  await nextTick()
  document.getElementById(id)?.focus({ preventScroll: true })
}

/* ---------- 1. 시작 ---------- */

const questions = ref([])
const regions = ref([])
const current = ref(null) // 서버에 남아 있는 대진 (이어서 하기)

const resumeLabel = computed(() => {
  const c = current.value
  if (!c) return ''
  return c.winner ? '지난 대결 결과 보기' : `이어서 하기 · ${roundName(c.roundSize)} ${c.completedMatches}/${c.size - 1}`
})

function begin() {
  if (!questions.value.length) return
  message()
  quizIndex.value = 0
  editingFromReview.value = false
  renderQuiz('forward')
}

function resume() {
  if (!current.value) return
  message()
  renderMatch(current.value)
}

/* ---------- 2. 취향 질문 ---------- */

const answers = reactive({})
const quizIndex = ref(0)
const editingFromReview = ref(false)
const quizDirection = ref('forward')
const quizKey = ref(0) // 질문이 바뀔 때마다 카드를 새로 그려 등장 효과를 다시 보여줌
const picking = ref(null) // 고른 직후 잠깐 강조할 선택지

const question = computed(() => questions.value[quizIndex.value])
const answeredCount = computed(() => Object.keys(answers).length)
const quizBackLabel = computed(() => (editingFromReview.value ? '확인 화면으로' : quizIndex.value === 0 ? '처음으로' : '이전'))

function renderQuiz(direction) {
  quizDirection.value = direction
  quizKey.value++
  picking.value = null
  show('quiz')
  focusEl('wc-quiz-title')
}

async function chooseOption(option) {
  if (busy.value) return
  answers[question.value.key] = option.value
  picking.value = option.value
  busy.value = true
  await wait(320)
  busy.value = false
  if (editingFromReview.value) {
    editingFromReview.value = false
    renderReview()
  } else if (quizIndex.value < questions.value.length - 1) {
    quizIndex.value++
    renderQuiz('forward')
  } else {
    renderReview()
  }
}

function quizBack() {
  if (editingFromReview.value) {
    editingFromReview.value = false
    return renderReview()
  }
  if (quizIndex.value === 0) return show('intro')
  quizIndex.value--
  renderQuiz('back')
}

/* ---------- 3. 고른 취향 확인 ---------- */

const size = ref(16)
const sidoCode = ref('')

function renderReview() {
  show('review')
}

const chosenOption = (q) => [q.left, q.right].find((o) => o.value === answers[q.key])

function editAnswer(index) {
  quizIndex.value = index
  editingFromReview.value = true
  renderQuiz('forward')
}

function restartQuiz() {
  Object.keys(answers).forEach((key) => delete answers[key])
  quizIndex.value = 0
  editingFromReview.value = false
  renderQuiz('back')
}

async function startTournament() {
  if (busy.value) return
  const missing = questions.value.findIndex((q) => !answers[q.key])
  if (missing >= 0) {
    quizIndex.value = missing
    renderQuiz('forward')
    message(`'${questions.value[missing].label}'에서 하나를 골라 주세요.`)
    return
  }
  busy.value = true
  lastRoundSize = 0
  message()
  loading(`${size.value}곳을 고르는 중이에요`, '고른 취향과 관광지 소개를 비교하고 있어요. 조금만 기다려 주세요.')
  try {
    const next = await startWorldcup({ preferences: { ...answers }, sidoCode: sidoCode.value, size: size.value })
    rememberTournament(next.id)
    current.value = next
    if (route.name !== 'worldcup' || Object.keys(route.query).length) router.replace({ name: 'worldcup' })
    renderMatch(next)
  } catch (e) {
    renderReview()
    message(e.message)
  } finally {
    busy.value = false
  }
}

/* ---------- 5. 대결 ---------- */

const state = ref(null)
const matchKey = ref(0)
const matchDirection = ref('forward')
const roundIsNew = ref(false)
const choice = ref(null) // 고른 관광지 (애니메이션)
const showRefresh = ref(false)
const refreshLabel = ref('현재 대진 다시 불러오기')
let lastRoundSize = 0

const roundBadge = computed(() => {
  const s = state.value
  if (!s) return ''
  if (s.winner) return '경기 끝'
  return s.roundSize === 2 ? '결승' : `${roundName(s.roundSize)} · ${s.matchNumber} / ${s.roundSize / 2}경기`
})

function roundStatus(round) {
  const s = state.value.roundSize
  return round.size === s ? 'is-current' : round.size > s ? 'is-done' : ''
}

function renderMatch(next, direction = 'forward') {
  state.value = next
  if (next.winner) return finish()
  show('match')
  showRefresh.value = false
  choice.value = null
  matchDirection.value = direction
  matchKey.value++
  if (lastRoundSize !== next.roundSize) {
    roundIsNew.value = lastRoundSize !== 0
    lastRoundSize = next.roundSize
  } else {
    roundIsNew.value = false
  }
  focusEl('wc-round-title')
}

async function vote(candidate) {
  if (!candidate || busy.value) return
  busy.value = true
  message()
  choice.value = candidate.contentId
  try {
    const [next] = await Promise.all([
      sendVote({ id: state.value.id, matchIndex: state.value.completedMatches, winnerId: candidate.contentId }),
      wait(520),
    ])
    current.value = next
    renderMatch(next)
  } catch (e) {
    choice.value = null
    message(e.message)
    showRefresh.value = true
  } finally {
    busy.value = false
  }
}

async function undo() {
  if (busy.value || !state.value || state.value.completedMatches === 0) return
  busy.value = true
  message()
  try {
    const previous = await undoVote(state.value.id)
    current.value = previous
    renderMatch(previous, 'back')
  } catch (e) {
    message(e.message)
  } finally {
    busy.value = false
  }
}

async function refreshCurrent() {
  if (busy.value) return
  try {
    const latest = await fetchCurrent(state.value?.id || currentTournamentId())
    if (latest) {
      message()
      current.value = latest
      renderMatch(latest)
    } else {
      rememberTournament('')
      current.value = null
      show('intro')
      message('진행 중인 월드컵이 만료됐어요. 새로 시작해 주세요.')
    }
  } catch (e) {
    message(e.message)
  }
}

/* ---------- 6. 리포트 ---------- */

const report = ref(null)
const runnersUp = computed(() => report.value?.standings.filter((s) => s.rank > 1 && s.rank <= 3) ?? [])
const rankLabel = (s) => `${s.rank === 1 ? '우승' : s.rank === 2 ? '준우승' : `공동 ${s.rank}위`} · ${s.wins}번 이김`
const traitWidth = (t, side) => {
  const total = t.leftVotes + t.rightVotes
  return `${total ? ((side === 'left' ? t.leftVotes : t.rightVotes) / total) * 100 : 0}%`
}

async function finish() {
  busy.value = true
  loading('결과를 정리하고 있어요', '우승한 곳과 고른 기록으로 취향 리포트를 만들고 있어요.')
  try {
    const result = await fetchReport(state.value.id)
    if (!storeReport(result)) message('리포트는 만들었지만 브라우저에 저장하지 못했어요. 이 화면에서 확인해 주세요.')
    renderReport(result)
  } catch (e) {
    show('match')
    refreshLabel.value = '리포트 다시 불러오기'
    showRefresh.value = true
    message(e.message)
  } finally {
    busy.value = false
  }
}

function renderReport(value) {
  report.value = value
  show('report')
  if (route.query.id !== value.id) router.replace({ name: 'worldcup-report', query: { id: value.id } })
  focusEl('wc-report-title')
}

function again() {
  message()
  router.replace({ name: 'worldcup' })
  if (Object.keys(answers).length === questions.value.length) renderReview()
  else show('intro')
}

function scrollToCourse() {
  document.getElementById('wc-course')?.scrollIntoView({ behavior: reduceMotion ? 'auto' : 'smooth', block: 'start' })
}

// 리포트 섹션이 화면에 들어오면 나타나게 (.wc-reveal → .is-in)
let revealObserver = null
const vReveal = {
  mounted(el) {
    if (reduceMotion || !('IntersectionObserver' in window)) return el.classList.add('is-in')
    revealObserver ??= new IntersectionObserver(
      (entries) => entries.forEach((entry) => {
        if (!entry.isIntersecting) return
        entry.target.classList.add('is-in')
        revealObserver.unobserve(entry.target)
      }),
      { threshold: 0.1, rootMargin: '0px 0px -40px 0px' },
    )
    revealObserver.observe(el)
  },
  unmounted(el) {
    revealObserver?.unobserve(el)
  },
}

/* ---------- 대진표 · 지난 리포트 (화면 위에 띄우는 패널) ---------- */

const sheet = ref(null) // 'bracket' | 'history'
const sheetBracket = ref([])
const history = ref([])

async function openSheet(name) {
  if (name === 'history') history.value = loadReports()
  sheet.value = name
  await nextTick()
  document.querySelector('.wc-sheet:not([hidden]) .wc-sheet-close')?.focus()
}

function openBracket(bracket) {
  sheetBracket.value = bracket ?? []
  openSheet('bracket')
}

function openSavedReport(saved) {
  if (busy.value) return
  message()
  sheet.value = null
  renderReport(saved)
}

function deleteSavedReport(saved) {
  if (!removeReport(saved.id)) return message('브라우저 저장 공간에 접근하지 못했어요.')
  history.value = loadReports()
}

/* ---------- 키보드: ← → 로 고르기, Esc 로 패널 닫기 ---------- */

function onKeydown(event) {
  if (event.key === 'Escape') {
    sheet.value = null
    return
  }
  if (event.altKey || event.ctrlKey || event.metaKey || /^(INPUT|SELECT|TEXTAREA)$/.test(document.activeElement?.tagName || '')) return
  if (!['ArrowLeft', 'ArrowRight'].includes(event.key) || sheet.value) return
  const index = event.key === 'ArrowLeft' ? 0 : 1
  if (screen.value === 'quiz' && question.value) {
    event.preventDefault()
    chooseOption([question.value.left, question.value.right][index])
  } else if (screen.value === 'match' && state.value && !state.value.winner) {
    event.preventDefault()
    vote([state.value.left, state.value.right][index])
  }
}

/* ---------- 시작 ---------- */

onMounted(async () => {
  document.addEventListener('keydown', onKeydown)
  const requestedId = typeof route.query.id === 'string' ? route.query.id : ''
  // 메인의 '시작하기'(?start=1)로 들어오면 시작 화면을 건너뛰고 첫 질문부터
  const startNow = 'start' in route.query && !requestedId
  const saved = loadReports().find((r) => r.id === requestedId)
  if (saved) renderReport(saved)
  try {
    const [options, sido, latest] = await Promise.all([fetchQuestions(), getSidoList().catch(() => []), fetchCurrent(currentTournamentId()).catch(() => null)])
    questions.value = options
    regions.value = sido
    current.value = latest
    if (!latest) rememberTournament('')
    if (saved) return
    if (startNow) {
      router.replace({ name: 'worldcup' })
      quizIndex.value = 0
      renderQuiz('forward')
      return
    }
    // 메뉴로 들어오면 항상 시작 화면부터. 진행 중인 대진은 '이어서 하기'로 고를 수 있게
    show('intro')
    if (requestedId) message('이 리포트를 이 브라우저에서 찾을 수 없어요. 지난 리포트에서 확인하거나 새로 시작해 주세요.')
  } catch (e) {
    show('intro')
    message(`${e.message} 페이지를 새로고침해 다시 시도해 주세요.`)
  }
})

onBeforeUnmount(() => {
  document.removeEventListener('keydown', onKeydown)
  revealObserver?.disconnect()
})
</script>

<template>
  <main class="worldcup">
    <div v-show="messageText" ref="messageEl" class="wc-message" role="status" tabindex="-1">{{ messageText }}</div>

    <!-- 1. 시작: 문구와 그림만 보여 주고 시작하기 -->
    <section v-if="screen === 'intro'" class="wc-screen wc-intro" aria-labelledby="wc-title">
      <div class="wc-intro-copy">
        <span class="wc-pill">여행지 월드컵</span>
        <h1 id="wc-title">둘 중에<br /><em>더 가고 싶은 곳</em>을<br />골라 보세요</h1>
        <p>좋아하는 여행 스타일 12가지를 고르면 어울리는 관광지로 대진을 짜 드려요.<br />끝까지 고르면 내 여행 취향과 여행 코스까지 정리해 드려요.</p>
        <div class="wc-intro-actions">
          <button type="button" class="wc-primary wc-primary-lg" :disabled="!questions.length" @click="begin">시작하기 <span aria-hidden="true">→</span></button>
          <button v-if="current" type="button" class="wc-secondary" @click="resume">{{ resumeLabel }}</button>
        </div>
        <div class="wc-intro-meta">
          <span>취향 질문 12개</span><span>16강 · 32강</span><span>여행 코스 추천</span>
          <button type="button" class="wc-text-button" @click="openSheet('history')">지난 리포트 <span aria-hidden="true">↗</span></button>
        </div>
      </div>
      <figure class="wc-intro-art">
        <img :src="HERO_IMAGE" width="1536" height="1024" alt="산과 바다, 전통 건축과 도시 사이를 기차와 자전거로 여행하는 일러스트" fetchpriority="high" />
        <figcaption>어디로 갈까요?</figcaption>
      </figure>
    </section>

    <!-- 2. 취향 질문: 한 번에 하나씩 -->
    <section v-else-if="screen === 'quiz' && question" class="wc-screen wc-quiz" aria-labelledby="wc-quiz-title">
      <div class="wc-screen-top">
        <button type="button" class="wc-back" @click="quizBack"><span aria-hidden="true">←</span> {{ quizBackLabel }}</button>
        <div class="wc-quiz-progress">
          <span>{{ quizIndex + 1 }} / {{ questions.length }}</span>
          <div class="wc-progress" role="progressbar" aria-label="취향 질문 진행" aria-valuemin="0" :aria-valuemax="questions.length" :aria-valuenow="answeredCount">
            <span :style="{ width: `${(quizIndex / questions.length) * 100}%` }"></span>
          </div>
        </div>
        <span class="wc-top-spacer"></span>
      </div>
      <div :key="quizKey" class="wc-quiz-card" :class="`is-${quizDirection}`">
        <span class="wc-eyebrow">QUESTION {{ String(quizIndex + 1).padStart(2, '0') }}</span>
        <h2 id="wc-quiz-title" class="wc-quiz-title" tabindex="-1">{{ question.label }}</h2>
        <div class="wc-quiz-options">
          <template v-for="(option, i) in [question.left, question.right]" :key="option.value">
            <span v-if="i" class="wc-or" aria-hidden="true">또는</span>
            <button type="button" class="wc-option" :aria-pressed="answers[question.key] === option.value"
              :class="{ 'is-selected': answers[question.key] === option.value, 'is-dimmed': picking && picking !== option.value }" @click="chooseOption(option)">
              <span class="wc-option-emoji" aria-hidden="true">{{ symbolOf(option.value) }}</span>
              <strong>{{ option.label }}</strong><small>{{ option.description }}</small>
            </button>
          </template>
        </div>
      </div>
      <p class="wc-hint">키보드 ← → 로도 고를 수 있어요</p>
    </section>

    <!-- 3. 고른 취향 확인 → 수정하거나 시작 -->
    <section v-else-if="screen === 'review'" class="wc-screen wc-review" aria-labelledby="wc-review-title">
      <div class="wc-screen-top">
        <button type="button" class="wc-back" @click="quizIndex = questions.length - 1; renderQuiz('back')"><span aria-hidden="true">←</span> 이전</button>
        <span class="wc-eyebrow">마지막 확인</span>
        <span class="wc-top-spacer"></span>
      </div>
      <div class="wc-review-body">
        <h2 id="wc-review-title">이렇게 고르셨어요</h2>
        <p>바꾸고 싶은 항목을 누르면 다시 고를 수 있어요.</p>
        <div class="wc-review-list">
          <button v-for="(q, i) in questions" :key="q.key" type="button" class="wc-review-item" :style="{ '--i': i }" @click="editAnswer(i)">
            <span class="wc-review-emoji" aria-hidden="true">{{ chosenOption(q) ? symbolOf(chosenOption(q).value) : '❔' }}</span>
            <span class="wc-review-text"><small>{{ q.label }}</small><strong>{{ chosenOption(q)?.label ?? '아직 안 골랐어요' }}</strong></span>
            <span class="wc-review-edit">바꾸기</span>
          </button>
        </div>
        <div class="wc-review-settings">
          <div class="wc-segment" role="radiogroup" aria-label="대진 크기">
            <label><input v-model="size" type="radio" name="size" :value="16" /><span><strong>16강</strong><small>15번 고르기</small></span></label>
            <label><input v-model="size" type="radio" name="size" :value="32" /><span><strong>32강</strong><small>31번 고르기</small></span></label>
          </div>
          <label class="wc-region" for="wc-region">
            <span>지역</span>
            <select id="wc-region" v-model="sidoCode" class="form-select">
              <option value="">전국</option>
              <option v-for="r in regions" :key="r.code" :value="r.code">{{ r.name }}</option>
            </select>
          </label>
        </div>
        <div class="wc-review-actions">
          <button type="button" class="wc-secondary" @click="restartQuiz">처음부터 다시</button>
          <button type="button" class="wc-primary wc-primary-lg" :disabled="busy" @click="startTournament">이대로 시작하기 <span aria-hidden="true">→</span></button>
        </div>
      </div>
    </section>

    <!-- 4. 불러오는 중 -->
    <section v-else-if="screen === 'loading'" class="wc-screen wc-loading" aria-live="polite">
      <div class="wc-loading-art"><img :src="HERO_IMAGE" alt="" width="1536" height="1024" /></div>
      <div class="wc-route" role="status"><span class="visually-hidden">불러오는 중</span><span class="wc-route-train" aria-hidden="true">🚆</span></div>
      <h1>{{ loadingText.title }}</h1>
      <p>{{ loadingText.text }}</p>
    </section>

    <!-- 5. 대결 -->
    <section v-else-if="screen === 'match' && state" class="wc-screen wc-match" aria-labelledby="wc-round-title">
      <div class="wc-match-top">
        <button type="button" class="wc-back" :disabled="state.completedMatches === 0 || busy" @click="undo"><span aria-hidden="true">←</span> 이전 경기</button>
        <div class="wc-match-status">
          <span :key="`badge-${state.roundSize}`" class="wc-pill wc-round-badge" :class="{ 'is-new': roundIsNew }">{{ roundBadge }}</span>
          <ol :key="`rounds-${state.roundSize}`" class="wc-rounds" :class="{ 'is-new': roundIsNew }" aria-label="라운드 진행">
            <template v-for="(round, i) in state.bracket" :key="round.size">
              <li v-if="i" class="wc-round-sep" aria-hidden="true">›</li>
              <li class="wc-round" :class="roundStatus(round)" :aria-current="roundStatus(round) === 'is-current' ? 'step' : undefined">
                <span v-if="roundStatus(round) === 'is-done'" aria-hidden="true">✓</span>{{ round.label }}
              </li>
            </template>
          </ol>
        </div>
        <button type="button" class="wc-text-button" aria-haspopup="dialog" @click="openBracket(state.bracket)">대진표 보기</button>
      </div>
      <div class="wc-match-progress">
        <div class="wc-progress" role="progressbar" aria-label="전체 대결 진행" aria-valuemin="0" :aria-valuemax="state.size - 1" :aria-valuenow="state.completedMatches">
          <span :style="{ width: `${(state.completedMatches / (state.size - 1)) * 100}%` }"></span>
        </div>
        <span>{{ state.completedMatches }} / {{ state.size - 1 }}</span>
      </div>
      <h1 id="wc-round-title" class="wc-match-title" tabindex="-1">
        {{ state.winner ? '우승한 곳이 정해졌어요' : state.roundSize === 2 ? '마지막이에요. 어디가 더 가고 싶어요?' : '어디가 더 가고 싶어요?' }}
      </h1>
      <div v-if="!state.winner" :key="matchKey" class="wc-contenders is-fresh" :class="{ 'is-back': matchDirection === 'back' }">
        <button v-for="(c, i) in [state.left, state.right]" :key="c.contentId" type="button" class="wc-contender" :disabled="!!choice"
          :class="{ 'is-picked': choice === c.contentId, 'is-dropped': choice && choice !== c.contentId }"
          :aria-label="`${c.title} 선택 (${i ? '→' : '←'} 키)`" @click="vote(c)">
          <WcPhoto :candidate="c" eager />
          <span class="wc-contender-body">
            <span class="wc-eyebrow">{{ c.contentType }}</span>
            <strong class="wc-contender-title">{{ c.title }}</strong>
            <span class="wc-address">{{ c.addr || '주소 정보 없음' }}</span>
            <WcTags :candidate="c" :preferences="state.preferences" />
            <span class="wc-evidence-preview">{{ c.overview || '등록된 소개가 없어요.' }}</span>
            <span class="wc-pick-label">여기 갈래요 <span aria-hidden="true">→</span></span>
          </span>
        </button>
      </div>
      <p class="wc-note">{{ state.notice }}</p>
      <button v-if="showRefresh" type="button" class="btn btn-outline-secondary btn-sm align-self-center" @click="state.winner ? finish() : refreshCurrent()">{{ refreshLabel }}</button>
    </section>

    <!-- 6. 리포트 (여기부터는 스크롤) -->
    <section v-else-if="screen === 'report' && report" :key="report.id" class="wc-report" aria-labelledby="wc-report-title">
      <div class="wc-report-hero">
        <article class="wc-winner">
          <WcPhoto :candidate="report.winner" eager />
          <div class="wc-winner-copy">
            <span class="wc-eyebrow">🏆 최종 우승 · {{ report.size }}강</span>
            <h1 id="wc-report-title" tabindex="-1">{{ report.winner.title }}</h1>
            <span class="wc-address">{{ report.winner.addr }}</span>
            <WcTags :candidate="report.winner" :preferences="report.preferences" />
            <WcWhy :candidate="report.winner" :preferences="report.preferences" />
          </div>
        </article>
        <section class="wc-insight">
          <span class="wc-eyebrow">{{ report.aiUsed ? 'AI가 본 내 취향' : '고른 기록으로 본 내 취향' }} · {{ dateLabel(report.createdAt) }}</span>
          <h2>{{ report.headline }}</h2>
          <p>{{ report.summary }}</p>
          <div class="wc-hero-actions">
            <a class="wc-primary" href="#wc-course" @click.prevent="scrollToCourse">여행 코스 짜기 <span aria-hidden="true">↓</span></a>
            <button type="button" class="wc-secondary" @click="openBracket(report.bracket)">대진표 보기</button>
          </div>
        </section>
      </div>

      <WcCourse v-reveal :report="report" :reduce-motion="reduceMotion" />

      <section v-reveal class="wc-report-section wc-reveal">
        <h2>처음 고른 취향과 실제로 고른 곳</h2>
        <p>처음에 고른 취향과, 실제로 고른 여행지 소개에 나온 표현을 비교했어요.</p>
        <div class="wc-declared"><span v-for="(p, i) in report.preferences" :key="p.key" class="wc-tag" :style="{ '--i': i }">{{ p.choice }}</span></div>
        <div class="wc-traits">
          <article v-for="(t, i) in report.traits" :key="t.label" class="wc-trait" :style="{ '--i': i }">
            <h3>{{ t.label }} <span class="text-secondary">· {{ t.declared }}</span></h3>
            <div class="wc-trait-labels"><span>{{ t.left }} {{ t.leftVotes }}회</span><span>{{ t.right }} {{ t.rightVotes }}회</span></div>
            <div class="wc-trait-bar" aria-hidden="true"><span :style="{ width: traitWidth(t, 'left') }"></span><span :style="{ width: traitWidth(t, 'right') }"></span></div>
            <p>{{ t.explanation }}</p>
          </article>
        </div>
        <p class="wc-note">횟수는 고른 여행지 소개에 해당 표현이 나온 경기 수예요. 같은 곳을 여러 번 고르면 그만큼 더 세고, 한 곳에 양쪽 표현이 다 있을 수도 있어요. 성격 검사 점수는 아니에요.</p>
      </section>

      <section v-reveal class="wc-report-section wc-reveal">
        <h2>아깝게 떨어진 곳</h2>
        <p>다음 여행 후보로 괜찮은 곳들이에요. 3·4위전은 없어서 둘 다 공동 3위예요.</p>
        <div class="wc-candidate-grid">
          <WcCandidateCard v-for="s in runnersUp" :key="s.candidate.contentId" :candidate="s.candidate" :preferences="report.preferences"
            :label="`${s.rank === 2 ? '준우승' : '공동 3위'} · ${s.wins}번 이김`" />
        </div>
      </section>
      <section v-if="report.alternatives.length" v-reveal class="wc-report-section wc-reveal">
        <h2>이런 곳도 있어요</h2>
        <p>이번 대진에는 없었지만 처음 고른 취향과 잘 맞는 곳이에요.</p>
        <div class="wc-candidate-grid">
          <WcCandidateCard v-for="c in report.alternatives" :key="c.contentId" :candidate="c" :preferences="report.preferences" label="추천 후보" />
        </div>
      </section>

      <section v-reveal class="wc-report-section wc-reveal">
        <details class="wc-records">
          <summary>대진표 펼치기 <small>{{ report.size }}곳 · 라운드별 선택</small></summary>
          <div class="wc-bracket-wrap is-report"><WcBracket :bracket="report.bracket" /></div>
        </details>
        <details class="wc-records">
          <summary>대진에 나온 {{ report.size }}곳 모두 보기</summary>
          <div class="wc-candidate-grid">
            <WcCandidateCard v-for="s in report.standings" :key="s.candidate.contentId" :candidate="s.candidate" :preferences="report.preferences" :label="rankLabel(s)" />
          </div>
        </details>
      </section>
      <p v-reveal class="wc-note wc-reveal">{{ report.notice }}<br />소개 글을 바탕으로 한 해석이에요. 운영 시간·요금·교통편은 방문 전에 꼭 확인하세요.</p>
      <div v-reveal class="wc-report-footer wc-reveal">
        <button type="button" class="wc-primary" @click="again">취향 바꿔서 다시 하기 <span aria-hidden="true">→</span></button>
        <p class="wc-note">리포트는 이 브라우저의 ‘지난 리포트’에 저장돼요.</p>
      </div>
    </section>

    <!-- 대진표 · 지난 리포트: 화면 위에 띄우는 패널 (상단 메뉴보다 위에 뜨도록 body 아래에) -->
    <Teleport to="body">
      <div class="wc-sheet" role="dialog" aria-modal="true" aria-labelledby="wc-bracket-title" :hidden="sheet !== 'bracket'">
        <div class="wc-sheet-backdrop" @click="sheet = null"></div>
        <div class="wc-sheet-body">
          <div class="wc-sheet-head"><h2 id="wc-bracket-title">대진표</h2><button type="button" class="wc-sheet-close" aria-label="대진표 닫기" @click="sheet = null">✕</button></div>
          <div class="wc-bracket-wrap"><WcBracket v-if="sheet === 'bracket'" :bracket="sheetBracket" /></div>
        </div>
      </div>
      <div class="wc-sheet" role="dialog" aria-modal="true" aria-labelledby="wc-history-title" :hidden="sheet !== 'history'">
        <div class="wc-sheet-backdrop" @click="sheet = null"></div>
        <div class="wc-sheet-body wc-sheet-narrow">
          <div class="wc-sheet-head"><h2 id="wc-history-title">지난 리포트</h2><button type="button" class="wc-sheet-close" aria-label="지난 리포트 닫기" @click="sheet = null">✕</button></div>
          <p class="wc-note text-start">이 브라우저에 최근 5개까지 저장돼요. 브라우저 데이터를 지우면 같이 지워져요.</p>
          <div>
            <p v-if="!history.length" class="mb-0">아직 완성한 리포트가 없어요.</p>
            <div v-for="r in history" :key="r.id" class="wc-history-row">
              <button type="button" @click="openSavedReport(r)"><strong>{{ r.winner.title }}</strong><small>{{ dateLabel(r.createdAt) }} · {{ r.size }}강 · {{ r.headline }}</small></button>
              <button type="button" class="wc-text-button" :aria-label="`${r.winner.title} 리포트 삭제`" @click="deleteSavedReport(r)">삭제</button>
            </div>
          </div>
        </div>
      </div>
    </Teleport>
  </main>
</template>
