<script setup>
/* global kakao */
/**
 * 나의 여행계획 (F104)
 * 관광지 검색(지도 위 검색창) · 주변 관광지 → 왼쪽 여행지 목록에 담기 → 드래그앤드롭(또는 ▲▼)으로 동선 변경 → 지도에 번호 핀 · 도로를 따라가는 경로선 · 구간 거리/시간
 * 일정(출발일 · 도착일, 여행지별 방문 일차), 예상 경비, 상세 계획과 함께 서버 DB 에 저장 (로그인 필요)
 * 오른쪽 패널: 일정 정보 · 일차별 일정/날씨/일출일몰(F111, F113) · 여행지 주변 충전소(F114) · 저장 목록(불러오기 · 공유 · 삭제)
 *
 * - 작성 중인 내용은 브라우저(localStorage)에 계속 저장 (새로고침해도 유지, 지역별 관광지 화면에서 '여행계획에 추가'한 곳도 여기로)
 * - 경로선은 서버가 카카오 길찾기로 찾은 자동차 도로 (못 찾은 구간은 점선 직선). 저장하는 거리는 직선거리 (서버가 다시 계산)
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
import { useSearchHere } from '@/composables/useSearchHere'
import { useChargerCard } from '@/composables/useChargerCard'
import { useAuthStore } from '@/stores/auth'
import { useUiStore } from '@/stores/ui'
import PlaceCard from '@/components/attraction/PlaceCard.vue'
import AttractionDetailModal from '@/components/attraction/AttractionDetailModal.vue'
import TypeIcon from '@/components/attraction/TypeIcon.vue'
import ChargerCard from '@/components/charger/ChargerCard.vue'
import ChargerIcon from '@/components/charger/ChargerIcon.vue'

const WALK_METERS_PER_MIN = 67
const BIKE_METERS_PER_MIN = 227
const MAX_DAYS = 30
const MAX_WEATHER_DAYS = 10
const MAX_SHARED_PLACES = 50
const SIDE_TABS = [['form', '일정 정보'], ['weather', '일차별 날씨'], ['chargers', '충전소'], ['saved', '저장 목록']]

const auth = useAuthStore()
const ui = useUiStore()
const route = useRoute()
const router = useRouter()

let map = null
let routeObjects = [] // 번호 핀
let legLabels = [] // 구간 거리 · 시간 라벨
let routeLayer = null // 경로선 (도로를 따라감)
const ROUTE_COLOR = '#5b2bd8'
let nearbyLayer = null
let chargerLayer = null
let unbindLayout = null

const mapEl = ref(null)
const mapError = ref('')
const searchFormEl = ref(null)
const sideTab = ref('form') // form | weather | chargers | saved

/* ---------- 작성 중인 계획 ---------- */

const form = reactive({ title: '', startDate: toDateString(), endDate: toDateString(), budget: '', memo: '' })
const places = ref([]) // 여행지 목록 (순서 = 동선) { contentId, title, addr, image, lat, lng, day }
const editingPlanId = ref(null)
const savedPlans = ref([]) // 서버에 저장된 내 여행계획
const saving = ref(false)
const shareBanner = ref(false)
const savedBanner = ref(false)
const highlightPlanId = ref(null)
const formEl = ref(null)
const endDateEl = ref(null)

const dayCount = computed(() => {
  const { startDate: start, endDate: end } = form
  if (!start || !end || end < start) return 1
  return Math.min(Math.round((new Date(end) - new Date(start)) / 86400000) + 1, MAX_DAYS)
})

// 여행 기간을 줄이면 넘치는 일차는 마지막 날로
watch(dayCount, (count) => places.value.forEach((p) => (p.day = Math.min(p.day, count))))

// 두 좌표 사이 직선거리 (m)
function distance(a, b) {
  const toRad = (deg) => (deg * Math.PI) / 180
  const dLat = toRad(b.lat - a.lat)
  const dLng = toRad(b.lng - a.lng)
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(toRad(a.lat)) * Math.cos(toRad(b.lat)) * Math.sin(dLng / 2) ** 2
  return 2 * 6371000 * Math.asin(Math.sqrt(h))
}

const legDistances = computed(() => places.value.map((p, i) => (i === 0 ? 0 : distance(places.value[i - 1], p))))
const totalDistance = computed(() => legDistances.value.reduce((sum, d) => sum + d, 0))

// 도로 경로 (지금 동선과 같은 순서일 때만 받아 둠). 받기 전에는 직선거리로 보여 줌
const roadRoute = shallowRef(null)
const roadDistance = computed(() => roadRoute.value?.distance ?? totalDistance.value)
// i 번째 여행지까지 오는 구간 설명: 지도 라벨 '🚗 12분 · 3.3km', 목록(좁음) '+3.3km·12분', 직선이면 '+1.4km'
function legText(i, { short = false } = {}) {
  const leg = roadRoute.value?.legs[i - 1]
  const meters = formatMeters(leg?.distance ?? legDistances.value[i])
  if (!leg?.road) return short ? `+${meters}` : meters
  return short ? `+${meters}·${formatDrive(leg.duration)}` : `🚗 ${formatDrive(leg.duration)} · ${meters}`
}

function formatDuration(minutes) {
  const total = Math.round(minutes)
  const hours = Math.floor(total / 60)
  return hours > 0 ? `${hours}시간 ${total % 60}분` : `${total}분`
}

const isAdded = (contentId) => places.value.some((p) => p.contentId === contentId)
const toPlanPlace = ({ contentId, title, addr, image, lat, lng }, day) => ({ contentId, title, addr: addr ?? '', image: image ?? '', lat, lng, day })

function addPlace(attraction) {
  if (!attraction || isAdded(attraction.contentId)) return
  places.value.push(toPlanPlace(attraction, places.value.at(-1)?.day ?? 1))
  // 검색 결과나 카드를 보고 있는 중이면 지도를 경로에 맞추지 않고 그대로 둠
  drawRoute({ fit: !searchActive.value && !placeCard.item.value })
  renderSearchMarkers()
}

function removePlace(index) {
  places.value.splice(index, 1)
  drawRoute()
  renderSearchMarkers()
}

function movePlace(from, to) {
  if (from === to || to < 0 || to >= places.value.length) return
  const [place] = places.value.splice(from, 1)
  places.value.splice(to, 0, place)
  drawRoute()
}

/* ---------- 드래그앤드롭 (왼쪽 여행지 목록) ---------- */

const dragIndex = ref(null)
const overIndex = ref(null)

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
  movePlace(dragIndex.value, index)
  onDragEnd()
}

function onDragEnd() {
  dragIndex.value = null
  overIndex.value = null
}

/* ---------- 지도: 번호 핀 + 경로선(Polyline) + 구간 거리 ---------- */

function drawRoute({ fit = true } = {}) {
  if (!map) return
  routeObjects.forEach((obj) => obj.setMap(null))
  routeObjects = []
  const path = places.value.map((p) => new kakao.maps.LatLng(p.lat, p.lng))
  roadRoute.value = null
  routeLayer.draw([{ points: places.value.map(({ lat, lng }) => ({ lat, lng })), color: ROUTE_COLOR }])
  drawLegLabels()
  places.value.forEach((place, i) => {
    const pin = document.createElement('button')
    pin.type = 'button'
    pin.className = 'plan-pin'
    pin.textContent = String(i + 1)
    pin.title = place.title
    pin.setAttribute('aria-label', `${i + 1}번 여행지 ${place.title}`)
    pin.addEventListener('click', () => openCard(place))
    routeObjects.push(new kakao.maps.CustomOverlay({ position: path[i], content: pin, zIndex: 3, clickable: true }))
  })
  routeObjects.forEach((obj) => obj.setMap(map))
  if (fit && path.length) fitMapBounds(map, path, { padding: [mapTopPadding(), 60, 50, 50] })
}

// 구간마다 거리(도로를 받으면 자동차 시간 · 도로 거리)를 선 가운데에
function drawLegLabels() {
  legLabels.forEach((obj) => obj.setMap(null))
  legLabels = []
  places.value.forEach((place, i) => {
    if (i === 0) return
    const prev = places.value[i - 1]
    const leg = roadRoute.value?.legs[i - 1]
    const label = document.createElement('div')
    label.className = leg?.road ? 'route-label is-road' : 'route-label'
    label.textContent = legText(i)
    legLabels.push(new kakao.maps.CustomOverlay({
      map,
      position: leg ? legMidpoint(leg) : new kakao.maps.LatLng((prev.lat + place.lat) / 2, (prev.lng + place.lng) / 2),
      content: label,
      yAnchor: 1.4,
      zIndex: 4,
    }))
  })
}

// 지도 위쪽 가운데 검색창이 가리는 높이
function mapTopPadding() {
  if (!searchFormEl.value || !mapEl.value || isStackedLayout()) return 40
  return Math.round(searchFormEl.value.getBoundingClientRect().bottom - mapEl.value.getBoundingClientRect().top) + 30
}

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

/* ---------- 지도 위 관광지 검색 (결과는 왼쪽 패널에, 지도에는 유형별 핀) ---------- */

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
  scrollPanelIntoView()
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
    fitMapBounds(map, results.map((a) => new kakao.maps.LatLng(a.lat, a.lng)), { padding: [mapTopPadding(), 60, 50, 50] })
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
  if (open) scrollPanelIntoView()
}

function scrollPanelIntoView() {
  if (isStackedLayout()) nextTick(() => document.getElementById('search-panel')?.scrollIntoView({ behavior: 'smooth', block: 'start' }))
}

/* ---------- 범례 스위치: 주변 관광지 · 전기차 충전소 (경로를 볼 때 방해되지 않도록 처음에는 꺼둠) ---------- */

const nearbyOn = ref(false)
const nearbyLabel = ref('주변 관광지')
const searchHere = useSearchHere()
const chargerOn = ref(false)
const chargerStatus = ref('off')
const chargerCard = useChargerCard(() => map)

function toggleNearby() {
  nearbyOn.value = !nearbyOn.value
  searchHere.setEnabled(nearbyOn.value)
  nearbyLayer?.setVisible(nearbyOn.value) // 처음 켤 때 불러옴 (너무 축소돼 있으면 확대했을 때)
}

function loadNearby() {
  searchHere.hide()
  nearbyLayer?.load().catch(() => {})
}

function toggleCharger() {
  chargerOn.value = !chargerOn.value
  if (!chargerOn.value) {
    chargerStatus.value = 'off'
    chargerCard.close()
  }
  chargerLayer?.setVisible(chargerOn.value)
}

/* ---------- 일차별 일정 · 날씨 / 일출 · 일몰 (F111, F113) ---------- */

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
  const [y, m, d] = form.startDate.split('-').map(Number)
  const days = Array.from({ length: Math.min(dayCount.value, MAX_WEATHER_DAYS) }, (_, i) => ({
    day: i + 1,
    date: toDateString(new Date(y, m - 1, d + i)),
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

/* ---------- 여행지 주변 전기차 충전소 (F114 - 저장한 계획 기준, 서버가 DB 에서 공간 조회) ---------- */

const routeChargers = ref({ status: 'idle', message: '', byPlace: [] })
let chargerToken = 0
const editingPlan = computed(() => savedPlans.value.find((p) => p.id === editingPlanId.value) ?? null)

async function loadRouteChargers() {
  const token = ++chargerToken
  const message = (text) => (routeChargers.value = { status: 'message', message: text, byPlace: [] })
  if (!auth.isLoggedIn) return message('로그인하고 여행계획을 저장하면 여행지 주변 충전소를 찾아 드려요.')
  const plan = editingPlan.value
  if (!plan) return message('일정을 저장하거나 저장 목록에서 불러오면 여행지 주변 충전소를 찾아 드려요.')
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

watch(() => [sideTab.value, editingPlanId.value, auth.isLoggedIn], () => sideTab.value === 'chargers' && loadRouteChargers())

function showCharger(c) {
  if (!map) return
  markProgrammaticMove()
  map.setLevel(4)
  map.setCenter(new kakao.maps.LatLng(c.lat, c.lng))
  if (isStackedLayout()) mapEl.value?.scrollIntoView({ behavior: 'smooth', block: 'center' })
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
    document.getElementById('plan-search-input')?.focus()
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
      budget: Number(form.budget) || 0,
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
}

function setEditing(id) {
  editingPlanId.value = id
  shareBanner.value = false
}

function loadPlan(plan) {
  applyDraft({ ...plan, budget: plan.budget || '' })
  setEditing(plan.id)
  placeCard.close()
  drawRoute()
  renderSearchMarkers()
  sideTab.value = 'form'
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

// 초기화: 입력한 게 있으면 확인 후 비움 (저장된 계획은 지우지 않음)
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
    sideTab.value = 'form'
    return
  }
  const id = Number(saved)
  if (!savedPlans.value.some((p) => p.id === id)) return
  highlightPlanId.value = id
  savedBanner.value = true
  sideTab.value = 'saved'
  nextTick(() => document.querySelector(`[data-plan-id="${id}"]`)?.scrollIntoView({ block: 'nearest' }))
}

// 이 화면에서 로그인 · 로그아웃하면 저장 목록을 다시 불러옴
watch(() => auth.isLoggedIn, async () => {
  await loadSavedPlans()
  if (editingPlanId.value && !editingPlan.value) editingPlanId.value = null
})

/* ---------- 시작 ---------- */

onMounted(async () => {
  unbindLayout = bindMapAppLayout(() => map)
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
      onRoute: (road) => {
        roadRoute.value = road
        drawLegLabels()
      },
    })
    searchHere.bind(map)
    searchHere.setEnabled(false)
    nearbyLayer = createNearbyLayer({
      map,
      onSelect: (attraction) => openCard(attraction),
      onStatus: (status) => {
        nearbyLabel.value = status === 'far' ? '주변 관광지 (지도를 확대하면 보여요)' : '주변 관광지'
        if (status === 'loaded') searchHere.markSearched()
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
  clearTimeout(weatherTimer)
  placeCard.close()
  chargerCard.close()
  nearbyLayer?.destroy()
  chargerLayer?.destroy()
  routeObjects.forEach((obj) => obj.setMap(null))
  legLabels.forEach((obj) => obj.setMap(null))
  routeLayer?.clear()
  searchMarkers.forEach((m) => m?.setMap(null))
  searchHere.unbind()
  map = null
})
</script>

<template>
  <!-- 지도 앱 레이아웃: 왼쪽(검색 결과 · 여행지 목록) | 지도 | 오른쪽(일정 · 날씨 · 충전소 · 저장 목록) -->
  <main class="map-app map-app-3col">
    <aside class="app-panel plan-panel" :class="{ 'is-searching': searchPanelShown }" aria-labelledby="page-title">
      <div class="app-panel-head">
        <h2 id="page-title" class="app-title">나의 여행계획</h2>
        <p class="app-desc">지도 위 검색창이나 주변 관광지에서 여행지를 담고, 순서를 바꿔 동선을 짜보세요.</p>
      </div>

      <!-- 검색 결과: 검색하면 이 패널의 나머지 내용 대신 보임 -->
      <section v-show="searchPanelShown" id="search-panel" class="search-panel" aria-label="검색 결과">
        <div class="search-panel-head">
          <button type="button" class="btn btn-link btn-sm px-0" @click="setSearchOpen(false)">← 여행지 목록</button>
          <span class="search-panel-count" role="status" aria-live="polite">
            {{ search.loading ? '검색 중...' : search.results ? `검색 결과 ${search.results.length}건` : '' }}
          </span>
          <button type="button" class="btn btn-link btn-sm px-0" @click="clearSearch">검색 지우기</button>
        </div>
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
              {{ isAdded(a.contentId) ? '담김' : '추가' }}
            </button>
          </li>
        </ul>
      </section>

      <!-- 여행지 목록 (드래그앤드롭으로 순서 변경 = 동선) -->
      <div class="app-panel-body app-panel-pad">
        <div class="d-flex justify-content-between align-items-center mb-1">
          <h3 class="h6 fw-bold mb-0">여행지 목록 <span class="text-secondary fw-normal small">{{ places.length }}곳</span></h3>
          <button type="button" class="btn-ghost btn-ghost-sm" @click="confirmResetPlan">초기화</button>
        </div>
        <p class="small text-secondary mb-2">끌어서 놓거나 ▲▼ 버튼으로 순서를 바꿀 수 있어요.</p>
        <dl v-if="places.length > 1" class="route-summary small mb-2">
          <div><dt>총 거리 ({{ roadRoute ? '도로' : '직선' }})</dt><dd>{{ formatMeters(roadDistance) }}</dd></div>
          <div v-if="roadRoute?.duration"><dt>자동차</dt><dd>{{ formatDrive(roadRoute.duration) }}</dd></div>
          <div><dt>도보</dt><dd>{{ formatDuration(roadDistance / WALK_METERS_PER_MIN) }}</dd></div>
          <div v-if="!roadRoute?.duration"><dt>자전거</dt><dd>{{ formatDuration(roadDistance / BIKE_METERS_PER_MIN) }}</dd></div>
        </dl>
        <div v-if="places.length === 0" class="et-empty">
          <span class="et-empty-icon" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M9 4 3 6v14l6-2 6 2 6-2V4l-6 2-6-2zM9 4v14M15 6v14" /></svg></span>
          <strong>아직 담은 여행지가 없어요</strong>지도 위 검색창에서 관광지를 찾아 담아 보세요.
          <RouterLink class="et-empty-cta" to="/worldcup">어디 갈지 모르겠다면? 여행지 월드컵으로 코스 추천받기 →</RouterLink>
        </div>
        <ol class="list-group mb-0" @dragend="onDragEnd">
          <li v-for="(place, i) in places" :key="place.contentId" class="list-group-item plan-item" draggable="true"
            :class="{ dragging: dragIndex === i, 'drag-over': overIndex === i && dragIndex !== i }"
            @dragstart="onDragStart($event, i)" @dragover.prevent="onDragOver(i)" @drop.prevent="onDrop(i)">
            <span class="plan-handle" aria-hidden="true">⋮⋮</span>
            <button type="button" class="plan-pin plan-pin-sm border-0" :aria-label="`${place.title} 지도에서 보기`" @click="openCard(place)">{{ i + 1 }}</button>
            <div class="flex-grow-1 min-w-0">
              <div class="small fw-semibold text-truncate" :title="place.title">{{ place.title }}</div>
              <div class="d-flex align-items-center gap-2 mt-1">
                <select v-model.number="place.day" class="form-select form-select-sm w-auto" :aria-label="`${place.title} 방문 일차`">
                  <option v-for="d in dayCount" :key="d" :value="d">{{ d }}일차</option>
                </select>
                <span v-if="i > 0" class="small text-secondary text-nowrap" :title="roadRoute ? '앞 여행지에서 자동차 시간 · 도로 거리' : '앞 여행지에서 직선거리'">{{ legText(i, { short: true }) }}</span>
              </div>
            </div>
            <div class="btn-group-vertical btn-group-sm">
              <button type="button" class="btn btn-outline-secondary py-0" :aria-label="`${place.title} 위로`" :disabled="i === 0" @click="movePlace(i, i - 1)">▲</button>
              <button type="button" class="btn btn-outline-secondary py-0" :aria-label="`${place.title} 아래로`" :disabled="i === places.length - 1" @click="movePlace(i, i + 1)">▼</button>
            </div>
            <button type="button" class="btn btn-sm btn-outline-danger" :aria-label="`${place.title} 삭제`" @click="removePlace(i)">✕</button>
          </li>
        </ol>
      </div>
    </aside>

    <div class="app-map">
      <!-- 지도 위쪽 가운데: 검색창 + '이 지도에서 다시 찾기' -->
      <div class="map-top">
        <section class="map-search" aria-label="관광지 검색">
          <form ref="searchFormEl" class="map-search-form" role="search" @submit.prevent="submitSearch">
            <svg class="map-search-icon" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path d="M11.742 10.344a6.5 6.5 0 1 0-1.397 1.398h-.001q.044.06.098.115l3.85 3.85a1 1 0 0 0 1.415-1.414l-3.85-3.85a1 1 0 0 0-.115-.1zM12 6.5a5.5 5.5 0 1 1-11 0 5.5 5.5 0 0 1 11 0" /></svg>
            <input id="plan-search-input" v-model="keyword" type="search" class="form-control" placeholder="여행지로 담을 관광지 찾기 (예: 해운대)"
              aria-label="관광지 검색" autocomplete="off" required @input="onSearchInput" />
            <button type="submit" class="btn btn-primary btn-sm">검색</button>
          </form>
        </section>
        <button v-if="searchActive && !search.open" type="button" class="map-results-btn" aria-controls="search-panel" @click="setSearchOpen(true)">
          검색 결과 {{ search.results?.length ?? 0 }}건 보기
        </button>
        <button v-if="searchHere.visible.value" type="button" class="map-float-btn" @click="loadNearby">
          <span aria-hidden="true">↻</span> 이 지도에서 다시 찾기
        </button>
      </div>

      <div id="map" ref="mapEl">
        <div v-if="mapError" class="h-100 d-flex align-items-center justify-content-center bg-light text-center p-3">
          <p class="text-danger mb-0">{{ mapError }}</p>
        </div>
      </div>

      <ul class="map-legend-float map-legend list-unstyled small" aria-label="지도 표시 설명">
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
        <li><span class="plan-pin plan-pin-sm" aria-hidden="true">1</span><span>내 여행지 (방문 순서)</span></li>
        <li><span class="legend-route" aria-hidden="true"></span><span class="route-label">1.2km</span><span>이동 경로 · 자동차 시간 · 거리</span></li>
        <li v-if="search.results?.length">
          <span class="legend-icons" aria-hidden="true"><TypeIcon v-for="id in ['12', '14', '39']" :key="id" :type-id="id" :size="16" :show-title="false" /></span>
          <span>검색 결과 (유형별 아이콘)</span>
        </li>
        <li v-if="nearbyOn">
          <span class="legend-icons legend-small" aria-hidden="true"><TypeIcon v-for="id in ['12', '39']" :key="id" :type-id="id" :size="12" :show-title="false" /></span>
          <span>{{ nearbyLabel }}</span>
        </li>
        <li v-if="chargerOn">
          <span class="legend-icons" aria-hidden="true"><ChargerIcon :size="16" /><ChargerIcon :available="false" :size="16" /></span>
          <span>{{ chargerStatus === 'off' ? '전기차 충전소' : chargerStatus }}</span>
        </li>
      </ul>
    </div>

    <aside class="app-panel app-panel-side" aria-label="일정 정보">
      <ul class="nav nav-tabs app-tabs" role="tablist">
        <li v-for="[key, label] in SIDE_TABS" :key="key" class="nav-item" role="presentation">
          <button :id="`tab-${key}`" class="nav-link" :class="{ active: sideTab === key }" type="button" role="tab" :aria-controls="`pane-${key}`"
            :aria-selected="sideTab === key" @click="sideTab = key">
            {{ label }}<span v-if="key === 'saved'" class="badge rounded-pill text-bg-light border ms-1">{{ savedPlans.length }}</span>
          </button>
        </li>
      </ul>

      <div class="tab-content app-panel-body">
        <!-- 일정 정보: 제목 · 출발일 · 도착일 · 예상 경비 · 상세 계획 -->
        <div v-show="sideTab === 'form'" id="pane-form" class="tab-pane fade show active app-panel-pad" role="tabpanel" aria-labelledby="tab-form" tabindex="0">
          <div v-if="shareBanner" class="et-notice" role="status">
            공유받은 여행계획을 불러왔어요. 내용을 확인하고 <strong>일정 저장</strong>을 누르면 내 여행계획으로 저장됩니다.
          </div>
          <p v-if="!auth.isLoggedIn" class="et-notice">
            <svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="9" /><path d="M12 8h.01M11 12h1v4h1" /></svg>
            여행계획은 로그인한 뒤 저장할 수 있어요. 작성 중인 내용은 이 브라우저에 남아 있어요.
          </p>
          <p v-if="editingPlan" class="small text-primary fw-semibold mb-2">'{{ editingPlan.title }}' 편집 중</p>
          <form ref="formEl" class="et-form" novalidate @submit.prevent="submit">
            <div class="mb-2">
              <label for="plan-title" class="form-label">여행 제목</label>
              <input id="plan-title" v-model="form.title" type="text" class="form-control" maxlength="50" placeholder="예: 부산 바다 여행" required />
            </div>
            <div class="row g-2 mb-1">
              <div class="col-6">
                <label for="start-date" class="form-label">출발일</label>
                <input id="start-date" v-model="form.startDate" type="date" class="form-control" required />
              </div>
              <div class="col-6">
                <label for="end-date" class="form-label">도착일</label>
                <input id="end-date" ref="endDateEl" v-model="form.endDate" type="date" class="form-control" :min="form.startDate" required
                  @input="$event.target.setCustomValidity('')" />
              </div>
            </div>
            <p class="small text-secondary mb-2">{{ dayCount === 1 ? '당일치기' : `${dayCount - 1}박 ${dayCount}일` }} · 여행지마다 방문 일차를 고를 수 있어요.</p>
            <div class="mb-2">
              <label for="budget" class="form-label">예상 경비 (원)</label>
              <input id="budget" v-model="form.budget" type="number" class="form-control" min="0" step="1000" placeholder="0" />
            </div>
            <div class="mb-3">
              <label for="memo" class="form-label">상세 계획</label>
              <textarea id="memo" v-model="form.memo" class="form-control" rows="6" maxlength="1000" placeholder="교통편, 준비물, 일정별 메모 등"></textarea>
            </div>
            <div class="et-actions">
              <button type="button" class="btn-ghost" @click="confirmResetPlan">초기화</button>
              <button type="submit" class="btn btn-primary" :disabled="saving">{{ saving ? '저장 중...' : editingPlan ? '수정 저장' : '일정 저장' }}</button>
            </div>
          </form>
        </div>

        <!-- 일차별 일정 · 날씨 · 일출/일몰 -->
        <div v-show="sideTab === 'weather'" id="pane-weather" class="tab-pane fade show active app-panel-pad" role="tabpanel" aria-labelledby="tab-weather" tabindex="0">
          <section aria-labelledby="plan-weather-title">
            <h3 id="plan-weather-title" class="visually-hidden">일차별 일정 · 날씨 · 일출/일몰</h3>
            <div v-if="weatherDays.length === 0" class="et-empty">
              <span class="et-empty-icon" aria-hidden="true"><svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="4" /><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4" /></svg></span>
              여행지를 추가하면 일차별 날씨와 일출·일몰 시각이 보여요.
            </div>
            <div class="plan-weather-list">
              <article v-for="w in weatherDays" :key="w.day" class="plan-weather-card">
                <div class="d-flex justify-content-between gap-2">
                  <strong>{{ w.day }}일차</strong>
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
              각 일차의 첫 여행지 기준입니다. 기상청 단기예보는 오늘부터 3일 뒤까지만 제공되고, 일출·일몰(한국천문연구원)은 모든 날짜를 볼 수 있어요.
            </p>
          </section>
        </div>

        <!-- 여행지 주변 충전소 -->
        <div v-show="sideTab === 'chargers'" id="pane-chargers" class="tab-pane fade show active app-panel-pad" role="tabpanel" aria-labelledby="tab-chargers" tabindex="0">
          <section aria-labelledby="route-chargers-title">
            <h3 id="route-chargers-title" class="visually-hidden">여행지 주변 전기차 충전소</h3>
            <div class="d-grid gap-2">
              <p v-if="routeChargers.status !== 'done'" class="small text-secondary border rounded p-3 text-center mb-0">{{ routeChargers.message }}</p>
              <article v-for="(row, index) in routeChargers.byPlace" :key="row.place.contentId" class="route-charger-place">
                <div class="d-flex gap-2 align-items-center small fw-bold">
                  <span class="plan-pin plan-pin-sm" aria-hidden="true">{{ index + 1 }}</span>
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
              (한국환경공단 충전소 정보를 DB 에 저장해 두고 조회합니다)
            </p>
          </section>
        </div>

        <!-- 저장 목록 -->
        <div v-show="sideTab === 'saved'" id="pane-saved" class="tab-pane fade show active app-panel-pad" role="tabpanel" aria-labelledby="tab-saved" tabindex="0">
          <h3 class="visually-hidden">저장한 여행계획</h3>
          <p v-if="savedBanner" class="et-notice et-notice-success" role="status">
            <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12l5 5 9-10" /></svg>
            <span>여행지 월드컵에서 만든 코스를 저장했어요. <strong>불러오기</strong>를 누르면 지도에서 동선과 일차별 일정을 볼 수 있어요.</span>
          </p>
          <div class="d-grid gap-2">
            <p v-if="!auth.isLoggedIn" class="text-secondary border rounded p-3 text-center mb-0">
              로그인하면 여행계획을 저장하고 불러올 수 있어요.<br />
              <button type="button" class="btn btn-sm btn-primary mt-2" @click="ui.openAuth('login')">로그인</button>
            </p>
            <p v-else-if="savedPlans.length === 0" class="text-secondary border rounded p-3 text-center mb-0">저장한 여행계획이 없습니다.</p>
            <article v-for="plan in sortedPlans" :key="plan.id" class="card" :data-plan-id="plan.id"
              :class="{ 'border-primary': plan.id === editingPlanId, 'saved-plan-new': plan.id === highlightPlanId }">
              <span v-if="plan.id === highlightPlanId" class="saved-plan-new-badge">✨ 방금 저장한 코스</span>
              <div class="card-body">
                <div class="d-flex justify-content-between gap-2">
                  <h4 class="h6 card-title fw-bold mb-1">{{ plan.title }}</h4>
                  <span v-if="plan.id === editingPlanId" class="badge text-bg-primary align-self-start">편집 중</span>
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
        </div>
      </div>
    </aside>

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
