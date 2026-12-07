<script setup>
/* global kakao */
/**
 * 전기차 충전소 (F114)
 * 시도 · 구군을 고르면 서버가 한국환경공단 충전소 정보를 받아 충전소 단위로 묶어 줌.
 * 지도에는 지금 충전할 수 있는 곳(초록)과 없는 곳(회색)을 다르게 표시하고, 가까운 충전소는 숫자 원으로 묶음.
 * 처음 들어오면 지도 중심 구군의 충전소를 보여주고, 지도 중심이 다른 구군으로 옮겨 가면 '이 지도에서 다시 찾기'를 띄움.
 */
import { computed, onBeforeUnmount, onMounted, ref, shallowRef } from 'vue'
import { fetchChargers } from '@/api/chargers'
import { createChargerClusterer, createChargerMarkers, gugunAtCenter } from '@/utils/charger'
import { DEFAULT_CENTER, bindMapAppLayout, createMap, fitMapBounds, isProgrammaticMove, loadKakaoMap } from '@/utils/kakaoMap'
import { useChargerCard } from '@/composables/useChargerCard'
import RegionSelect from '@/components/common/RegionSelect.vue'
import ChargerIcon from '@/components/charger/ChargerIcon.vue'
import ChargerCard from '@/components/charger/ChargerCard.vue'

let map = null
let geocoder = null
let clusterer = null
let unbindLayout = null

const mapEl = ref(null)
const mapError = ref('')
const listEl = ref(null)
const region = ref({ sido: '', gugun: '' })
const regionSelect = ref(null)
const stations = shallowRef([])
const onlyAvailable = ref(false)
const loading = ref(false)
const summary = ref({ text: '지도 중심 지역의 충전소를 불러오는 중...', error: false })
const searchHereVisible = ref(false)
let searchedRegion = '' // 마지막으로 조회한 '시도.구군'

const card = useChargerCard(() => map)
const visibleStations = computed(() => (onlyAvailable.value ? stations.value.filter((s) => s.available > 0) : stations.value))
const setSummary = (text, error = false) => (summary.value = { text, error })

function render({ fit = true } = {}) {
  listEl.value?.scrollTo?.({ top: 0 })
  card.close()
  if (!map) return
  const markers = createChargerMarkers(visibleStations.value, (station) => card.open(station))
  clusterer.clear()
  clusterer.addMarkers(markers)
  if (fit) fitMapBounds(map, markers.map((m) => m.getPosition()), { padding: [60, 50, 50, 50] })
}

function toggleOnlyAvailable() {
  render({ fit: false })
}

// 고른 지역의 충전소 조회 (충전소가 많아 구군 단위)
async function searchRegion() {
  if (!region.value.sido || !region.value.gugun) {
    setSummary('시도와 구군을 선택해주세요. (충전소가 많아 구군 단위로 조회해요)', true)
    return
  }
  const { sidoName, gugunName } = regionSelect.value.names()
  const label = `${sidoName} ${gugunName}`
  loading.value = true
  searchHereVisible.value = false
  setSummary(`${label} 충전소 정보를 불러오는 중...`)
  try {
    stations.value = await fetchChargers(region.value.sido, region.value.gugun)
    searchedRegion = `${region.value.sido}.${region.value.gugun}`
    const chargerCount = stations.value.reduce((sum, s) => sum + s.total, 0)
    const availableCount = stations.value.reduce((sum, s) => sum + s.available, 0)
    setSummary(`${label} 충전소 ${stations.value.length}곳 · 충전기 ${chargerCount}대 중 ${availableCount}대 충전 가능 (한국환경공단 실시간 정보)`)
    render()
  } catch (e) {
    setSummary(e.message, true)
  } finally {
    loading.value = false
  }
}

// 지도 중심 구군으로 select 를 맞추고 조회 (첫 화면, '이 지도에서 다시 찾기')
async function searchMapCenter() {
  const found = await gugunAtCenter(map, geocoder).catch(() => null)
  if (!found) {
    setSummary('이 위치의 지역을 찾지 못했어요. 시도와 구군을 골라 조회하세요.', true)
    return
  }
  await regionSelect.value.setRegion(found.sidoCode, found.gugunCode)
  searchRegion()
}

// 지도 중심이 다른 구군이 되면 버튼 표시 (구군 단위로 모두 받아 오므로 같은 구군 안에서는 다시 찾을 필요 없음)
async function updateSearchHere() {
  if (!searchedRegion || isProgrammaticMove()) return
  const found = await gugunAtCenter(map, geocoder).catch(() => null)
  searchHereVisible.value = !!found && `${found.sidoCode}.${found.gugunCode}` !== searchedRegion
}

onMounted(async () => {
  unbindLayout = bindMapAppLayout(() => map)
  try {
    await loadKakaoMap()
    map = createMap(mapEl.value, { ...DEFAULT_CENTER, level: 7 })
    geocoder = new kakao.maps.services.Geocoder()
    clusterer = createChargerClusterer(map)
    kakao.maps.event.addListener(map, 'idle', updateSearchHere)
    searchMapCenter() // 첫 화면: 지도 중심(서울시청 → 서울 중구) 충전소
  } catch (e) {
    mapError.value = e.message
    setSummary('지도를 불러오지 못했어요. 시도와 구군을 골라 조회하면 목록으로 볼 수 있어요.', true)
  }
})

onBeforeUnmount(() => {
  unbindLayout?.()
  card.close()
  clusterer?.clear()
  map = null
})
</script>

<template>
  <!-- 지도 앱 레이아웃: 왼쪽 패널(지역 · 충전소 목록) + 오른쪽 지도 -->
  <main class="map-app map-app-2col">
    <aside class="app-panel" aria-labelledby="page-title">
      <div class="app-panel-head">
        <h2 id="page-title" class="app-title">전기차 충전소</h2>
        <p class="app-desc">여행지 주변 충전소의 위치와 지금 충전할 수 있는 충전기를 확인하세요.</p>
        <form class="d-flex gap-2 align-items-start" novalidate @submit.prevent="searchRegion">
          <div class="flex-grow-1">
            <RegionSelect ref="regionSelect" v-model:sido="region.sido" v-model:gugun="region.gugun" id-prefix="charger"
              size="sm" gugun-placeholder="구군 선택" @error="setSummary($event, true)" />
          </div>
          <button type="submit" class="btn btn-primary btn-sm px-3" :disabled="loading">조회</button>
        </form>
        <div class="form-check form-switch mt-2">
          <input id="only-available" v-model="onlyAvailable" class="form-check-input" type="checkbox" role="switch" @change="toggleOnlyAvailable" />
          <label class="form-check-label small" for="only-available">지금 충전할 수 있는 곳만</label>
        </div>
        <p class="small mt-2 mb-0" :class="summary.error ? 'text-danger' : 'text-secondary'" role="status" aria-live="polite">{{ summary.text }}</p>
      </div>

      <div class="app-panel-body">
        <h3 class="h6 fw-bold px-3 pt-2 mb-1">충전소 목록 <span class="badge rounded-pill bg-body-tertiary text-body border">{{ visibleStations.length }}</span></h3>
        <div ref="listEl" class="list-group list-group-flush result-list">
          <p v-if="visibleStations.length === 0" class="small text-secondary text-center p-4 mb-0">
            <template v-if="stations.length === 0">충전소를 불러오면 여기에 목록이 나와요.<br />지도를 옮기거나 시도·구군을 골라 다른 지역도 찾아보세요.</template>
            <template v-else>표시할 충전소가 없어요.</template>
          </p>
          <button v-for="s in visibleStations" :key="s.statId" type="button" class="list-group-item list-group-item-action result-item" @click="card.focus(s)">
            <ChargerIcon :available="s.available > 0" :size="28" />
            <span class="flex-grow-1 min-w-0">
              <span class="d-block fw-semibold text-truncate">{{ s.statNm }}</span>
              <span class="d-block small text-secondary text-truncate">{{ s.addr }}</span>
            </span>
            <span class="small flex-shrink-0 text-end">
              <span class="d-block fw-semibold" :class="s.available > 0 ? 'text-success' : 'text-secondary'">{{ s.available }}/{{ s.total }}</span>
              <span class="d-block text-secondary">충전 가능</span>
            </span>
          </button>
        </div>
      </div>
    </aside>

    <div class="app-map">
      <div class="map-top">
        <button v-if="searchHereVisible" type="button" class="map-float-btn" @click="searchMapCenter">
          <span aria-hidden="true">↻</span> 이 지도에서 다시 찾기
        </button>
      </div>
      <div id="map" ref="mapEl">
        <div v-if="mapError" class="h-100 d-flex align-items-center justify-content-center bg-body-tertiary text-center p-3">
          <p class="text-danger mb-0">{{ mapError }}</p>
        </div>
      </div>
      <ul class="map-legend-float map-legend list-unstyled small" aria-label="지도 표시 설명">
        <li><ChargerIcon :available="true" :size="18" /><span>충전 가능한 충전기가 있는 곳</span></li>
        <li><ChargerIcon :available="false" :size="18" /><span>모두 사용 중·점검 중</span></li>
        <li><span class="legend-cluster" style="background: rgba(46, 125, 50, 0.88)" aria-hidden="true">12</span><span>가까운 충전소 묶음 (누르면 확대)</span></li>
      </ul>
    </div>

    <!-- 충전소 카드: 카카오 오버레이 안으로 옮겨서 보여 줌 -->
    <div hidden>
      <div :ref="card.hostRef" class="map-info-anchor" @wheel.stop @mousedown.stop @touchstart.stop>
        <ChargerCard v-if="card.station.value" :station="card.station.value" :small="card.small.value" @close="card.close" />
      </div>
    </div>
  </main>
</template>
