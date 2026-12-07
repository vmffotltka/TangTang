<script setup>
/* global kakao */
/**
 * 지역별 관광지 (F101, F102, F103)
 * - 처음 들어오면 지도 중심 주변 관광지를 보여주고, 지도를 옮긴 뒤 '이 지도에서 다시 찾기'로 다시 조회
 * - 시도/구군으로 지역 조회, 지도 위 검색창으로 관광지 이름 검색
 * - 콘텐츠 유형 버튼(여러 개 선택 가능)으로 원하는 유형만 보기. 아무것도 고르지 않으면 전체
 * 지도에는 유형별 색 · 아이콘 마커(가까운 마커는 묶음), 왼쪽 패널에는 목록 / 추천 사진 탭.
 * 마커 · 목록 · 검색 결과를 누르면 관광지 카드가 열리고, 상세보기와 여행계획에 추가(F104 연동)를 할 수 있음.
 * 범례의 '전기차 충전소' 스위치를 켜면 지도에 보이는 지역의 충전소도 함께 표시 (F114)
 */
import { computed, nextTick, onBeforeUnmount, onMounted, ref, shallowRef } from 'vue'
import { useUiStore } from '@/stores/ui'
import { MAX_ITEMS, PAGE_SIZE, fetchByRegion, fetchCoursesNear, fetchGallery, fetchNearby, searchAttractions } from '@/api/attractions'
import { CONTENT_TYPES, COURSE_TYPE, MARKER_COLORS, typeName } from '@/utils/contentTypes'
import { formatMeters } from '@/utils/format'
import {
  CLUSTER_STYLES, DEFAULT_CENTER, bindMapAppLayout, createMap, currentMapArea, distanceBetween, fitMapBounds,
  focusOnMap, getMarkerImage, isProgrammaticMove, isStackedLayout, loadKakaoMap,
} from '@/utils/kakaoMap'
import { PLAN_DRAFT_KEY, addToPlanDraft, isInPlanDraft } from '@/utils/planDraft'
import RegionSelect from '@/components/common/RegionSelect.vue'
import TypeIcon from '@/components/attraction/TypeIcon.vue'
import PlaceCard from '@/components/attraction/PlaceCard.vue'
import AttractionDetailModal from '@/components/attraction/AttractionDetailModal.vue'
import ChargerIcon from '@/components/charger/ChargerIcon.vue'
import ChargerCard from '@/components/charger/ChargerCard.vue'
import { chargerLayerLabel, createChargerLayer } from '@/utils/charger'
import { useChargerCard } from '@/composables/useChargerCard'

const CLUSTER_MIN_LEVEL = 6 // 이 축척부터 가까운 마커를 묶어서 표시
const START_LEVEL = 5 // 첫 화면 축척 (마커가 묶이지 않고 보이는 정도)
const TYPE_IDS = Object.keys(CONTENT_TYPES)

const ui = useUiStore()

// 카카오 지도 객체는 Vue 가 감싸지 않도록 일반 변수로
let map = null
let geocoder = null
let clusterer = null
let markers = []
let unbindLayout = null
let chargerLayer = null

const mapEl = ref(null)
const mapError = ref('')
const searchFormEl = ref(null)

/* ---------- 조회 조건 · 결과 ---------- */

const region = ref({ sido: '', gugun: '' })
const regionSelect = ref(null)
const selectedTypes = ref([]) // 비어 있으면 전체
const attractions = shallowRef([])
const summary = ref({ text: '지도 주변 관광지를 불러오는 중...', error: false })
const querying = ref(false)
const tab = ref('list')
let lastQuery = null // { mode: 'nearby' | 'region', params, label, courseArea }
let queryToken = 0

const setSummary = (text, error = false) => (summary.value = { text, error })

const isTypePressed = (id) => (id === '' ? selectedTypes.value.length === 0 : selectedTypes.value.includes(id))

// '전체' → 선택 해제, 유형 → 켜고 끄기. 전부 켜면 '전체'와 같으므로 해제
function toggleType(id) {
  if (id === '') selectedTypes.value = []
  else if (selectedTypes.value.includes(id)) selectedTypes.value = selectedTypes.value.filter((t) => t !== id)
  else selectedTypes.value = [...selectedTypes.value, id]
  if (selectedTypes.value.length === TYPE_IDS.length) selectedTypes.value = []
  if (lastQuery) runQuery({ fit: lastQuery.mode === 'region' })
}

const selectedTypeLabel = () =>
  selectedTypes.value.length === 0 ? '관광정보' : selectedTypes.value.map((id) => CONTENT_TYPES[id]).join('·')

// 고른 유형만 조회. API 는 유형을 하나씩만 받으므로 여러 개면 유형별로 나눠 조회해서 합침
// 여행코스(25)는 대부분 지역 코드 없이 좌표만 있어서, courseArea(지역 중심 또는 지도 중심 반경) 안에서 따로 찾음
async function fetchByTypes(fetchFn, params, courseArea) {
  const jobs = []
  if (selectedTypes.value.length === 0) {
    jobs.push(fetchFn({ ...params, contentTypeId: '' }))
    if (courseArea) jobs.push(fetchCoursesNear(courseArea, PAGE_SIZE))
  } else {
    const perType = selectedTypes.value.length === 1 ? MAX_ITEMS : PAGE_SIZE
    selectedTypes.value.forEach((type) => {
      if (type === COURSE_TYPE && courseArea) jobs.push(fetchCoursesNear(courseArea, perType))
      else jobs.push(fetchFn({ ...params, contentTypeId: type }, perType))
    })
  }
  const results = await Promise.all(jobs)
  const seen = new Set()
  return {
    items: results.flatMap((r) => r.items).filter((a) => !seen.has(a.contentId) && seen.add(a.contentId)),
    totalCount: results.reduce((sum, r) => sum + r.totalCount, 0),
    isTruncated: results.some((r) => r.isTruncated),
    skipped: results.reduce((sum, r) => sum + r.skipped, 0),
  }
}

async function runQuery({ fit }) {
  const query = lastQuery
  const token = ++queryToken
  querying.value = true
  setSummary('조회 중입니다...')
  try {
    const isNearby = query.mode === 'nearby'
    const result = await fetchByTypes(isNearby ? fetchNearby : fetchByRegion, query.params, query.courseArea)
    if (token !== queryToken) return // 그사이 다른 조건으로 다시 조회함
    // 유형별로 나눠 받은 결과를 합쳤으므로 다시 정렬 (지도 주변: 가까운 순, 지역: 이름순)
    const items = [...result.items].sort(isNearby ? (a, b) => a.dist - b.dist : (a, b) => a.title.localeCompare(b.title, 'ko'))
    showResults({ ...result, items }, {
      fit,
      label: `${query.label} ${selectedTypeLabel()}`,
      truncatedHint: isNearby ? '가까운 곳부터 보여줘요. 지도를 확대하면 더 자세히 볼 수 있어요.' : '구군이나 콘텐츠 유형으로 범위를 좁혀보세요.',
    })
    markSearched()
  } catch (e) {
    if (token === queryToken) setSummary(e.message, true)
  } finally {
    if (token === queryToken) querying.value = false
  }
}

function showResults({ items, totalCount, isTruncated, skipped }, { fit, label, truncatedHint }) {
  attractions.value = items
  renderMarkers(items, { fit })
  tab.value = 'list'
  listEl.value?.scrollTo?.({ top: 0 })

  const skippedText = skipped > 0 ? ` (위치 정보가 잘못된 ${skipped}건 제외)` : ''
  if (items.length === 0) setSummary(`${label} 조회 결과가 없습니다.${skippedText}`)
  else if (isTruncated) setSummary(`${label} 총 ${totalCount.toLocaleString()}건 중 ${items.length}건을 표시합니다.${skippedText} ${truncatedHint}`)
  else setSummary(`${label} ${items.length}건을 찾았습니다.${skippedText}`)
}

/** 지금 보이는 지도 영역의 관광지 (첫 화면, '이 지도에서 다시 찾기') */
async function searchMapArea() {
  if (!map) return
  searchHereVisible.value = false
  const area = currentMapArea(map)
  const courseRadius = Math.min(area.radius, 20000)
  lastQuery = {
    mode: 'nearby',
    params: area,
    courseArea: { lat: area.lat, lng: area.lng, radius: courseRadius },
    label: `지도 중심 ${formatMeters(courseRadius)} 안`,
  }
  loadGalleryForMapCenter()
  await runQuery({ fit: false })
}

// 여행코스를 찾을 지역 중심 좌표와 반경 (구군: 8km, 시도: 20km). 못 찾으면 null
const regionAreaCache = new Map()
function findRegionArea(sidoName, gugunName) {
  const query = [sidoName, gugunName].filter(Boolean).join(' ')
  if (!geocoder) return Promise.resolve(null)
  if (!regionAreaCache.has(query)) {
    regionAreaCache.set(query, new Promise((resolve) => {
      geocoder.addressSearch(query, (result, status) => {
        if (status !== kakao.maps.services.Status.OK || !result[0]) return resolve(null)
        resolve({ lat: Number(result[0].y), lng: Number(result[0].x), radius: gugunName ? 8000 : 20000 })
      })
    }))
  }
  return regionAreaCache.get(query)
}

async function searchRegion() {
  if (!region.value.sido) {
    setSummary('시도를 선택해주세요.', true)
    return
  }
  const { sidoName, gugunName } = regionSelect.value.names()
  lastQuery = {
    mode: 'region',
    params: { sidoCode: region.value.sido, gugunCode: region.value.gugun },
    label: [sidoName, gugunName].filter(Boolean).join(' '),
    courseArea: await findRegionArea(sidoName, gugunName),
  }
  loadGallery(sidoName, gugunName)
  await runQuery({ fit: true })
}

/* ---------- 지도 마커 ---------- */

function renderMarkers(list, { fit = true } = {}) {
  if (!map) return
  closeCard()
  clusterer.clear()
  markers = list.map((attraction) => {
    const marker = new kakao.maps.Marker({
      position: new kakao.maps.LatLng(attraction.lat, attraction.lng),
      title: attraction.title,
      image: getMarkerImage(attraction.contentTypeId),
    })
    kakao.maps.event.addListener(marker, 'click', () => openCard(attraction))
    return marker
  })
  clusterer.addMarkers(markers)
  if (fit) fitMapBounds(map, markers.map((m) => m.getPosition()), { padding: [mapTopPadding(), 50, 50, 50] })
}

// 지도 위쪽 가운데 검색창이 가리는 높이 (지도를 맞출 때 위쪽 여백)
function mapTopPadding() {
  if (!searchFormEl.value || !mapEl.value || isStackedLayout()) return 40
  return Math.round(searchFormEl.value.getBoundingClientRect().bottom - mapEl.value.getBoundingClientRect().top) + 30
}

/* ---------- 관광지 카드 (지도 위) · 여행계획에 추가 ---------- */

// 카드는 이 화면의 Vue 요소를 카카오 지도 오버레이 안으로 옮겨서 보여 줌 (Vue 가 계속 내용을 갱신)
const cardHost = ref(null)
const card = shallowRef(null) // { attraction, large }
let cardOverlay = null
const draftVersion = ref(0) // 여행계획에 담은 목록이 바뀌면 버튼 상태 갱신

function planAction(attraction) {
  draftVersion.value // 의존성 등록
  return attraction && { label: '여행계획에 추가', doneLabel: '✓ 여행계획에 담김', done: isInPlanDraft(attraction.contentId) }
}
const cardAction = computed(() => planAction(card.value?.attraction))
const detailTarget = shallowRef(null)
const detailAction = computed(() => planAction(detailTarget.value))

function addToPlan(attraction) {
  const count = addToPlanDraft(attraction)
  draftVersion.value++
  ui.notify(`'${attraction.title}'을(를) 여행계획에 담았어요. (총 ${count}곳)`, { link: { to: '/plan', label: '여행계획 보기 →' }, timeout: 5000 })
}

// 마커 · 목록 · 검색 결과 공통: 그곳으로 이동해서 카드 열기
// (목록에서 연 경우 마커가 묶여 있을 수 있으므로 마커가 보이는 축척까지 확대)
async function openCard(attraction, { large = false } = {}) {
  if (!map) return openDetail(attraction)
  closeCard()
  card.value = { attraction, large }
  await nextTick()
  cardOverlay = new kakao.maps.CustomOverlay({
    content: cardHost.value,
    position: new kakao.maps.LatLng(attraction.lat, attraction.lng),
    zIndex: 10,
    clickable: true,
  })
  cardOverlay.setMap(map)
  focusOnMap(map, new kakao.maps.LatLng(attraction.lat, attraction.lng), { maxLevel: CLUSTER_MIN_LEVEL - 1 })
}

function closeCard() {
  cardOverlay?.setMap(null)
  cardOverlay = null
  card.value = null
}

const detailModal = ref(null)
function openDetail(attraction) {
  detailTarget.value = attraction
  detailModal.value.open(attraction)
}

// 다른 탭(여행계획 화면)에서 목록이 바뀌면 버튼 상태 갱신
function onStorage(event) {
  if (event.key === PLAN_DRAFT_KEY) draftVersion.value++
}

/* ---------- 추천 사진 (한국관광공사 관광사진 갤러리, F112) ---------- */

const gallery = ref({ title: '추천 사진', photos: [], status: 'idle' }) // idle | loading | done | error
const brokenPhotos = ref(new Set()) // 지워진 사진 주소는 목록에서 뺌
const visiblePhotos = computed(() => gallery.value.photos.filter((p) => !brokenPhotos.value.has(p.image)))

async function loadGallery(sidoName, gugunName) {
  const keyword = gugunName ? `${sidoName} ${gugunName}` : sidoName
  gallery.value = { title: `${keyword} 추천 사진`, photos: [], status: 'loading' }
  try {
    const photos = await fetchGallery(keyword, 12)
    if (gallery.value.title !== `${keyword} 추천 사진`) return // 그사이 다시 조회함
    gallery.value = { ...gallery.value, photos, status: 'done' }
  } catch {
    gallery.value = { ...gallery.value, status: 'error' } // 부가 기능이라 안내만
  }
}

// 지도 중심의 시도 · 시군구 이름으로 추천 사진 (예: '서울특별시 중구')
function loadGalleryForMapCenter() {
  const center = map.getCenter()
  geocoder.coord2RegionCode(center.getLng(), center.getLat(), (regions, status) => {
    const found = status === kakao.maps.services.Status.OK && regions.find((r) => r.region_type === 'B')
    if (found) loadGallery(found.region_1depth_name, found.region_2depth_name)
  })
}

function zoomPhoto(photo) {
  const items = visiblePhotos.value.map((p) => ({
    src: p.image,
    caption: [p.title, p.location, p.photographer && `📷 ${p.photographer}`, p.month].filter(Boolean).join(' · '),
  }))
  ui.openLightbox(items, visiblePhotos.value.indexOf(photo))
}

/* ---------- 지도 위 관광지 이름 검색 ---------- */
// 결과는 왼쪽 패널에 보여 줘서 지도를 가리지 않음. 결과는 지도에도 유형별 핀으로.
// '← 관광지 목록'으로 돌아가도 결과 핀은 남고, 지도 위 '검색 결과 N건 보기'로 다시 열 수 있음.

const keyword = ref('')
const search = ref({ results: null, loading: false, error: '', selected: null, open: false })
let searchMarkers = []
let searchToken = 0
const searchActive = computed(() => search.value.loading || search.value.results !== null || search.value.error)
const searchPanelShown = computed(() => searchActive.value && search.value.open)

function renderSearchMarkers() {
  searchMarkers.forEach((m) => m.setMap(null))
  const { results, selected } = search.value
  searchMarkers = (results ?? []).map((attraction, i) => {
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
  closeCard()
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
  searchMarkers.forEach((marker, i) => {
    marker.setImage(getMarkerImage(search.value.results[i].contentTypeId, { large: i === index }))
    marker.setZIndex(i === index ? 8 : 6)
  })
  nextTick(() => document.querySelector('.search-item.is-selected')?.scrollIntoView({ block: 'nearest' }))
  openCard(attraction, { large: true })
}

function clearSearch() {
  searchToken++
  keyword.value = ''
  search.value = { results: null, loading: false, error: '', selected: null, open: false }
  renderSearchMarkers()
  closeCard()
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

/* ---------- '이 지도에서 다시 찾기' ---------- */
// 마지막으로 찾은 영역에서 지도가 많이 움직였거나, 사용자가 확대 · 축소했을 때 버튼을 보여줌
// (카드를 열 때처럼 코드로 옮기거나 확대한 것은 그 축척을 새 기준으로 삼고 버튼을 띄우지 않음)

const searchHereVisible = ref(false)
let searched = null

function updateSearchHere() {
  if (!searched) {
    searchHereVisible.value = false
    return
  }
  if (isProgrammaticMove()) searched.level = map.getLevel()
  const moved = distanceBetween(map.getCenter(), searched.center) > searched.radius * 0.35
  searchHereVisible.value = moved || map.getLevel() !== searched.level
}

// 지금 보이는 영역을 '찾은 영역'으로 기록 (지도 이동이 끝난 뒤)
function markSearched() {
  if (!map) return
  requestAnimationFrame(() => setTimeout(() => {
    if (!map) return
    searched = { center: map.getCenter(), radius: currentMapArea(map).radius, level: map.getLevel() }
    updateSearchHere()
  }, 350))
}

/* ---------- 전기차 충전소 스위치 (F114) ---------- */

const chargerOn = ref(false)
const chargerStatus = ref('off')
const chargerCard = useChargerCard(() => map)

function toggleCharger() {
  chargerOn.value = !chargerOn.value
  if (!chargerOn.value) {
    chargerStatus.value = 'off'
    chargerCard.close()
  }
  chargerLayer?.setVisible(chargerOn.value)
}

/* ---------- 시작 ---------- */

const listEl = ref(null)

onMounted(async () => {
  window.addEventListener('storage', onStorage)
  unbindLayout = bindMapAppLayout(() => map)
  try {
    await loadKakaoMap()
    map = createMap(mapEl.value, { ...DEFAULT_CENTER, level: START_LEVEL })
    geocoder = new kakao.maps.services.Geocoder()
    clusterer = new kakao.maps.MarkerClusterer({
      map,
      averageCenter: true,
      minLevel: CLUSTER_MIN_LEVEL,
      styles: CLUSTER_STYLES,
      calculator: [10, 30], // 10개 미만 / 30개 미만 / 그 이상 → CLUSTER_STYLES 순서
    })
    kakao.maps.event.addListener(map, 'idle', updateSearchHere)
    chargerLayer = createChargerLayer({
      map,
      onStatus: (status, count, message) => (chargerStatus.value = chargerLayerLabel(status, count, message)),
      onOpen: (station) => chargerCard.open(station, { small: true }),
    })
    searchMapArea() // 첫 화면: 지도 주변 관광지
  } catch (e) {
    mapError.value = e.message
    setSummary(e.message, true)
  }
})

onBeforeUnmount(() => {
  window.removeEventListener('storage', onStorage)
  unbindLayout?.()
  closeCard()
  chargerCard.close()
  chargerLayer?.destroy()
  searchMarkers.forEach((m) => m.setMap(null))
  clusterer?.clear()
  map = null
})
</script>

<template>
  <!-- 지도 앱 레이아웃: 왼쪽 패널(검색 · 목록/사진) + 오른쪽 지도 -->
  <main class="map-app map-app-2col">
    <aside class="app-panel" :class="{ 'is-searching': searchPanelShown }" aria-labelledby="page-title">
      <div class="app-panel-head">
        <h2 id="page-title" class="app-title">지역별 관광정보</h2>
        <p class="app-desc">지도를 움직이거나 지역을 골라 관광지를 찾아보세요.</p>
        <form class="d-flex gap-2 align-items-start" novalidate @submit.prevent="searchRegion">
          <div class="flex-grow-1">
            <RegionSelect ref="regionSelect" v-model:sido="region.sido" v-model:gugun="region.gugun" id-prefix="attraction"
              size="sm" gugun-placeholder="구군 전체" @error="setSummary($event, true)" />
          </div>
          <button type="submit" class="btn btn-primary btn-sm px-3 text-nowrap" :disabled="querying">지역 조회</button>
        </form>
        <!-- 콘텐츠 유형 버튼: 여러 개를 함께 고를 수 있고, 아무것도 고르지 않으면 전체 -->
        <div class="type-filter mt-2" role="group" aria-label="콘텐츠 유형 골라 보기">
          <button type="button" class="type-chip type-chip-all" :aria-pressed="isTypePressed('')" @click="toggleType('')">전체</button>
          <button v-for="id in TYPE_IDS" :key="id" type="button" class="type-chip" :aria-pressed="isTypePressed(id)"
            :style="{ '--type-color': MARKER_COLORS[id] }" @click="toggleType(id)">
            <TypeIcon :type-id="id" :size="18" :show-title="false" />{{ CONTENT_TYPES[id] }}
          </button>
        </div>
        <p class="small mt-2 mb-0" :class="summary.error ? 'text-danger' : 'text-secondary'" role="status" aria-live="polite">{{ summary.text }}</p>
      </div>

      <!-- 검색 결과: 검색하면 이 패널의 나머지 내용 대신 보임 -->
      <section v-show="searchPanelShown" id="search-panel" class="search-panel" aria-label="검색 결과">
        <div class="search-panel-head">
          <button type="button" class="btn btn-link btn-sm px-0" @click="setSearchOpen(false)">← 관광지 목록</button>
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
          </li>
        </ul>
      </section>

      <ul class="nav nav-tabs app-tabs" role="tablist">
        <li class="nav-item" role="presentation">
          <button id="tab-list" class="nav-link" :class="{ active: tab === 'list' }" type="button" role="tab"
            aria-controls="pane-list" :aria-selected="tab === 'list'" @click="tab = 'list'">
            관광지 목록 <span class="badge rounded-pill bg-body-tertiary text-body border">{{ attractions.length }}</span>
          </button>
        </li>
        <li class="nav-item" role="presentation">
          <button id="tab-gallery" class="nav-link" :class="{ active: tab === 'gallery' }" type="button" role="tab"
            aria-controls="pane-gallery" :aria-selected="tab === 'gallery'" @click="tab = 'gallery'">추천 사진</button>
        </li>
      </ul>
      <div class="tab-content app-panel-body">
        <div v-show="tab === 'list'" id="pane-list" class="tab-pane fade show active" role="tabpanel" aria-labelledby="tab-list" tabindex="0">
          <div ref="listEl" class="list-group list-group-flush result-list">
            <p v-if="attractions.length === 0" class="small text-secondary text-center p-4 mb-0">
              표시할 관광지가 없어요.<br />지도를 옮기거나 지역을 바꿔 다시 찾아보세요.
            </p>
            <button v-for="a in attractions" :key="a.contentId" type="button" class="list-group-item list-group-item-action result-item" @click="openCard(a)">
              <TypeIcon :type-id="a.contentTypeId" :size="28" />
              <span class="flex-grow-1 min-w-0">
                <span class="d-block fw-semibold text-truncate">{{ a.title }}</span>
                <span class="d-block small text-secondary text-truncate">{{ a.addr }}</span>
              </span>
              <span class="small text-secondary flex-shrink-0 text-end">
                {{ CONTENT_TYPES[a.contentTypeId] ?? '' }}
                <span v-if="a.dist !== null" class="d-block">{{ formatMeters(a.dist) }}</span>
              </span>
            </button>
          </div>
        </div>
        <div v-show="tab === 'gallery'" id="pane-gallery" class="tab-pane fade show active p-2" role="tabpanel" aria-labelledby="tab-gallery" tabindex="0">
          <section aria-labelledby="gallery-title">
            <h3 id="gallery-title" class="h6 fw-bold mb-2">{{ gallery.title }}</h3>
            <p v-if="gallery.status !== 'done' || visiblePhotos.length === 0" class="small text-secondary mb-0">
              {{ { idle: '관광지를 조회하면 그 지역의 한국관광공사 추천 사진이 나와요.', loading: '사진을 불러오는 중...', error: '추천 사진을 불러오지 못했습니다.', done: '이 지역의 추천 사진이 없어요.' }[gallery.status] }}
            </p>
            <div class="row g-2">
              <div v-for="p in visiblePhotos" :key="p.image" class="col-6">
                <a class="gallery-item" :href="p.image" :aria-label="`${p.title} 사진 크게 보기`" @click.prevent="zoomPhoto(p)">
                  <img :src="p.image" :alt="p.title" loading="lazy" @error="brokenPhotos = new Set([...brokenPhotos, p.image])" />
                  <span class="gallery-caption">
                    <strong>{{ p.title }}</strong>
                    <span>{{ [p.photographer && `📷 ${p.photographer}`, p.month].filter(Boolean).join(' · ') }}</span>
                  </span>
                </a>
              </div>
            </div>
            <p class="small text-secondary mt-2 mb-0">사진 출처: 한국관광공사 관광사진 갤러리 · 사진을 누르면 크게 볼 수 있어요</p>
          </section>
        </div>
      </div>
    </aside>

    <div class="app-map">
      <!-- 지도 위쪽 가운데: 검색창 + '이 지도에서 다시 찾기' -->
      <div class="map-top">
        <section class="map-search" aria-label="관광지 검색">
          <form ref="searchFormEl" class="map-search-form" role="search" @submit.prevent="submitSearch">
            <svg class="map-search-icon" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path d="M11.742 10.344a6.5 6.5 0 1 0-1.397 1.398h-.001q.044.06.098.115l3.85 3.85a1 1 0 0 0 1.415-1.414l-3.85-3.85a1 1 0 0 0-.115-.1zM12 6.5a5.5 5.5 0 1 1-11 0 5.5 5.5 0 0 1 11 0" /></svg>
            <input v-model="keyword" type="search" class="form-control" placeholder="관광지 이름으로 찾기 (예: 경복궁)" aria-label="관광지 검색"
              autocomplete="off" required @search="onSearchInput" />
            <button type="submit" class="btn btn-primary btn-sm">검색</button>
          </form>
        </section>
        <!-- 검색 결과를 닫아 둔 동안 다시 여는 버튼 -->
        <button v-if="searchActive && !search.open" type="button" class="map-results-btn" aria-controls="search-panel" @click="setSearchOpen(true)">
          검색 결과 {{ search.results?.length ?? 0 }}건 보기
        </button>
        <button v-if="searchHereVisible" type="button" class="map-float-btn" @click="searchMapArea">
          <span aria-hidden="true">↻</span> 이 지도에서 다시 찾기
        </button>
      </div>
      <div id="map" ref="mapEl">
        <div v-if="mapError" class="h-100 d-flex align-items-center justify-content-center bg-body-tertiary text-center p-3">
          <p class="text-danger mb-0">{{ mapError }}</p>
        </div>
      </div>
      <!-- 지도에 표시되는 것 설명 -->
      <ul class="map-legend-float map-legend list-unstyled small" aria-label="지도 표시 설명">
        <!-- 관광지와 함께 주변 전기차 충전소 보기 (F114) -->
        <li class="legend-toggle-item">
          <button type="button" class="legend-toggle" :aria-pressed="chargerOn" @click="toggleCharger">
            <span class="legend-switch" aria-hidden="true"></span>전기차 충전소
          </button>
        </li>
        <li>
          <span class="legend-icons" aria-hidden="true">
            <TypeIcon v-for="id in ['12', '14', '39']" :key="id" :type-id="id" :size="16" :show-title="false" />
          </span>
          <span>관광지 (유형별 색·아이콘)</span>
        </li>
        <li><span class="legend-cluster" aria-hidden="true">12</span><span>가까운 관광지 묶음 (누르면 확대)</span></li>
        <li v-if="search.results?.length">
          <span class="legend-big-pin" aria-hidden="true"><TypeIcon type-id="12" :size="22" :show-title="false" /></span>
          <span>검색 결과에서 고른 곳</span>
        </li>
        <li v-if="chargerOn">
          <span class="legend-icons" aria-hidden="true"><ChargerIcon :size="16" /><ChargerIcon :available="false" :size="16" /></span>
          <span>{{ chargerStatus === 'off' ? '전기차 충전소' : chargerStatus }}</span>
        </li>
      </ul>
    </div>

    <!-- 지도 위 카드: 이 요소를 카카오 오버레이 안으로 옮겨서 보여 줌. 카드 안에서 스크롤 · 드래그할 때 지도가 움직이지 않도록 -->
    <div hidden>
      <div ref="cardHost" class="map-info-anchor" @wheel.stop @mousedown.stop @touchstart.stop>
        <PlaceCard v-if="card" :attraction="card.attraction" :large="card.large" :action="cardAction"
          @close="closeCard" @detail="openDetail(card.attraction)" @action="addToPlan(card.attraction)" />
      </div>
    </div>

    <div hidden>
      <div :ref="chargerCard.hostRef" class="map-info-anchor" @wheel.stop @mousedown.stop @touchstart.stop>
        <ChargerCard v-if="chargerCard.station.value" :station="chargerCard.station.value" :small="chargerCard.small.value" @close="chargerCard.close" />
      </div>
    </div>

    <AttractionDetailModal ref="detailModal" :action="detailAction" @action="addToPlan(detailTarget)" />
  </main>
</template>
