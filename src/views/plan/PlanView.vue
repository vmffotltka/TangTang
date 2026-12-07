<script setup>
/* global kakao */
/**
 * 나의 여행계획 (F104)
 * 화면 전체가 지도, 왼쪽에 떠 있는 여행 시트: 제목 · 날짜 → 일차 탭 → 사진 타임라인(구간마다 자동차 시간 · 거리) → 저장
 * 메모 · 경비, 일차별 날씨/일출일몰(F111, F113), 여행지 주변 충전소(F114), 저장한 계획은 시트 옆 서랍에
 * 여행지가 없으면 세 가지 시작 방법: 검색해서 담기 · 지도에 그려서(낙서 코스) · 여행지 월드컵
 *
 * - 일차마다 색이 다르고, 경로선도 일차별로 (서버가 카카오 길찾기로 찾은 자동차 도로, 못 찾은 구간은 점선 직선)
 * - 여행지 목록은 항상 일차 순서 (같은 일차 안에서는 담은/옮긴 순서) = 동선
 * - 작성 중인 내용은 브라우저(localStorage)에 계속 저장 (새로고침해도 유지, 다른 화면에서 '여행계획에 추가'한 곳도 여기로)
 * - ?share=... : 공유받은 계획을 새 계획으로 불러옴, ?saved={id} : 여행지 월드컵에서 저장한 코스를 저장 목록에서 강조
 */
import { computed, nextTick, onBeforeUnmount, onMounted, reactive, ref, shallowRef, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { searchAttractions } from '@/api/attractions'
import { deletePlan as removePlan, fetchPlans, fetchRouteChargers, savePlan as storePlan } from '@/api/plans'
import { fetchForecast, fetchSunTimes } from '@/api/weather'
import { typeName } from '@/utils/contentTypes'
import { formatMeters, toDateString } from '@/utils/format'
import { describeWeather, formatDayLabel, formatTemp } from '@/utils/weather'
import { getPlanDraft, savePlanDraft } from '@/utils/planDraft'
import {
  DEFAULT_CENTER, bindMapAppLayout, createMap, fitMapBounds, focusOnMap, getMarkerImage, isStackedLayout, loadKakaoMap,
  markProgrammaticMove,
} from '@/utils/kakaoMap'
import { createNearbyLayer } from '@/utils/nearbyLayer'
import { createRouteLayer, formatDrive, legMidpoint } from '@/utils/routeLayer'
import { chargerLayerLabel, createChargerLayer } from '@/utils/charger'
import { useMapCard } from '@/composables/useMapCard'
import { useChargerCard } from '@/composables/useChargerCard'
import { useAuthStore } from '@/stores/auth'
import { useUiStore } from '@/stores/ui'
import PlaceCard from '@/components/attraction/PlaceCard.vue'
import AttractionDetailModal from '@/components/attraction/AttractionDetailModal.vue'
import TypeIcon from '@/components/attraction/TypeIcon.vue'
import ChargerCard from '@/components/charger/ChargerCard.vue'
import ChargerIcon from '@/components/charger/ChargerIcon.vue'
import '@/assets/css/plan.css'

const WALK_METERS_PER_MIN = 67
const MAX_DAYS = 30
const MAX_WEATHER_DAYS = 10
const MAX_SHARED_PLACES = 50
const DAY_COLORS = ['#5b2bd8', '#f0642e', '#0f9d7a', '#e0306a', '#2563eb', '#c58a00', '#0891b2']
const dayColor = (day) => DAY_COLORS[(day - 1) % DAY_COLORS.length]
const DRAWER_TABS = [['memo', '메모 · 경비', '📝'], ['weather', '날씨', '🌤️'], ['chargers', '충전소', '🔌'], ['saved', '내 계획', '📁']]
const START_OPTIONS = [
  { key: 'search', icon: '🔍', title: '검색해서 담기', desc: '가고 싶은 곳을 찾아 하나씩' },
  { key: 'doodle', icon: '✏️', title: '지도에 그려서', desc: '선을 쓱 그으면 코스가 돼요', to: '/doodle' },
  { key: 'worldcup', icon: '🏆', title: '월드컵으로 추천', desc: '취향만 고르면 AI가 코스를', to: '/worldcup' },
]

const auth = useAuthStore()
const ui = useUiStore()
const route = useRoute()
const router = useRouter()

let map = null
let routeObjects = [] // 번호 핀
let legLabels = [] // 구간 거리 · 시간 라벨
let routeLayer = null // 경로선 (일차별, 도로를 따라감)
let drawnDays = [] // routeLayer 에 그린 그룹 순서의 일차
let nearbyLayer = null
let chargerLayer = null
let unbindLayout = null

const mapEl = ref(null)
const mapError = ref('')
const sheetEl = ref(null)
const searchInputEl = ref(null)
const drawer = ref(null) // null | memo | weather | chargers | saved

/* ---------- 작성 중인 계획 ---------- */

const form = reactive({ title: '', startDate: toDateString(), endDate: toDateString(), budget: '', memo: '' })
const places = ref([]) // 여행지 목록 (순서 = 동선, 일차 순) { contentId, title, addr, image, lat, lng, day }
const editingPlanId = ref(null)
const savedPlans = ref([]) // 서버에 저장된 내 여행계획
const saving = ref(false)
const shareBanner = ref(false)
const savedBanner = ref(false)
const highlightPlanId = ref(null)
const formEl = ref(null)
const endDateEl = ref(null)
const activeDay = ref(0) // 0 = 전체, N = N일차만

const dayCount = computed(() => {
  const { startDate: start, endDate: end } = form
  if (!start || !end || end < start) return 1
  return Math.min(Math.round((new Date(end) - new Date(start)) / 86400000) + 1, MAX_DAYS)
})

function dayDate(day) {
  const [y, m, d] = form.startDate.split('-').map(Number)
  return toDateString(new Date(y, m - 1, d + day - 1))
}

// 여행 기간을 줄이면 넘치는 일차는 마지막 날로
watch(dayCount, (count) => {
  places.value.forEach((p) => (p.day = Math.min(p.day, count)))
  if (activeDay.value > count) activeDay.value = 0
  sortByDay()
  drawRoute({ fit: false })
})

// 여행지 목록은 항상 일차 순서로 (같은 일차 안에서는 지금 순서 그대로)
function sortByDay() {
  const sorted = [...places.value].sort((a, b) => a.day - b.day)
  if (sorted.some((p, i) => p !== places.value[i])) places.value = sorted
}

// 일차별 묶음 (그 일차의 여행지와 전체 목록에서의 번호)
const dayGroups = computed(() => {
  const groups = new Map()
  places.value.forEach((place, index) => {
    if (!groups.has(place.day)) groups.set(place.day, [])
    groups.get(place.day).push({ place, index })
  })
  return groups
})

const isShown = (place) => !activeDay.value || place.day === activeDay.value

// 두 좌표 사이 직선거리 (m)
function distance(a, b) {
  const toRad = (deg) => (deg * Math.PI) / 180
  const dLat = toRad(b.lat - a.lat)
  const dLng = toRad(b.lng - a.lng)
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(toRad(a.lat)) * Math.cos(toRad(b.lat)) * Math.sin(dLng / 2) ** 2
  return 2 * 6371000 * Math.asin(Math.sqrt(h))
}

// 일차별 도로 경로 { [일차]: route } (지금 동선과 같은 순서일 때만 받아 둠)
const roadRoutes = shallowRef({})

// i 번째 여행지로 오는 구간 (그날 첫 여행지면 null): 도로를 받았으면 { road, distance, duration, path }, 아니면 직선거리
function legInfo(i) {
  const place = places.value[i]
  const prev = places.value[i - 1]
  if (!place || !prev || prev.day !== place.day) return null
  const first = dayGroups.value.get(place.day)[0].index
  return roadRoutes.value[place.day]?.legs[i - first - 1] ?? { road: false, distance: distance(prev, place) }
}

function legText(i) {
  const leg = legInfo(i)
  if (!leg) return ''
  return leg.road ? `🚗 ${formatDrive(leg.duration)} · ${formatMeters(leg.distance)}` : `직선 ${formatMeters(leg.distance)}`
}

// 보고 있는 일차(전체면 모두)의 곳 수 · 이동 거리 · 자동차 시간
const stats = computed(() => {
  let count = 0
  let meters = 0
  let seconds = 0
  let allRoad = true
  places.value.forEach((place, i) => {
    if (!isShown(place)) return
    count++
    const leg = legInfo(i)
    if (!leg) return
    meters += leg.distance
    if (leg.road) seconds += leg.duration
    else allRoad = false
  })
  return { count, meters, seconds, allRoad }
})

function formatDuration(minutes) {
  const total = Math.round(minutes)
  const hours = Math.floor(total / 60)
  return hours > 0 ? `${hours}시간 ${total % 60}분` : `${total}분`
}

const isAdded = (contentId) => places.value.some((p) => p.contentId === contentId)
const toPlanPlace = ({ contentId, title, addr, image, lat, lng }, day) => ({ contentId, title, addr: addr ?? '', image: image ?? '', lat, lng, day })

// 보고 있는 일차(전체면 마지막 여행지의 일차) 맨 끝에 담음
function addPlace(attraction) {
  if (!attraction || isAdded(attraction.contentId)) return
  const day = activeDay.value || places.value.at(-1)?.day || 1
  places.value.splice(places.value.findLastIndex((p) => p.day <= day) + 1, 0, toPlanPlace(attraction, day))
  // 검색 결과나 카드를 보고 있는 중이면 지도를 경로에 맞추지 않고 그대로 둠
  drawRoute({ fit: !searchActive.value && !placeCard.item.value })
  renderSearchMarkers()
}

function removePlace(index) {
  places.value.splice(index, 1)
  drawRoute({ fit: false })
  renderSearchMarkers()
}

function movePlace(from, to) {
  if (from === to || to < 0 || to >= places.value.length) return
  const [place] = places.value.splice(from, 1)
  places.value.splice(to, 0, place)
  drawRoute({ fit: false })
}

// ▲▼: 같은 일차 안에서는 자리를 바꾸고, 그날의 처음/끝이면 앞/뒤 일차로 넘김 (전체를 볼 때만)
function canShift(i, dir) {
  const place = places.value[i]
  const other = places.value[i + dir]
  if (other?.day === place.day) return true
  return !activeDay.value && place.day + dir >= 1 && place.day + dir <= dayCount.value
}

function shiftPlace(i, dir) {
  if (!canShift(i, dir)) return
  const place = places.value[i]
  if (places.value[i + dir]?.day === place.day) return movePlace(i, i + dir)
  place.day += dir
  drawRoute({ fit: false })
}

function changeDay() {
  sortByDay()
  drawRoute({ fit: false })
}

/* ---------- 드래그앤드롭 (타임라인: 다른 일차 위에 놓으면 그 일차로) ---------- */

const dragIndex = ref(null)
const overIndex = ref(null)
const overDay = ref(null)

function onDragStart(event, index) {
  dragIndex.value = index
  event.dataTransfer.effectAllowed = 'move'
  event.dataTransfer.setData('text/plain', String(index)) // Firefox 는 데이터가 있어야 드래그됨
}

function onDragOver(index) {
  if (dragIndex.value !== null) overIndex.value = index
}

function onDrop(index) {
  if (dragIndex.value === null) return
  const from = dragIndex.value
  places.value[from].day = places.value[index].day
  movePlace(from, index)
  onDragEnd()
}

// 일차 빈 곳(머리말 · 담기 버튼)에 놓으면 그 일차 맨 끝으로
function onDropDay(day) {
  if (dragIndex.value === null) return
  const [place] = places.value.splice(dragIndex.value, 1)
  place.day = day
  places.value.splice(places.value.findLastIndex((p) => p.day <= day) + 1, 0, place)
  drawRoute({ fit: false })
  onDragEnd()
}

function onDragEnd() {
  dragIndex.value = null
  overIndex.value = null
  overDay.value = null
}

/* ---------- 지도: 일차 색 번호 핀 + 일차별 경로선 + 구간 거리 ---------- */

function drawRoute({ fit = true } = {}) {
  if (!map) return
  routeObjects.forEach((obj) => obj.setMap(null))
  routeObjects = []
  roadRoutes.value = {}
  const groups = [...dayGroups.value].filter(([day]) => !activeDay.value || day === activeDay.value)
  drawnDays = groups.map(([day]) => day)
  routeLayer.draw(groups.map(([day, items]) => ({ points: items.map(({ place: { lat, lng } }) => ({ lat, lng })), color: dayColor(day) })))
  drawLegLabels()
  places.value.forEach((place, i) => {
    const pin = document.createElement('button')
    pin.type = 'button'
    pin.className = isShown(place) ? 'plan-pin' : 'plan-pin is-dim'
    pin.style.background = dayColor(place.day)
    pin.textContent = String(i + 1)
    pin.title = `${place.day}일차 · ${place.title}`
    pin.setAttribute('aria-label', `${i + 1}번 여행지 ${place.title} (${place.day}일차)`)
    pin.addEventListener('click', () => openCard(place))
    routeObjects.push(new kakao.maps.CustomOverlay({
      map, position: new kakao.maps.LatLng(place.lat, place.lng), content: pin, zIndex: isShown(place) ? 3 : 2, clickable: true,
    }))
  })
  if (fit) fitPlan()
}

// 보고 있는 일차의 여행지가 모두 보이게 (시트 · 서랍이 가리는 쪽은 비움)
function fitPlan() {
  const positions = places.value.filter(isShown).map((p) => new kakao.maps.LatLng(p.lat, p.lng))
  if (!map || positions.length === 0) return
  const [top, right, bottom, left] = mapPadding()
  fitMapBounds(map, positions, { padding: [top, right, bottom, left] })
  // 한 곳이면 지도 한가운데에 놓이므로 가리지 않는 쪽 가운데로 옮김
  if (positions.length === 1) map.panBy((right - left) / 2, (bottom - top) / 2)
}

function mapPadding() {
  if (isStackedLayout() || !sheetEl.value || !mapEl.value) return [60, 40, 40, 40]
  const mapLeft = mapEl.value.getBoundingClientRect().left
  const covered = (document.querySelector('.plan-drawer') ?? sheetEl.value).getBoundingClientRect().right - mapLeft
  return [90, 70, 70, Math.max(60, covered + 50)]
}

// 구간마다 거리(도로를 받으면 자동차 시간 · 도로 거리)를 선 가운데에
function drawLegLabels() {
  legLabels.forEach((obj) => obj.setMap(null))
  legLabels = []
  places.value.forEach((place, i) => {
    const leg = legInfo(i)
    if (!leg || !isShown(place)) return
    const prev = places.value[i - 1]
    const label = document.createElement('div')
    label.className = leg.road ? 'route-label is-road' : 'route-label'
    label.style.color = dayColor(place.day)
    label.textContent = legText(i)
    legLabels.push(new kakao.maps.CustomOverlay({
      map,
      position: leg.path ? legMidpoint(leg) : new kakao.maps.LatLng((prev.lat + place.lat) / 2, (prev.lng + place.lng) / 2),
      content: label,
      yAnchor: 1.4,
      zIndex: 4,
    }))
  })
}

watch(activeDay, () => {
  placeCard.close()
  drawRoute()
})

/* ---------- 관광지 카드 · 상세보기 (여행계획에 추가) ---------- */

const placeCard = useMapCard(() => map) // item: { attraction, large }
const detailModal = ref(null)
const detailTarget = shallowRef(null)
const planAction = (attraction) =>
  attraction && { label: '여행계획에 추가', doneLabel: '✓ 여행지에 담김', done: isAdded(attraction.contentId) }

function openCard(attraction, { large = false } = {}) {
  if (!map) return openDetail(attraction)
  chargerCard.close()
  placeCard.open({ attraction, large }, attraction)
  focusOnMap(map, new kakao.maps.LatLng(attraction.lat, attraction.lng))
}

function openDetail(attraction) {
  detailTarget.value = attraction
  detailModal.value.open(attraction)
}

/* ---------- 지도 위 관광지 검색 (결과는 시트에, 지도에는 유형별 핀) ---------- */

const keyword = ref('')
const search = ref({ results: null, loading: false, error: '', selected: null, open: false })
let searchMarkers = []
let searchToken = 0
const searchActive = computed(() => search.value.loading || search.value.results !== null || !!search.value.error)
const searchPanelShown = computed(() => searchActive.value && search.value.open)

// 이미 담은 곳은 번호 핀이 있으므로 검색 핀은 그리지 않음
function renderSearchMarkers() {
  searchMarkers.forEach((m) => m?.setMap(null))
  searchMarkers = []
  if (!map) return
  const { results, selected } = search.value
  searchMarkers = (results ?? []).map((attraction, i) => {
    if (isAdded(attraction.contentId)) return null
    const marker = new kakao.maps.Marker({
      map,
      position: new kakao.maps.LatLng(attraction.lat, attraction.lng),
      title: attraction.title,
      image: getMarkerImage(attraction.contentTypeId, { large: i === selected }),
      zIndex: i === selected ? 8 : 6,
    })
    kakao.maps.event.addListener(marker, 'click', () => selectSearchResult(i))
    return marker
  })
}

async function submitSearch() {
  const word = keyword.value.trim()
  if (!word) return
  const token = ++searchToken
  search.value = { results: null, loading: true, error: '', selected: null, open: true }
  renderSearchMarkers()
  scrollSheetIntoView()
  try {
    const found = await searchAttractions(word)
    if (token !== searchToken) return
    search.value = { ...search.value, results: found, loading: false }
  } catch (e) {
    if (token === searchToken) search.value = { ...search.value, loading: false, error: e.message }
    return
  }
  placeCard.close()
  renderSearchMarkers()
  const { results } = search.value
  if (results.length > 0 && map) {
    fitMapBounds(map, results.map((a) => new kakao.maps.LatLng(a.lat, a.lng)), { padding: mapPadding() })
  }
  if (results.length === 1) selectSearchResult(0)
}

function selectSearchResult(index) {
  const attraction = search.value.results?.[index]
  if (!attraction) return
  search.value = { ...search.value, selected: index }
  renderSearchMarkers()
  nextTick(() => document.querySelector('.search-item.is-selected')?.scrollIntoView({ block: 'nearest' }))
  openCard(attraction, { large: true })
}

function clearSearch() {
  searchToken++
  keyword.value = ''
  search.value = { results: null, loading: false, error: '', selected: null, open: false }
  renderSearchMarkers()
  placeCard.close()
  drawRoute()
}

// 검색창의 ✕ 로 지우면 검색 결과도 지움
function onSearchInput() {
  if (!keyword.value && search.value.results !== null) clearSearch()
}

function setSearchOpen(open) {
  search.value = { ...search.value, open }
  if (open) scrollSheetIntoView()
}

function scrollSheetIntoView() {
  if (isStackedLayout()) nextTick(() => sheetEl.value?.scrollIntoView({ behavior: 'smooth', block: 'start' }))
}

// '여기에 담기' · 시작 화면의 '검색해서 담기': 그 일차를 보고 검색창으로
function startAdding(day = 0) {
  if (day) activeDay.value = day
  const input = searchInputEl.value
  if (!input) return
  if (isStackedLayout()) input.scrollIntoView({ behavior: 'smooth', block: 'center' })
  input.focus({ preventScroll: isStackedLayout() })
}

function chooseStart(option) {
  if (option.to) router.push(option.to)
  else startAdding()
}

/* ---------- 범례 스위치: 주변 관광지 · 전기차 충전소 (경로를 볼 때 방해되지 않도록 처음에는 꺼둠) ---------- */

const nearbyOn = ref(false)
const nearbyFar = ref(false) // 너무 넓게 보여 주변 관광지를 불러오지 않음
const chargerOn = ref(false)
const chargerStatus = ref('off')
const chargerCard = useChargerCard(() => map)

function toggleNearby() {
  nearbyOn.value = !nearbyOn.value
  nearbyLayer?.setVisible(nearbyOn.value) // 켜면 지금 화면을 불러오고, 지도를 움직이면 알아서 다시
}

function toggleCharger() {
  chargerOn.value = !chargerOn.value
  if (!chargerOn.value) {
    chargerStatus.value = 'off'
    chargerCard.close()
  }
  chargerLayer?.setVisible(chargerOn.value)
}

/* ---------- 서랍: 메모 · 경비 / 날씨 / 충전소 / 내 계획 ---------- */

const drawerTab = computed(() => DRAWER_TABS.find(([key]) => key === drawer.value) ?? DRAWER_TABS[0])

function toggleDrawer(key) {
  drawer.value = drawer.value === key ? null : key
}

function onKeydown(e) {
  if (e.key === 'Escape' && drawer.value && !document.querySelector('.modal.show')) drawer.value = null
}

/* ---------- 일차별 날씨 / 일출 · 일몰 (F111, F113) ---------- */

const weatherDays = ref([])
let weatherTimer = null
let weatherToken = 0

// N일차의 기준 위치: 그날 첫 여행지 → 없으면 그 전날까지의 마지막 여행지 → 첫 여행지
const dayPlace = (day) =>
  places.value.find((p) => p.day === day) ?? places.value.filter((p) => p.day < day).at(-1) ?? places.value[0]

function scheduleWeather() {
  clearTimeout(weatherTimer)
  weatherTimer = setTimeout(loadWeather, 400) // 여행지 · 날짜를 연달아 바꿀 때 매번 부르지 않도록
}

async function loadWeather() {
  const token = ++weatherToken
  if (places.value.length === 0 || !form.startDate) {
    weatherDays.value = []
    return
  }
  const days = Array.from({ length: Math.min(dayCount.value, MAX_WEATHER_DAYS) }, (_, i) => ({
    day: i + 1,
    date: dayDate(i + 1),
    place: dayPlace(i + 1),
    stops: places.value.filter((p) => p.day === i + 1).map((p) => p.title),
    loading: true,
    weather: null,
    weatherNote: '',
    sun: null,
  }))
  weatherDays.value = days
  await Promise.all(days.map(async (item, i) => {
    const { place, date } = item
    const [forecast, sun] = await Promise.allSettled([fetchForecast(place.lat, place.lng), fetchSunTimes(place.lat, place.lng, date)])
    if (token !== weatherToken) return // 그사이 계획이 바뀜
    const weather = forecast.status === 'fulfilled' ? forecast.value.daily[date] ?? null : null
    let weatherNote = '날씨 정보 없음'
    if (!weather && forecast.status === 'fulfilled') weatherNote = date > toDateString() ? '예보 전 (3일 이내만 제공)' : '지난 날짜'
    weatherDays.value[i] = { ...item, loading: false, weather, weatherNote, sun: sun.status === 'fulfilled' ? sun.value : null }
  }))
}

watch(() => [form.startDate, dayCount.value, places.value.map((p) => `${p.contentId}:${p.day}`).join()], scheduleWeather)

const dayWeather = (day) => weatherDays.value[day - 1]?.weather ?? null

// 타임라인에 보일 일차들 (전체면 여행 기간의 모든 날, 빈 날도 '담기' 버튼이 보이게)
const timelineDays = computed(() => {
  const days = activeDay.value ? [activeDay.value] : Array.from({ length: dayCount.value }, (_, i) => i + 1)
  return days.map((day) => ({ day, color: dayColor(day), date: dayDate(day), items: dayGroups.value.get(day) ?? [] }))
})

/* ---------- 여행지 주변 전기차 충전소 (F114 - 저장한 계획 기준, 서버가 DB 에서 공간 조회) ---------- */

const routeChargers = ref({ status: 'idle', message: '', byPlace: [] })
let chargerToken = 0
const editingPlan = computed(() => savedPlans.value.find((p) => p.id === editingPlanId.value) ?? null)

async function loadRouteChargers() {
  const token = ++chargerToken
  const message = (text) => (routeChargers.value = { status: 'message', message: text, byPlace: [] })
  if (!auth.isLoggedIn) return message('로그인하고 여행계획을 저장하면 여행지 주변 충전소를 찾아 드려요.')
  const plan = editingPlan.value
  if (!plan) return message('일정을 저장하거나 내 계획에서 불러오면 여행지 주변 충전소를 찾아 드려요.')
  message('충전소를 찾는 중...')
  try {
    const chargers = await fetchRouteChargers(plan.id)
    if (token !== chargerToken) return // 그사이 다른 계획을 불러옴
    routeChargers.value = {
      status: 'done',
      message: '',
      byPlace: plan.places.map((place, i) => ({ place, chargers: chargers.filter((c) => c.seq === i + 1) })),
    }
  } catch (e) {
    if (token === chargerToken) message(e.message)
  }
}

watch(() => [drawer.value, editingPlanId.value, auth.isLoggedIn], () => drawer.value === 'chargers' && loadRouteChargers())

function showCharger(c) {
  if (!map) return
  markProgrammaticMove()
  map.setLevel(4)
  map.setCenter(new kakao.maps.LatLng(c.lat, c.lng))
  if (isStackedLayout()) {
    drawer.value = null
    mapEl.value?.scrollIntoView({ behavior: 'smooth', block: 'center' })
  }
}

/* ---------- 저장 / 불러오기 / 삭제 ---------- */

async function loadSavedPlans() {
  if (!auth.isLoggedIn) {
    savedPlans.value = []
    return
  }
  try {
    savedPlans.value = await fetchPlans()
  } catch (e) {
    savedPlans.value = []
    ui.notify(e.message, { type: 'danger' })
  }
}

const sortedPlans = computed(() => [...savedPlans.value].sort((a, b) => String(b.updatedAt).localeCompare(String(a.updatedAt))))

function planPeriod(plan) {
  const nights = Math.round((new Date(plan.endDate) - new Date(plan.startDate)) / 86400000)
  return nights === 0 ? '당일치기' : `${nights}박 ${nights + 1}일`
}

function planRoute(plan) {
  const list = plan.places
  return list.length > 2 ? `${list[0].title} → … → ${list.at(-1).title}` : list.map((p) => p.title).join(' → ')
}

async function submit() {
  form.title = form.title.trim()
  endDateEl.value.setCustomValidity(form.startDate && form.endDate && form.endDate < form.startDate ? '도착일은 출발일 이후여야 합니다.' : '')
  if (!formEl.value.reportValidity()) return
  if (places.value.length === 0) {
    ui.notify('여행지를 1곳 이상 추가해주세요.', { type: 'danger' })
    startAdding()
    return
  }
  if (!auth.isLoggedIn) {
    ui.notify('로그인하면 여행계획을 저장할 수 있어요. 작성 중인 내용은 그대로 남아 있어요.')
    ui.openAuth('login')
    return
  }
  saving.value = true
  try {
    const { plan: saved, created } = await storePlan({
      id: editingPlan.value?.id ?? null,
      title: form.title,
      startDate: form.startDate,
      endDate: form.endDate,
      budget: Math.max(0, Math.floor(Number(form.budget) || 0)),
      memo: form.memo.trim(),
      places: places.value.map((p) => ({ ...p })),
    })
    savedPlans.value = [saved, ...savedPlans.value.filter((p) => p.id !== saved.id)]
    ui.notify(created ? '여행계획을 저장했습니다.' : '여행계획을 수정했습니다.', { type: 'success' })
    setEditing(saved.id)
  } catch (e) {
    ui.notify(e.message, { type: 'danger' })
  } finally {
    saving.value = false
  }
}

// 저장된 계획 / 작성 중인 내용 / 공유받은 계획을 화면에 채움
function applyDraft(draft) {
  form.title = draft.title ?? ''
  form.startDate = draft.startDate || toDateString()
  form.endDate = draft.endDate || toDateString()
  form.budget = draft.budget ?? ''
  form.memo = draft.memo ?? ''
  places.value = (draft.places ?? []).map((p) => ({ ...p }))
  sortByDay()
  activeDay.value = 0
}

function setEditing(id) {
  editingPlanId.value = id
  shareBanner.value = false
}

function loadPlan(plan) {
  applyDraft({ ...plan, budget: plan.budget || '' })
  setEditing(plan.id)
  placeCard.close()
  if (isStackedLayout()) drawer.value = null
  drawRoute()
  renderSearchMarkers()
}

async function deleteSavedPlan(plan) {
  if (!confirm('이 여행계획을 삭제할까요?')) return
  try {
    await removePlan(plan.id)
  } catch (e) {
    ui.notify(e.message, { type: 'danger' })
    return
  }
  savedPlans.value = savedPlans.value.filter((p) => p.id !== plan.id)
  if (editingPlanId.value === plan.id) resetPlan()
}

// 새로 만들기: 입력한 게 있으면 확인 후 비움 (저장된 계획은 지우지 않음)
function confirmResetPlan() {
  const hasInput = places.value.length > 0 || [form.title, String(form.budget ?? ''), form.memo].some((v) => v.trim() !== '')
  if (hasInput) {
    const message = editingPlanId.value
      ? '편집 중인 내용을 지우고 새 여행계획을 시작할까요?\n저장해 둔 여행계획은 그대로 남아 있어요.'
      : '작성 중인 여행지와 일정을 모두 지울까요?'
    if (!confirm(message)) return
  }
  resetPlan()
}

function resetPlan() {
  applyDraft({ places: [] })
  setEditing(null)
  drawRoute()
  renderSearchMarkers()
}

// 작성 중인 내용은 바뀔 때마다 브라우저에 저장
watch(
  () => ({ editingPlanId: editingPlanId.value, ...form, places: places.value }),
  (draft) => savePlanDraft(draft),
  { deep: true },
)

/* ---------- 공유 (계획 내용을 링크에 담음: JSON → UTF-8 → base64url, 사진 주소는 길어서 제외) ---------- */

function encodePlan(plan) {
  const data = {
    t: plan.title, s: plan.startDate, e: plan.endDate, b: plan.budget, m: plan.memo,
    p: plan.places.map((p) => [p.contentId, p.title, p.addr, +p.lat.toFixed(6), +p.lng.toFixed(6), p.day]),
  }
  let binary = ''
  new TextEncoder().encode(JSON.stringify(data)).forEach((byte) => (binary += String.fromCharCode(byte)))
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '')
}

// 공유 링크는 누구나 만들 수 있으므로 값의 형식과 길이를 모두 검사. 잘못된 링크면 null
function decodePlan(code) {
  try {
    const binary = atob(code.replace(/-/g, '+').replace(/_/g, '/'))
    const data = JSON.parse(new TextDecoder().decode(Uint8Array.from(binary, (ch) => ch.charCodeAt(0))))
    const text = (value, max) => String(value ?? '').trim().slice(0, max)
    const date = (value) => (/^\d{4}-\d{2}-\d{2}$/.test(value) ? value : '')
    const list = (Array.isArray(data.p) ? data.p : [])
      .slice(0, MAX_SHARED_PLACES)
      .filter(Array.isArray)
      .map(([contentId, title, addr, lat, lng, day]) => ({
        contentId: text(contentId, 20),
        title: text(title, 100),
        addr: text(addr, 200),
        image: '',
        lat: Number(lat),
        lng: Number(lng),
        day: Math.min(Math.max(parseInt(day, 10) || 1, 1), MAX_DAYS),
      }))
      .filter((p) => p.contentId && p.title && Number.isFinite(p.lat) && Number.isFinite(p.lng) && p.lat !== 0 && p.lng !== 0)
    if (list.length === 0) return null
    return {
      title: text(data.t, 50),
      startDate: date(data.s),
      endDate: date(data.e),
      budget: Number(data.b) > 0 ? Math.floor(Number(data.b)) : '',
      memo: text(data.m, 1000),
      places: list,
    }
  } catch {
    return null
  }
}

const copiedPlanId = ref(null)
async function sharePlan(plan) {
  const url = `${location.origin}${router.resolve({ name: 'plan', query: { share: encodePlan(plan) } }).href}`
  try {
    await navigator.clipboard.writeText(url)
    copiedPlanId.value = plan.id
    setTimeout(() => copiedPlanId.value === plan.id && (copiedPlanId.value = null), 2000)
  } catch {
    prompt('아래 링크를 복사해 공유하세요.', url) // 클립보드 권한이 없을 때
  }
}

// 링크로 들어온 경우 (?share=... 공유받은 계획, ?saved=id 월드컵에서 저장한 코스)
function applyQuery() {
  const { share, saved } = route.query
  if (!share && !saved) return
  router.replace({ query: {} }) // 새로고침해도 다시 불러오지 않도록
  if (typeof share === 'string') {
    const shared = decodePlan(share)
    if (!shared) return ui.notify('공유 링크가 올바르지 않습니다.', { type: 'danger' })
    if (places.value.length > 0 && !confirm('작성 중인 여행계획이 있습니다. 공유받은 여행계획으로 바꿀까요?')) return
    applyDraft(shared)
    setEditing(null)
    shareBanner.value = true
    return
  }
  const id = Number(saved)
  if (!savedPlans.value.some((p) => p.id === id)) return
  highlightPlanId.value = id
  savedBanner.value = true
  drawer.value = 'saved'
  nextTick(() => document.querySelector(`[data-plan-id="${id}"]`)?.scrollIntoView({ block: 'nearest' }))
}

// 이 화면에서 로그인 · 로그아웃하면 저장 목록을 다시 불러옴
watch(() => auth.isLoggedIn, async () => {
  await loadSavedPlans()
  if (editingPlanId.value && !editingPlan.value) editingPlanId.value = null
})

// 서랍을 열고 닫으면 가려지는 쪽이 바뀌므로 지도를 다시 맞춤
watch(drawer, (open, was) => {
  if (!open !== !was) nextTick(() => fitPlan())
})

/* ---------- 시작 ---------- */

onMounted(async () => {
  unbindLayout = bindMapAppLayout(() => map)
  window.addEventListener('keydown', onKeydown)
  await loadSavedPlans()
  // 작성 중이던 내용 복원 (수정 중이던 계획이 그새 삭제됐으면 새 계획으로)
  const draft = getPlanDraft()
  applyDraft(draft)
  setEditing(savedPlans.value.some((p) => p.id === draft.editingPlanId) ? draft.editingPlanId : null)
  applyQuery()
  scheduleWeather()
  try {
    await loadKakaoMap()
    map = createMap(mapEl.value, { ...DEFAULT_CENTER, level: 12 })
    routeLayer = createRouteLayer(map, {
      onRoute: (road, index) => {
        roadRoutes.value = { ...roadRoutes.value, [drawnDays[index]]: road }
        drawLegLabels()
      },
    })
    nearbyLayer = createNearbyLayer({
      map,
      onSelect: (attraction) => openCard(attraction),
      onStatus: (status) => {
        nearbyFar.value = status === 'far'
      },
    })
    chargerLayer = createChargerLayer({
      map,
      onStatus: (status, count, message) => (chargerStatus.value = chargerLayerLabel(status, count, message)),
      onOpen: (station) => {
        placeCard.close()
        chargerCard.open(station, { small: true })
      },
    })
    drawRoute()
  } catch (e) {
    mapError.value = e.message
  }
})

onBeforeUnmount(() => {
  unbindLayout?.()
  window.removeEventListener('keydown', onKeydown)
  clearTimeout(weatherTimer)
  placeCard.close()
  chargerCard.close()
  nearbyLayer?.destroy()
  chargerLayer?.destroy()
  routeObjects.forEach((obj) => obj.setMap(null))
  legLabels.forEach((obj) => obj.setMap(null))
  routeLayer?.clear()
  searchMarkers.forEach((m) => m?.setMap(null))
  map = null
})
</script>

<template>
  <!-- 화면 전체가 지도, 왼쪽에 여행 시트, 시트 옆에 서랍(메모 · 날씨 · 충전소 · 내 계획) -->
  <main class="plan" :class="{ 'has-drawer': drawer }">
    <div class="plan-map">
      <!-- 지도 위쪽: 관광지 검색 -->
      <div class="map-top plan-map-top">
        <section class="map-search" aria-label="관광지 검색">
          <form class="map-search-form" role="search" @submit.prevent="submitSearch">
            <svg class="map-search-icon" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path d="M11.742 10.344a6.5 6.5 0 1 0-1.397 1.398h-.001q.044.06.098.115l3.85 3.85a1 1 0 0 0 1.415-1.414l-3.85-3.85a1 1 0 0 0-.115-.1zM12 6.5a5.5 5.5 0 1 1-11 0 5.5 5.5 0 0 1 11 0" /></svg>
            <input id="plan-search-input" ref="searchInputEl" v-model="keyword" type="search" class="form-control"
              :placeholder="activeDay ? `${activeDay}일차에 담을 곳 찾기 (예: 해운대)` : '담을 곳 찾기 (예: 해운대)'"
              aria-label="관광지 검색" autocomplete="off" required @input="onSearchInput" />
            <button type="submit" class="btn btn-primary btn-sm">검색</button>
          </form>
        </section>
        <button v-if="searchActive && !search.open" type="button" class="map-results-btn" aria-controls="search-panel" @click="setSearchOpen(true)">
          검색 결과 {{ search.results?.length ?? 0 }}건 보기
        </button>
      </div>

      <div id="map" ref="mapEl">
        <div v-if="mapError" class="h-100 d-flex align-items-center justify-content-center bg-body-tertiary text-center p-3">
          <p class="text-danger mb-0">{{ mapError }}</p>
        </div>
      </div>

      <ul class="map-legend-float map-legend list-unstyled small" aria-label="지도 표시">
        <li class="legend-toggle-item">
          <button type="button" class="legend-toggle" :aria-pressed="nearbyOn" @click="toggleNearby">
            <span class="legend-switch" aria-hidden="true"></span>주변 관광지
          </button>
        </li>
        <li class="legend-toggle-item">
          <button type="button" class="legend-toggle" :aria-pressed="chargerOn" @click="toggleCharger">
            <span class="legend-switch" aria-hidden="true"></span>전기차 충전소
          </button>
        </li>
        <li v-if="search.results?.length">
          <span class="legend-icons" aria-hidden="true"><TypeIcon v-for="id in ['12', '14', '39']" :key="id" :type-id="id" :size="16" :show-title="false" /></span>
          <span>검색 결과</span>
        </li>
        <li v-if="nearbyOn && nearbyFar">
          <span class="legend-icons legend-small" aria-hidden="true"><TypeIcon v-for="id in ['12', '39']" :key="id" :type-id="id" :size="12" :show-title="false" /></span>
          <span>지도를 확대하면 주변 관광지가 보여요</span>
        </li>
        <li v-if="chargerOn">
          <span class="legend-icons" aria-hidden="true"><ChargerIcon :size="16" /><ChargerIcon :available="false" :size="16" /></span>
          <span>{{ chargerStatus === 'off' ? '전기차 충전소' : chargerStatus }}</span>
        </li>
      </ul>
    </div>

    <!-- 여행 시트 -->
    <aside ref="sheetEl" class="plan-sheet" :class="{ 'is-searching': searchPanelShown }" aria-labelledby="page-title">
      <!-- 검색 결과: 검색하면 시트 내용 대신 보임 -->
      <section v-show="searchPanelShown" id="search-panel" class="search-panel" aria-label="검색 결과">
        <div class="search-panel-head">
          <button type="button" class="btn btn-link btn-sm px-0" @click="setSearchOpen(false)">← 내 일정</button>
          <span class="search-panel-count" role="status" aria-live="polite">
            {{ search.loading ? '검색 중...' : search.results ? `검색 결과 ${search.results.length}건` : '' }}
          </span>
          <button type="button" class="btn btn-link btn-sm px-0" @click="clearSearch">검색 지우기</button>
        </div>
        <p v-if="activeDay" class="plan-search-target">담으면 <strong :style="{ color: dayColor(activeDay) }">{{ activeDay }}일차</strong> 맨 끝에 들어가요</p>
        <ul class="list-group list-group-flush map-search-list">
          <li v-if="search.loading" class="list-group-item small text-secondary">검색 중...</li>
          <li v-else-if="search.error" class="list-group-item small text-danger">{{ search.error }}</li>
          <li v-else-if="search.results?.length === 0" class="list-group-item small text-secondary">검색 결과가 없습니다.</li>
          <li v-for="(a, i) in search.results ?? []" :key="a.contentId" class="list-group-item search-item" :class="{ 'is-selected': i === search.selected }">
            <button type="button" class="search-item-main" title="지도에서 보기" @click="selectSearchResult(i)">
              <TypeIcon :type-id="a.contentTypeId" :size="28" />
              <span class="min-w-0">
                <span class="search-item-title">{{ a.title }}</span>
                <span class="search-item-sub">{{ typeName(a.contentTypeId) }} · {{ a.addr || '주소 정보 없음' }}</span>
              </span>
            </button>
            <button type="button" class="btn btn-sm btn-outline-primary flex-shrink-0" :disabled="isAdded(a.contentId)" @click="addPlace(a)">
              {{ isAdded(a.contentId) ? '담김' : '담기' }}
            </button>
          </li>
        </ul>
      </section>

      <div v-show="!searchPanelShown" class="plan-sheet-main">
        <header class="plan-head">
          <div class="plan-head-top">
            <h1 id="page-title" class="plan-eyebrow">나의 여행계획</h1>
            <span v-if="editingPlan" class="plan-state">저장한 계획</span>
            <button type="button" class="plan-link" @click="confirmResetPlan">새로 만들기</button>
          </div>
          <form id="plan-form" ref="formEl" novalidate @submit.prevent="submit">
            <input id="plan-title" v-model="form.title" type="text" class="plan-title-input" maxlength="50" placeholder="여행 이름을 지어 주세요"
              aria-label="여행 제목" required />
            <div class="plan-dates">
              <input id="start-date" v-model="form.startDate" type="date" required aria-label="출발일" />
              <span class="plan-dates-arrow" aria-hidden="true">→</span>
              <input id="end-date" ref="endDateEl" v-model="form.endDate" type="date" :min="form.startDate" required aria-label="도착일"
                @input="$event.target.setCustomValidity('')" />
              <span class="plan-nights">{{ dayCount === 1 ? '당일치기' : `${dayCount - 1}박 ${dayCount}일` }}</span>
            </div>
          </form>
          <nav class="plan-tools" aria-label="여행 정보">
            <button v-for="[key, label, icon] in DRAWER_TABS" :key="key" type="button" class="plan-tool" :class="{ 'is-active': drawer === key }"
              :aria-expanded="drawer === key" aria-controls="plan-drawer" @click="toggleDrawer(key)">
              <span aria-hidden="true">{{ icon }}</span>{{ label }}<span v-if="key === 'saved' && savedPlans.length" class="plan-tool-count">{{ savedPlans.length }}</span>
            </button>
          </nav>
        </header>

        <p v-if="shareBanner" class="et-notice plan-notice" role="status">
          공유받은 여행계획을 불러왔어요. 확인하고 <strong>저장하기</strong>를 누르면 내 계획이 돼요.
        </p>

        <!-- 시작 화면: 세 가지 방법 -->
        <section v-if="places.length === 0" class="plan-start" aria-labelledby="plan-start-title">
          <h2 id="plan-start-title" class="plan-start-title">어떻게 시작할까요?</h2>
          <p class="plan-start-desc">고른 곳들이 지도 위에 실제 길로 이어져요.</p>
          <div class="plan-start-options">
            <button v-for="(option, i) in START_OPTIONS" :key="option.key" type="button" class="plan-start-option" :class="`is-${option.key}`"
              :style="{ animationDelay: `${i * 70}ms` }" @click="chooseStart(option)">
              <span class="plan-start-icon" aria-hidden="true">{{ option.icon }}</span>
              <span class="plan-start-text"><strong>{{ option.title }}</strong><small>{{ option.desc }}</small></span>
              <span class="plan-start-arrow" aria-hidden="true">→</span>
            </button>
          </div>
          <button v-if="savedPlans.length" type="button" class="plan-link plan-start-saved" @click="drawer = 'saved'">
            📁 저장한 계획 {{ savedPlans.length }}개 불러오기
          </button>
        </section>

        <template v-else>
          <!-- 일차 탭 -->
          <div class="plan-days" role="tablist" aria-label="일차">
            <button type="button" role="tab" class="plan-day-tab" :class="{ 'is-active': !activeDay }" :aria-selected="!activeDay" @click="activeDay = 0">
              전체
            </button>
            <button v-for="day in dayCount" :key="day" type="button" role="tab" class="plan-day-tab" :class="{ 'is-active': activeDay === day }"
              :aria-selected="activeDay === day" :style="{ '--day': dayColor(day) }" @click="activeDay = day">
              <span class="plan-day-dot" aria-hidden="true"></span>{{ day }}일차
              <span v-if="dayWeather(day)" class="plan-day-tab-weather" :title="describeWeather(dayWeather(day))[0]">
                {{ describeWeather(dayWeather(day))[1] }}{{ formatTemp(dayWeather(day).max) }}
              </span>
            </button>
          </div>

          <p class="plan-stats" aria-live="polite">
            <strong>{{ stats.count }}곳</strong>
            <template v-if="stats.meters > 0">
              <span v-if="stats.seconds">🚗 {{ formatDrive(stats.seconds) }}</span>
              <span>{{ stats.allRoad ? '' : '약 ' }}{{ formatMeters(stats.meters) }}</span>
              <span v-if="!stats.seconds" class="text-secondary">걸어서 {{ formatDuration(stats.meters / WALK_METERS_PER_MIN) }}</span>
            </template>
          </p>

          <!-- 타임라인 -->
          <div class="plan-timeline" @dragend="onDragEnd">
            <section v-for="d in timelineDays" :key="d.day" class="plan-day" :class="{ 'is-drop': overDay === d.day }" :style="{ '--day': d.color }"
              :aria-label="`${d.day}일차`" @dragover.prevent="dragIndex !== null && (overDay = d.day)" @drop.prevent="onDropDay(d.day)">
              <header class="plan-day-head">
                <span class="plan-day-badge">{{ d.day }}일차</span>
                <span class="plan-day-date">{{ formatDayLabel(d.date) }}</span>
                <span v-if="dayWeather(d.day)" class="plan-day-weather">
                  {{ describeWeather(dayWeather(d.day))[1] }} {{ formatTemp(dayWeather(d.day).min) }} / {{ formatTemp(dayWeather(d.day).max) }}
                </span>
              </header>
              <ol class="plan-stops">
                <li v-for="{ place, index } in d.items" :key="place.contentId" class="plan-stop-row">
                  <div v-if="legInfo(index)" class="plan-leg" :class="{ 'is-road': legInfo(index).road }">{{ legText(index) }}</div>
                  <article class="plan-stop" draggable="true"
                    :class="{ dragging: dragIndex === index, 'drag-over': overIndex === index && dragIndex !== index }"
                    @dragstart="onDragStart($event, index)" @dragover.prevent.stop="onDragOver(index)" @drop.prevent.stop="onDrop(index)">
                    <span class="plan-stop-num" aria-hidden="true">{{ index + 1 }}</span>
                    <button type="button" class="plan-stop-main" :aria-label="`${index + 1}번 ${place.title} 지도에서 보기`" @click="openCard(place)">
                      <span class="plan-stop-photo">
                        <img v-if="place.image" :src="place.image" alt="" loading="lazy" referrerpolicy="no-referrer" @error="$event.target.remove()" />
                      </span>
                      <span class="plan-stop-text">
                        <strong>{{ place.title }}</strong>
                        <small>{{ place.addr || '주소 정보 없음' }}</small>
                      </span>
                    </button>
                    <div class="plan-stop-tools">
                      <select v-if="dayCount > 1" v-model.number="place.day" class="plan-stop-day" :aria-label="`${place.title} 방문 일차`" @change="changeDay">
                        <option v-for="day in dayCount" :key="day" :value="day">{{ day }}일차</option>
                      </select>
                      <span class="plan-stop-moves">
                        <button type="button" :aria-label="`${place.title} 앞으로`" :disabled="!canShift(index, -1)" @click="shiftPlace(index, -1)">▲</button>
                        <button type="button" :aria-label="`${place.title} 뒤로`" :disabled="!canShift(index, 1)" @click="shiftPlace(index, 1)">▼</button>
                      </span>
                      <button type="button" class="plan-stop-remove" :aria-label="`${place.title} 빼기`" @click="removePlace(index)">✕</button>
                    </div>
                  </article>
                </li>
              </ol>
              <button type="button" class="plan-add" @click="startAdding(d.day)">
                + {{ d.items.length ? '여기에 더 담기' : '이날 갈 곳 담기' }}
              </button>
            </section>
          </div>
        </template>

        <footer v-if="places.length" class="plan-foot">
          <span v-if="!auth.isLoggedIn" class="plan-foot-note">로그인하면 저장돼요</span>
          <span v-else-if="editingPlan" class="plan-foot-note">'{{ editingPlan.title }}' 수정 중</span>
          <button type="submit" form="plan-form" class="btn btn-primary plan-save" :disabled="saving">
            {{ saving ? '저장 중...' : editingPlan ? '수정 저장' : '저장하기' }}
          </button>
        </footer>
      </div>
    </aside>

    <!-- 서랍 -->
    <Transition name="plan-drawer">
      <aside v-if="drawer" id="plan-drawer" class="plan-drawer" :aria-label="drawerTab[1]">
        <div class="plan-drawer-backdrop" aria-hidden="true" @click="drawer = null"></div>
        <div class="plan-drawer-panel">
          <header class="plan-drawer-head">
            <h2 class="plan-drawer-title"><span aria-hidden="true">{{ drawerTab[2] }}</span> {{ drawerTab[1] }}</h2>
            <button type="button" class="btn-close" aria-label="닫기" @click="drawer = null"></button>
          </header>

          <div class="plan-drawer-body">
            <!-- 메모 · 경비 -->
            <section v-if="drawer === 'memo'" class="et-form">
              <div class="mb-3">
                <label for="budget" class="form-label">예상 경비 (원)</label>
                <input id="budget" v-model="form.budget" type="number" class="form-control" min="0" step="1000" placeholder="0" />
              </div>
              <div>
                <label for="memo" class="form-label">상세 계획</label>
                <textarea id="memo" v-model="form.memo" class="form-control" rows="10" maxlength="1000" placeholder="교통편, 준비물, 일정별 메모 등"></textarea>
                <p class="small text-secondary mt-1 mb-0 text-end">{{ form.memo.length }}/1000 · 저장하기를 누르면 함께 저장돼요</p>
              </div>
            </section>

            <!-- 일차별 날씨 · 일출/일몰 -->
            <section v-else-if="drawer === 'weather'" aria-label="일차별 날씨 · 일출/일몰">
              <div v-if="weatherDays.length === 0" class="et-empty">
                <span class="et-empty-icon" aria-hidden="true"><svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="4" /><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4" /></svg></span>
                여행지를 담으면 일차별 날씨와 일출·일몰 시각이 보여요.
              </div>
              <div class="plan-weather-list">
                <article v-for="w in weatherDays" :key="w.day" class="plan-weather-card" :style="{ '--day': dayColor(w.day) }">
                  <div class="d-flex justify-content-between gap-2">
                    <strong class="plan-weather-day">{{ w.day }}일차</strong>
                    <span class="text-secondary">{{ formatDayLabel(w.date) }}</span>
                  </div>
                  <div class="small text-secondary text-truncate" :title="w.stops.join(' → ') || w.place.title">
                    {{ w.stops.length ? w.stops.join(' → ') : `일정 없음 (${w.place.title} 기준)` }}
                  </div>
                  <div v-if="w.loading" class="plan-weather-body small text-secondary">불러오는 중...</div>
                  <div v-else class="plan-weather-body small">
                    <div class="plan-weather-row">
                      <template v-if="w.weather">
                        <span class="weather-icon" aria-hidden="true">{{ describeWeather(w.weather)[1] }}</span>
                        <span>{{ describeWeather(w.weather)[0] }}</span>
                        <span class="weather-temp"><span class="text-primary">{{ formatTemp(w.weather.min) }}</span> / <span class="text-danger">{{ formatTemp(w.weather.max) }}</span></span>
                        <span class="text-secondary">강수 {{ w.weather.pop }}%</span>
                      </template>
                      <span v-else class="text-secondary">{{ w.weatherNote }}</span>
                    </div>
                    <div class="plan-weather-row">
                      <template v-if="w.sun"><span>🌅 {{ w.sun.sunrise }}</span><span>🌇 {{ w.sun.sunset }}</span></template>
                      <span v-else class="text-secondary">일출·일몰 정보 없음</span>
                    </div>
                  </div>
                </article>
              </div>
              <p class="small text-secondary mt-2 mb-0">
                각 일차의 첫 여행지 기준이에요. 기상청 단기예보는 오늘부터 3일 뒤까지만 나오고, 일출·일몰(한국천문연구원)은 모든 날짜를 볼 수 있어요.
              </p>
            </section>

            <!-- 여행지 주변 충전소 -->
            <section v-else-if="drawer === 'chargers'" aria-label="여행지 주변 전기차 충전소">
              <div class="d-grid gap-2">
                <p v-if="routeChargers.status !== 'done'" class="small text-secondary border rounded p-3 text-center mb-0">{{ routeChargers.message }}</p>
                <article v-for="(row, index) in routeChargers.byPlace" :key="row.place.contentId" class="route-charger-place">
                  <div class="d-flex gap-2 align-items-center small fw-bold">
                    <span class="plan-pin plan-pin-sm" :style="{ background: dayColor(row.place.day) }" aria-hidden="true">{{ index + 1 }}</span>
                    <span class="text-truncate">{{ row.place.title }}</span>
                  </div>
                  <p v-if="row.chargers.length === 0" class="small text-secondary mb-0 mt-1">2km 안에 충전소가 없어요.</p>
                  <button v-for="c in row.chargers" :key="c.statId" type="button" class="route-charger-item" title="지도에서 보기" @click="showCharger(c)">
                    <span class="text-truncate">
                      <strong>{{ c.statNm }}</strong><br />
                      <span class="text-secondary">{{ formatMeters(c.distance) }}{{ c.maxOutput ? ` · 최대 ${c.maxOutput}kW` : '' }} · {{ c.busiNm }}</span>
                    </span>
                    <span class="badge route-charger-badge" :class="c.available > 0 ? 'text-bg-success' : 'text-bg-secondary'">충전 가능 {{ c.available }}/{{ c.total }}</span>
                  </button>
                </article>
              </div>
              <p class="small text-secondary mt-2 mb-0">
                저장한 여행계획의 여행지마다 반경 2km 안 충전소를 가까운 순으로 3곳씩 보여줘요. 지금 충전할 수 있는 곳이 먼저 나와요.
              </p>
            </section>

            <!-- 내 계획 (저장 목록) -->
            <section v-else id="saved-plans" aria-label="저장한 여행계획">
              <p v-if="savedBanner" class="et-notice et-notice-success" role="status">
                <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12l5 5 9-10" /></svg>
                <span>여행지 월드컵에서 만든 코스를 저장했어요. <strong>불러오기</strong>를 누르면 지도에서 동선과 일차별 일정을 볼 수 있어요.</span>
              </p>
              <div class="d-grid gap-2">
                <p v-if="!auth.isLoggedIn" class="text-secondary border rounded p-3 text-center mb-0">
                  로그인하면 여행계획을 저장하고 불러올 수 있어요.<br />
                  <button type="button" class="btn btn-sm btn-primary mt-2" @click="ui.openAuth('login')">로그인</button>
                </p>
                <p v-else-if="savedPlans.length === 0" class="text-secondary border rounded p-3 text-center mb-0">저장한 여행계획이 없어요.</p>
                <article v-for="plan in sortedPlans" :key="plan.id" class="card plan-saved" :data-plan-id="plan.id"
                  :class="{ 'is-editing': plan.id === editingPlanId, 'saved-plan-new': plan.id === highlightPlanId }">
                  <span v-if="plan.id === highlightPlanId" class="saved-plan-new-badge">✨ 방금 저장한 코스</span>
                  <div class="card-body">
                    <div class="d-flex justify-content-between gap-2">
                      <h3 class="h6 card-title fw-bold mb-1">{{ plan.title }}</h3>
                      <span v-if="plan.id === editingPlanId" class="badge text-bg-primary align-self-start">보는 중</span>
                    </div>
                    <p class="small text-secondary mb-1">{{ plan.startDate }} ~ {{ plan.endDate }} ({{ planPeriod(plan) }}) · 경비 {{ plan.budget.toLocaleString() }}원</p>
                    <p class="small mb-2 text-truncate">{{ planRoute(plan) }} · {{ plan.places.length }}곳 · {{ formatMeters(plan.totalDistance) }}</p>
                    <div class="d-flex gap-2 justify-content-end">
                      <button type="button" class="btn btn-sm btn-outline-primary" @click="loadPlan(plan)">불러오기</button>
                      <button type="button" class="btn btn-sm btn-outline-success" @click="sharePlan(plan)">{{ copiedPlanId === plan.id ? '링크 복사됨' : '공유' }}</button>
                      <button type="button" class="btn btn-sm btn-outline-danger" @click="deleteSavedPlan(plan)">삭제</button>
                    </div>
                  </div>
                </article>
              </div>
            </section>
          </div>
        </div>
      </aside>
    </Transition>

    <!-- 지도 위 카드: 이 요소를 카카오 오버레이 안으로 옮겨서 보여 줌 -->
    <div hidden>
      <div :ref="placeCard.hostRef" class="map-info-anchor" @wheel.stop @mousedown.stop @touchstart.stop>
        <PlaceCard v-if="placeCard.item.value" :attraction="placeCard.item.value.attraction" :large="placeCard.item.value.large"
          :action="planAction(placeCard.item.value.attraction)" @close="placeCard.close"
          @detail="openDetail(placeCard.item.value.attraction)" @action="addPlace(placeCard.item.value.attraction)" />
      </div>
      <div :ref="chargerCard.hostRef" class="map-info-anchor" @wheel.stop @mousedown.stop @touchstart.stop>
        <ChargerCard v-if="chargerCard.station.value" :station="chargerCard.station.value" :small="chargerCard.small.value" @close="chargerCard.close" />
      </div>
    </div>

    <AttractionDetailModal ref="detailModal" :action="planAction(detailTarget)" @action="addPlace(detailTarget)" />
  </main>
</template>
