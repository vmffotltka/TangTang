<script setup>
import { computed, nextTick, ref, watch } from 'vue'
import { makeCourse } from '@/api/worldcup'
import { savePlan } from '@/api/plans'
import { toDateString } from '@/utils/format'
import { dayColor, km } from '@/utils/worldcup'
import { useUiStore } from '@/stores/ui'
import WcPhoto from './WcPhoto.vue'

/**
 * 리포트의 여행 코스: 우승한 곳에서 출발해 상위 여행지와 근처 관광지를 가까운 순서로 이어 일차별 코스를 만들고,
 * 출발일을 골라 '나의 여행계획'(F104)에 저장
 */
const props = defineProps({ report: { type: Object, required: true }, reduceMotion: { type: Boolean, default: false } })

const ui = useUiStore()
const resultEl = ref(null)
const saveBoxEl = ref(null)
const startInput = ref(null)

const days = ref(1)
const transport = ref('car')
const busy = ref(false)
const error = ref('')
const course = ref(null)
const startDate = ref('')
const saveState = ref({ busy: false, message: '', needLogin: false, saved: null })

// 리포트가 바뀌면 처음 상태로 (이동 수단은 처음 고른 취향을 따름)
watch(
  () => props.report.id,
  () => {
    days.value = 1
    transport.value = props.report.preferences.find((p) => p.key === 'transport')?.value === 'public' ? 'public' : 'car'
    course.value = null
    error.value = ''
  },
  { immediate: true },
)

const courseIds = computed(() =>
  [...new Set([...props.report.standings.map((s) => s.candidate.contentId), ...props.report.alternatives.map((c) => c.contentId)])].slice(0, 16),
)

async function make() {
  if (busy.value) return
  busy.value = true
  error.value = ''
  course.value = null
  try {
    course.value = await makeCourse({ contentIds: courseIds.value, days: days.value, transport: transport.value })
    startDate.value = toDateString(new Date(Date.now() + 86400000))
    saveState.value = { busy: false, message: '', needLogin: false, saved: null }
    // 만든 코스가 바로 눈에 띄도록 결과 위치로 (상단 메뉴 높이만큼 띄움)
    await nextTick()
    const header = document.querySelector('.app-header, header')?.offsetHeight ?? 64
    const top = resultEl.value.getBoundingClientRect().top + window.scrollY
    window.scrollTo({ top: top - header - 16, behavior: props.reduceMotion ? 'auto' : 'smooth' })
  } catch (e) {
    error.value = e.message
  } finally {
    busy.value = false
  }
}

const period = computed(() => (course.value?.days === 1 ? '당일치기' : `${course.value.days - 1}박 ${course.value.days}일`))
const stopCount = computed(() => course.value?.plan.reduce((sum, d) => sum + d.stops.length, 0) ?? 0)

// 일차별 정류장에 1부터 이어지는 번호
const numberedPlan = computed(() => {
  let n = 0
  return (course.value?.plan ?? []).map((day) => ({ ...day, stops: day.stops.map((s) => ({ ...s, n: ++n })) }))
})

/* ---------- 지도 타일 없이 좌표만으로 그린 동선 미리보기 (일차별 색) ---------- */

const W = 320
const H = 240
const PAD = 26
const route = computed(() => {
  const plan = numberedPlan.value
  const stops = plan.flatMap((d) => d.stops)
  if (!stops.length) return { lines: [], dots: [] }
  const lats = stops.map((s) => s.lat)
  const midLat = (Math.min(...lats) + Math.max(...lats)) / 2
  const cos = Math.cos((midLat * Math.PI) / 180)
  const xs = stops.map((s) => s.lng * cos)
  const [minX, maxX, minY, maxY] = [Math.min(...xs), Math.max(...xs), Math.min(...lats), Math.max(...lats)]
  const scale = Math.min((W - PAD * 2) / Math.max(maxX - minX, 1e-4), (H - PAD * 2) / Math.max(maxY - minY, 1e-4))
  const point = (s) => [
    (PAD + (s.lng * cos - minX) * scale + (W - PAD * 2 - (maxX - minX) * scale) / 2).toFixed(1),
    (PAD + (maxY - s.lat) * scale + (H - PAD * 2 - (maxY - minY) * scale) / 2).toFixed(1),
  ]
  return {
    lines: plan.map((d) => ({ day: d.day, points: d.stops.map((s) => point(s).join(',')).join(' ') })),
    dots: plan.flatMap((d) => d.stops.map((s) => ({ day: d.day, n: s.n, xy: point(s) }))),
  }
})

/* ---------- 나의 여행계획에 저장 ---------- */

function scrollToSave() {
  saveBoxEl.value?.scrollIntoView({ behavior: props.reduceMotion ? 'auto' : 'smooth', block: 'center' })
  startInput.value?.focus({ preventScroll: true })
}

async function save() {
  const c = course.value
  if (!c || saveState.value.busy) return
  if (!startDate.value) {
    saveState.value = { ...saveState.value, message: '출발일을 골라 주세요.', needLogin: false }
    return
  }
  const end = new Date(`${startDate.value}T00:00:00`)
  end.setDate(end.getDate() + c.days - 1)
  const title = `${props.report.winner.title} 여행`.slice(0, 50)
  const memo = [c.notice, ...c.plan.map((d) => `${d.day}일차: ${d.title}${d.note ? ` - ${d.note}` : ''}`)].join('\n').slice(0, 1000)
  const places = c.plan.flatMap((d) => d.stops.map((s) => ({ contentId: s.contentId, day: d.day })))
  saveState.value = { busy: true, message: '', needLogin: false, saved: null }
  try {
    const { plan } = await savePlan({ title, startDate: startDate.value, endDate: toDateString(end), budget: 0, memo, places })
    saveState.value = { busy: false, message: '', needLogin: false, saved: { id: plan.id, title, start: startDate.value, count: places.length } }
  } catch (e) {
    saveState.value = { busy: false, message: e.status === 401 ? '로그인하면 저장할 수 있어요.' : e.message, needLogin: e.status === 401, saved: null }
  }
}
</script>

<template>
  <section id="wc-course" class="wc-report-section wc-course wc-reveal">
    <div class="wc-course-head">
      <div>
        <span class="wc-eyebrow">TRIP COURSE</span>
        <h2>이 여행지들로 코스를 짜 볼까요?</h2>
        <p>우승한 곳에서 출발해 상위 여행지와 근처 관광지를 가까운 순서로 이어 드려요.</p>
      </div>
      <div class="wc-course-controls">
        <div class="wc-segment" role="radiogroup" aria-label="여행 기간">
          <label v-for="[d, label] in [[1, '당일치기'], [2, '1박 2일'], [3, '2박 3일']]" :key="d">
            <input v-model="days" type="radio" name="course-days" :value="d" /><span><strong>{{ label }}</strong></span>
          </label>
        </div>
        <div class="wc-segment" role="radiogroup" aria-label="이동 수단">
          <label v-for="[v, label] in [['car', '🚙 자동차'], ['public', '🚆 대중교통']]" :key="v">
            <input v-model="transport" type="radio" name="course-transport" :value="v" /><span><strong>{{ label }}</strong></span>
          </label>
        </div>
        <button type="button" class="wc-primary" :disabled="busy" @click="make">{{ busy ? '코스 짜는 중…' : course ? '다시 만들기' : '코스 만들기' }}</button>
      </div>
    </div>

    <div ref="resultEl" class="wc-course-result" aria-live="polite">
      <div v-if="busy" class="wc-course-loading">
        <div class="wc-route"><span class="wc-route-train" aria-hidden="true">🚙</span></div>
        <p>가까운 순서로 동선을 잇고 있어요.</p>
      </div>
      <p v-else-if="error" class="wc-message">{{ error }}</p>
      <template v-else-if="course">
        <div class="wc-course-done" role="status">
          <span class="wc-course-done-icon" aria-hidden="true">✓</span>
          <div class="wc-course-done-text">
            <strong>{{ period }} 코스를 만들었어요</strong>
            <small>{{ stopCount }}곳{{ course.totalDistance ? ` · 이동 약 ${km(course.totalDistance)}` : '' }} · {{ course.transport === 'public' ? '대중교통' : '자동차' }} 기준</small>
          </div>
          <span v-if="saveState.saved" class="wc-course-done-saved">저장 완료</span>
          <button v-else type="button" class="wc-primary" @click="scrollToSave">나의 여행계획에 저장 <span aria-hidden="true">↓</span></button>
        </div>
        <div class="wc-course-grid">
          <div class="wc-course-days">
            <article v-for="day in numberedPlan" :key="day.day" class="wc-course-day" :style="{ '--day': dayColor(day.day) }">
              <header>
                <span class="wc-day-badge">{{ day.day }}일차</span>
                <h3>{{ day.title }}</h3>
                <small>{{ day.stops.length }}곳{{ day.distance ? ` · 이동 약 ${km(day.distance)} · ${day.moveMinutes}분` : '' }}</small>
              </header>
              <p v-if="day.note" class="wc-day-note">{{ day.note }}</p>
              <ol class="wc-stops">
                <template v-for="s in day.stops" :key="s.contentId">
                  <li v-if="s.legDistance != null" class="wc-leg" aria-hidden="true">
                    {{ course.transport === 'public' ? '🚆' : '🚙' }} 약 {{ km(s.legDistance) }} · {{ s.legMinutes }}분
                  </li>
                  <li class="wc-stop">
                    <span class="wc-stop-num">{{ s.n }}</span>
                    <WcPhoto :candidate="s" />
                    <span class="wc-stop-text">
                      <strong>{{ s.title }}</strong><small>{{ s.addr }}</small>
                      <span class="wc-stop-from">{{ s.fromTournament ? '대진에서 고른 곳' : '근처 추천' }}</span>
                    </span>
                  </li>
                </template>
              </ol>
            </article>
          </div>
          <aside class="wc-course-side">
            <div class="wc-course-map">
              <svg :viewBox="`0 0 ${W} ${H}`" role="img" aria-label="동선 미리보기: 번호 순서대로 이동">
                <polyline v-for="line in route.lines" :key="line.day" :points="line.points" fill="none" :stroke="dayColor(line.day)" stroke-width="2.5"
                  stroke-linecap="round" stroke-linejoin="round" class="wc-route-line" />
                <g v-for="dot in route.dots" :key="dot.n" class="wc-route-dot">
                  <circle :cx="dot.xy[0]" :cy="dot.xy[1]" r="11" :fill="dayColor(dot.day)" />
                  <text :x="dot.xy[0]" :y="dot.xy[1]" dy="4" text-anchor="middle">{{ dot.n }}</text>
                </g>
              </svg>
              <p>동선 미리보기 · 번호 순서대로 이동</p>
            </div>
            <div v-if="saveState.saved" ref="saveBoxEl" class="wc-course-save is-saved">
              <span class="wc-course-saved-icon" aria-hidden="true">✓</span>
              <strong class="wc-course-save-title">나의 여행계획에 저장했어요</strong>
              <p class="wc-course-save-msg">“{{ saveState.saved.title }}” · {{ saveState.saved.start }} 출발 · {{ saveState.saved.count }}곳</p>
              <RouterLink class="wc-primary" :to="{ name: 'plan', query: { saved: saveState.saved.id } }">저장 목록에서 보기 <span aria-hidden="true">→</span></RouterLink>
            </div>
            <div v-else ref="saveBoxEl" class="wc-course-save">
              <strong class="wc-course-save-title">이 코스를 저장할까요?</strong>
              <label for="wc-course-start">출발일</label>
              <input id="wc-course-start" ref="startInput" v-model="startDate" type="date" class="form-control" :min="toDateString()" />
              <button type="button" class="wc-primary" :disabled="saveState.busy" @click="save">나의 여행계획에 저장</button>
              <p v-if="saveState.message" class="wc-course-save-msg">
                {{ saveState.message }}
                <button v-if="saveState.needLogin" type="button" class="wc-text-button" @click="ui.openAuth('login')">로그인하기</button>
              </p>
            </div>
          </aside>
        </div>
        <p class="wc-note">{{ course.notice }}{{ course.aiUsed ? ' 일차 제목은 AI가 장소 소개를 보고 붙였어요.' : '' }}</p>
      </template>
    </div>
  </section>
</template>
