<script setup>
/* global kakao */
/**
 * 낙서로 코스 만들기
 * 지도 위에 손가락 · 마우스로 선을 그으면(또는 하트 · 별 같은 모양 버튼), 그 선을 따라 들를 관광지를 골라 순서대로 잇고
 * 실제 도로를 따라가는 동선으로 보여 줌 → '여행계획에 담기'로 나의 여행계획(F104)에서 이어서 편집
 * - 그리기 / 지도 옮기기 모드: 그리기 모드에서는 지도 위 투명 캔버스가 손가락 · 마우스를 받음
 * - 몇 곳 · 테마를 바꾸면 같은 선으로 다시 고름
 */
import { computed, nextTick, onBeforeUnmount, onMounted, ref, shallowRef, watch } from 'vue'
import { useRouter } from 'vue-router'
import { makeDoodleCourse } from '@/api/doodle'
import { DEFAULT_CENTER, bindMapAppLayout, fitMapBounds, isStackedLayout, loadKakaoMap } from '@/utils/kakaoMap'
import { createRouteLayer, formatDrive } from '@/utils/routeLayer'
import { SHAPES, doodleSvgPath, screenLength, screenToLatLng, shapeToScreen, thin } from '@/utils/doodle'
import { typeName } from '@/utils/contentTypes'
import { formatMeters, toDateString } from '@/utils/format'
import { getPlanDraft, savePlanDraft } from '@/utils/planDraft'
import { useUiStore } from '@/stores/ui'
import AttractionDetailModal from '@/components/attraction/AttractionDetailModal.vue'
import '@/assets/css/doodle.css'

const INK = '#ff5a36' // 낙서 색
const ROUTE_COLOR = '#1d4ed8' // 동선 색
const MIN_STROKE_PX = 80
const THEMES = [['all', '전체'], ['sights', '볼거리'], ['food', '먹거리']]

const ui = useUiStore()
const router = useRouter()

const mapEl = ref(null)
const canvasEl = ref(null)
const stageEl = ref(null)
const mapError = ref('')
const detailModal = ref(null)

const mode = ref('draw') // draw | move
const phase = ref('empty') // empty | drawing | finding | result | error
const count = ref(5)
const theme = ref('all')
const doodle = shallowRef(null) // 그린 선 [[위도, 경도]]
const course = shallowRef(null)
const road = shallowRef(null) // 도로 경로 (받으면)
const message = ref('')
const searchText = ref('')

let map = null
let routeLayer = null
let doodleLines = []
let pins = []
let unbindLayout = null
let resizeObserver = null
let ctx = null
let stroke = null // 그리는 중인 점 [[x, y]] (화면 px)
let shapeFrame = 0

const busy = computed(() => phase.value === 'finding' || phase.value === 'drawing')
const thumbPath = computed(() => (doodle.value ? doodleSvgPath(doodle.value) : ''))
const summary = computed(() => {
  if (!course.value) return ''
  const parts = []
  if (road.value?.duration) parts.push(`🚗 ${formatDrive(road.value.duration)}`)
  if (road.value) parts.push(`${road.value.road ? '도로' : '이동'} ${formatMeters(road.value.distance)}`)
  parts.push(`그린 선 ${formatMeters(course.value.length)}`)
  return parts.join(' · ')
})
const legText = (i) => {
  const leg = road.value?.legs[i - 1]
  return leg?.road ? `🚗 ${formatDrive(leg.duration)} · ${formatMeters(leg.distance)}` : leg ? `직선 ${formatMeters(leg.distance)}` : ''
}

/* ---------- 그리기 캔버스 ---------- */

function resizeCanvas() {
  const canvas = canvasEl.value
  if (!canvas) return
  const dpr = window.devicePixelRatio || 1
  canvas.width = canvas.clientWidth * dpr
  canvas.height = canvas.clientHeight * dpr
  ctx = canvas.getContext('2d')
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0)
  ctx.lineCap = 'round'
  ctx.lineJoin = 'round'
}

function clearCanvas() {
  if (!ctx) return
  ctx.clearRect(0, 0, canvasEl.value.clientWidth, canvasEl.value.clientHeight)
}

// 형광펜처럼: 넓고 옅은 선 위에 진한 선
function drawSegment(a, b) {
  ctx.strokeStyle = 'rgba(255, 90, 54, 0.28)'
  ctx.lineWidth = 16
  ctx.beginPath()
  ctx.moveTo(a[0], a[1])
  ctx.lineTo(b[0], b[1])
  ctx.stroke()
  ctx.strokeStyle = INK
  ctx.lineWidth = 5
  ctx.beginPath()
  ctx.moveTo(a[0], a[1])
  ctx.lineTo(b[0], b[1])
  ctx.stroke()
}

const pointOf = (e) => {
  const rect = canvasEl.value.getBoundingClientRect()
  return [e.clientX - rect.left, e.clientY - rect.top]
}

function onPointerDown(e) {
  if (mode.value !== 'draw' || busy.value || !map) return
  e.preventDefault()
  canvasEl.value.setPointerCapture(e.pointerId)
  clearResult()
  phase.value = 'drawing'
  stroke = [pointOf(e)]
}

function onPointerMove(e) {
  if (!stroke) return
  const p = pointOf(e)
  const last = stroke[stroke.length - 1]
  if (Math.hypot(p[0] - last[0], p[1] - last[1]) < 3) return
  drawSegment(last, p)
  stroke.push(p)
}

function onPointerUp() {
  if (!stroke) return
  const points = stroke
  stroke = null
  finishStroke(points)
}

function finishStroke(points) {
  clearCanvas()
  if (screenLength(points) < MIN_STROKE_PX) {
    phase.value = 'empty'
    ui.notify('조금 더 길게 그려 주세요. 선을 따라 들를 곳을 골라 드려요.')
    return
  }
  doodle.value = screenToLatLng(map, thin(points))
  drawDoodleOnMap()
  findCourse()
}

// 모양 버튼: 화면 가운데에 그 모양을 그리는 애니메이션 → 손으로 그린 것과 똑같이 처리
function playShape(shape) {
  if (busy.value || !map) return
  clearResult()
  mode.value = 'draw'
  phase.value = 'drawing'
  const canvas = canvasEl.value
  const size = Math.min(canvas.clientWidth, canvas.clientHeight) * (isStackedLayout() ? 0.62 : 0.5)
  const points = shapeToScreen(shape, { width: canvas.clientWidth, height: canvas.clientHeight, size })
  const started = performance.now()
  const duration = 900
  let drawn = 1
  const step = (now) => {
    const upto = Math.min(points.length, Math.ceil(((now - started) / duration) * points.length))
    for (; drawn < upto; drawn++) drawSegment(points[drawn - 1], points[drawn])
    if (upto < points.length) shapeFrame = requestAnimationFrame(step)
    else finishStroke(points)
  }
  shapeFrame = requestAnimationFrame(step)
}

/* ---------- 지도 위 낙서 · 코스 ---------- */

function drawDoodleOnMap() {
  doodleLines.forEach((line) => line.setMap(null))
  const path = doodle.value.map(([lat, lng]) => new kakao.maps.LatLng(lat, lng))
  doodleLines = [
    new kakao.maps.Polyline({ map, path, strokeWeight: 16, strokeColor: INK, strokeOpacity: 0.22, zIndex: 0 }),
    new kakao.maps.Polyline({ map, path, strokeWeight: 4, strokeColor: INK, strokeOpacity: 0.75, strokeStyle: 'shortdash', zIndex: 0 }),
  ]
}

function clearResult() {
  cancelAnimationFrame(shapeFrame)
  doodleLines.forEach((line) => line.setMap(null))
  doodleLines = []
  pins.forEach((pin) => pin.setMap(null))
  pins = []
  routeLayer?.clear()
  doodle.value = null
  course.value = null
  road.value = null
  message.value = ''
  phase.value = 'empty'
}

async function findCourse() {
  if (!doodle.value) return
  phase.value = 'finding'
  message.value = ''
  pins.forEach((pin) => pin.setMap(null))
  pins = []
  routeLayer.clear()
  road.value = null
  const path = doodle.value
  try {
    const result = await makeDoodleCourse({ path, count: count.value, theme: theme.value })
    if (doodle.value !== path) return // 그사이 다시 그렸음
    if (result.stops.length === 0) {
      phase.value = 'error'
      message.value = '선 근처에서 들를 곳을 찾지 못했어요. 관광지가 많은 곳을 지나가게 다시 그려 보세요.'
      return
    }
    course.value = result
    phase.value = 'result'
    await nextTick()
    renderCourse()
  } catch (e) {
    if (doodle.value !== path) return
    phase.value = 'error'
    message.value = e.message
  }
}

function renderCourse() {
  const stops = course.value.stops
  stops.forEach((stop, i) => {
    const pin = document.createElement('button')
    pin.type = 'button'
    pin.className = 'doodle-pin'
    pin.style.animationDelay = `${i * 140}ms`
    pin.setAttribute('aria-label', `${i + 1}번 ${stop.title} 자세히 보기`)
    if (stop.image) {
      const img = document.createElement('img')
      img.src = stop.image
      img.alt = ''
      img.referrerPolicy = 'no-referrer'
      img.onerror = () => img.remove()
      pin.appendChild(img)
    }
    const num = document.createElement('span')
    num.textContent = String(i + 1)
    pin.appendChild(num)
    pin.addEventListener('click', () => openDetail(stop))
    pins.push(new kakao.maps.CustomOverlay({ map, position: new kakao.maps.LatLng(stop.lat, stop.lng), content: pin, yAnchor: 1, zIndex: 3, clickable: true }))
  })
  routeLayer.draw([{ points: stops.map(({ lat, lng }) => ({ lat, lng })), color: ROUTE_COLOR }])
  fitCourse()
}

// 낙서와 코스가 모두 보이게 (결과 창이 가리는 쪽은 넉넉히: 넓은 화면은 오른쪽, 좁은 화면은 아래 시트)
function fitCourse() {
  if (!map || !course.value) return
  const positions = [...doodle.value.map(([lat, lng]) => new kakao.maps.LatLng(lat, lng)), ...course.value.stops.map((s) => new kakao.maps.LatLng(s.lat, s.lng))]
  const sheet = stageEl.value?.parentElement.querySelector('.doodle-result')
  const padding = isStackedLayout() ? [80, 30, (sheet?.offsetHeight ?? 300) + 24, 30] : [90, 420, 120, 70]
  fitMapBounds(map, positions, { padding })
}

function focusStop(stop) {
  map.panTo(new kakao.maps.LatLng(stop.lat, stop.lng))
  openDetail(stop)
}

function openDetail(stop) {
  detailModal.value?.open(stop)
}

// 몇 곳 · 테마를 바꾸면 같은 선으로 다시 고름
watch([count, theme], () => {
  if (doodle.value && phase.value !== 'finding' && phase.value !== 'drawing') findCourse()
})

/* ---------- 여행계획에 담기 ---------- */

function saveToPlan() {
  const stops = course.value?.stops ?? []
  if (!stops.length) return
  const draft = getPlanDraft()
  if (draft.places.length && !confirm('작성 중인 여행계획을 이 낙서 코스로 바꿀까요?\n저장해 둔 여행계획은 그대로 남아 있어요.')) return
  const today = toDateString()
  savePlanDraft({
    editingPlanId: null,
    title: `${stops[0].title} 낙서 코스`.slice(0, 50),
    startDate: today,
    endDate: today,
    budget: '',
    memo: `지도에 그린 선(${formatMeters(course.value.length)})을 따라 고른 ${stops.length}곳이에요.`,
    places: stops.map(({ contentId, title, addr, image, lat, lng }) => ({ contentId, title, addr: addr ?? '', image: image ?? '', lat, lng, day: 1 })),
  })
  ui.notify('낙서 코스를 나의 여행계획에 담았어요.', { type: 'success' })
  router.push({ name: 'plan' })
}

/* ---------- 어디에 그릴지 (장소 · 지역 검색으로 지도 이동) ---------- */

function searchPlace() {
  const keyword = searchText.value.trim()
  if (!keyword || !map) return
  new kakao.maps.services.Places().keywordSearch(keyword, (data, status) => {
    if (status !== kakao.maps.services.Status.OK || !data.length) {
      ui.notify(`'${keyword}'을(를) 찾지 못했어요. 지역 이름으로 검색해 보세요.`)
      return
    }
    clearResult()
    map.setLevel(6)
    map.setCenter(new kakao.maps.LatLng(Number(data[0].y), Number(data[0].x)))
    mode.value = 'draw'
  })
}

onMounted(async () => {
  try {
    await loadKakaoMap()
    if (!mapEl.value) return
    // 오른쪽은 결과 창이 덮으므로 확대 · 축소 버튼은 왼쪽에 (좁은 화면은 두 손가락으로 확대하므로 버튼 없이 검색 칸을 넓게)
    map = new kakao.maps.Map(mapEl.value, { center: new kakao.maps.LatLng(DEFAULT_CENTER.lat, DEFAULT_CENTER.lng), level: 6 })
    if (!isStackedLayout()) map.addControl(new kakao.maps.ZoomControl(), kakao.maps.ControlPosition.LEFT)
    routeLayer = createRouteLayer(map, { onRoute: (route) => (road.value = route) })
    unbindLayout = bindMapAppLayout(() => map)
    resizeCanvas()
    resizeObserver = new ResizeObserver(() => {
      resizeCanvas()
      map?.relayout()
    })
    resizeObserver.observe(stageEl.value)
  } catch (e) {
    mapError.value = e.message
  }
})

onBeforeUnmount(() => {
  cancelAnimationFrame(shapeFrame)
  resizeObserver?.disconnect()
  unbindLayout?.()
  doodleLines.forEach((line) => line.setMap(null))
  pins.forEach((pin) => pin.setMap(null))
  routeLayer?.clear()
  map = null
})
</script>

<template>
  <main class="doodle" :class="[`is-${phase}`, `mode-${mode}`]">
    <div ref="stageEl" class="doodle-stage">
      <div ref="mapEl" class="doodle-map"></div>
      <canvas ref="canvasEl" class="doodle-canvas" aria-hidden="true"
        @pointerdown="onPointerDown" @pointermove="onPointerMove" @pointerup="onPointerUp" @pointercancel="onPointerUp"></canvas>
      <p v-if="mapError" class="doodle-map-error">{{ mapError }}</p>

      <!-- 위: 소개 + 어디에 그릴지 -->
      <section class="doodle-intro" :class="{ 'is-compact': phase !== 'empty' }">
        <span class="doodle-eyebrow">DOODLE COURSE</span>
        <h1>지도에 쓱- 그으면<br class="d-none d-sm-inline" /> 여행 코스가 돼요</h1>
        <p>그린 선을 따라 들를 곳을 골라, 실제 길로 이어 드려요.</p>
        <form class="doodle-search" role="search" @submit.prevent="searchPlace">
          <input v-model="searchText" type="search" placeholder="어디에 그릴까요? (예: 경주, 해운대)" aria-label="지도를 옮길 지역 · 장소" />
          <button type="submit">이동</button>
        </form>
      </section>

      <!-- 가운데: 안내 · 찾는 중 · 못 찾음 -->
      <div v-if="phase === 'empty' && mode === 'draw'" class="doodle-hint" aria-live="polite">
        <span class="doodle-hint-pen" aria-hidden="true">✏️</span> 지도 위에 손가락이나 마우스로 쭉- 그어 보세요
      </div>
      <div v-else-if="phase === 'empty' && mode === 'move'" class="doodle-hint" aria-live="polite">
        지도를 원하는 곳으로 옮긴 뒤 <strong>✏️ 그리기</strong>를 누르세요
      </div>
      <div v-if="phase === 'finding'" class="doodle-finding" role="status">
        <span class="doodle-finding-dots" aria-hidden="true"><i></i><i></i><i></i></span> 선을 따라 들를 곳을 고르는 중…
      </div>
      <div v-if="phase === 'error'" class="doodle-error" role="alert">
        <p>{{ message }}</p>
        <button type="button" class="doodle-btn" @click="clearResult">다시 그리기</button>
      </div>

      <!-- 아래: 도구 -->
      <div class="doodle-toolbar" role="toolbar" aria-label="낙서 도구">
        <div class="doodle-modes" role="radiogroup" aria-label="그리기 / 지도 옮기기">
          <button type="button" role="radio" :aria-checked="mode === 'draw'" @click="mode = 'draw'">✏️ 그리기</button>
          <button type="button" role="radio" :aria-checked="mode === 'move'" @click="mode = 'move'">✋ 지도 옮기기</button>
        </div>
        <div class="doodle-shapes" role="group" aria-label="모양으로 그리기">
          <button v-for="shape in SHAPES" :key="shape.key" type="button" :title="`${shape.label} 모양으로 그리기`" :aria-label="`${shape.label} 모양으로 그리기`"
            :disabled="busy" @click="playShape(shape)">{{ shape.icon }}</button>
        </div>
        <div class="doodle-count" role="group" aria-label="들를 곳 수">
          <button type="button" aria-label="한 곳 줄이기" :disabled="count <= 3 || busy" @click="count--">−</button>
          <span><strong>{{ count }}</strong>곳</span>
          <button type="button" aria-label="한 곳 늘리기" :disabled="count >= 8 || busy" @click="count++">＋</button>
        </div>
        <div class="doodle-themes" role="radiogroup" aria-label="테마">
          <button v-for="[value, label] in THEMES" :key="value" type="button" role="radio" :aria-checked="theme === value" :disabled="busy"
            @click="theme = value">{{ label }}</button>
        </div>
      </div>
    </div>

    <!-- 결과 -->
    <aside v-if="phase === 'result' && course" class="doodle-result" aria-labelledby="doodle-result-title">
      <header class="doodle-result-head">
        <svg class="doodle-thumb" viewBox="0 0 56 56" aria-hidden="true"><path :d="thumbPath" /></svg>
        <div class="min-w-0">
          <span class="doodle-eyebrow">내 낙서 코스</span>
          <h2 id="doodle-result-title">선 따라 {{ course.stops.length }}곳을 이었어요</h2>
          <p>{{ summary }}</p>
        </div>
      </header>
      <ol class="doodle-stops">
        <template v-for="(s, i) in course.stops" :key="s.contentId">
          <li v-if="i > 0 && legText(i)" class="doodle-leg" aria-hidden="true">{{ legText(i) }}</li>
          <li class="doodle-stop" :style="{ animationDelay: `${i * 70}ms` }">
            <button type="button" @click="focusStop(s)">
              <span class="doodle-stop-num">{{ i + 1 }}</span>
              <span class="doodle-stop-photo">
                <img v-if="s.image" :src="s.image" alt="" loading="lazy" referrerpolicy="no-referrer" />
              </span>
              <span class="doodle-stop-text">
                <strong>{{ s.title }}</strong>
                <small>{{ typeName(s.contentTypeId) }} · 선에서 {{ formatMeters(s.offset) }}</small>
              </span>
            </button>
          </li>
        </template>
      </ol>
      <p v-if="course.stops.length < count" class="doodle-result-note">선 근처에 들를 곳이 적어 {{ course.stops.length }}곳만 골랐어요.</p>
      <div class="doodle-result-actions">
        <button type="button" class="doodle-btn" @click="clearResult">다시 그리기</button>
        <button type="button" class="doodle-btn doodle-btn-primary" @click="saveToPlan">여행계획에 담기 <span aria-hidden="true">→</span></button>
      </div>
    </aside>

    <AttractionDetailModal ref="detailModal" />
  </main>
</template>
