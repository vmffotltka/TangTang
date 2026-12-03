<script setup>
/* global kakao */
/**
 * 핫플 자랑하기 (F105)
 * 사진 + 이름 + 다녀온 날짜 + 장소유형 + 소개 + 위치를 서버에 저장 (로그인 필요). 사진은 서버 폴더에, 나머지는 DB 에.
 * 위치 정하기: 사진 EXIF GPS → 없으면 지도 클릭, 장소 검색(카카오 장소 검색), 주변 관광지 카드의 '핫플 위치로 지정'
 * 지도 표시: 빨간 별 핀(내 핫플 위치) · 번호 핀(장소 검색 결과) · 작은 유형별 핀(주변 관광지) · 동그란 사진(등록된 핫플)
 */
import { computed, onBeforeUnmount, onMounted, reactive, ref, shallowRef } from 'vue'
import { deleteHotplace, fetchHotplaceTypes, fetchHotplaces, registHotplace } from '@/api/hotplaces'
import { dataUrlToBlob, readExif, resizeImage } from '@/utils/photo'
import { toDateString } from '@/utils/format'
import {
  DEFAULT_CENTER, bindMapAppLayout, createMap, fitMapBounds, focusOnMap, isStackedLayout, loadKakaoMap, markProgrammaticMove,
  pinSvg, svgMarkerImage,
} from '@/utils/kakaoMap'
import { createNearbyLayer } from '@/utils/nearbyLayer'
import { useMapCard } from '@/composables/useMapCard'
import { useSearchHere } from '@/composables/useSearchHere'
import { useAuthStore } from '@/stores/auth'
import { useUiStore } from '@/stores/ui'
import PlaceCard from '@/components/attraction/PlaceCard.vue'
import AttractionDetailModal from '@/components/attraction/AttractionDetailModal.vue'
import MapInfoCard from '@/components/map/MapInfoCard.vue'
import TypeIcon from '@/components/attraction/TypeIcon.vue'

const auth = useAuthStore()
const ui = useUiStore()

let map = null
let geocoder = null
let placesService = null
let nearbyLayer = null
let unbindLayout = null

const mapEl = ref(null)
const mapError = ref('')
const searchFormEl = ref(null)
const tab = ref('form')

/* ---------- 등록 폼 ---------- */

const types = ref([])
const today = toDateString()
const form = reactive({ name: '', visitDate: '', type: '', desc: '' })
const photoData = ref(null) // 줄인 사진 (data URL)
const photoInput = ref(null)
const selected = shallowRef(null) // { lat, lng, roadAddr, jibunAddr }
const locationText = ref('지도를 클릭하거나 장소를 검색해 위치를 지정해주세요.')
const addressPending = ref(false)
const submitting = ref(false)
const formError = ref('')

async function onPhotoChange(event) {
  const file = event.target.files[0]
  photoData.value = null
  if (!file) return
  if (!file.type.startsWith('image/')) {
    formError.value = '이미지 파일만 올릴 수 있습니다.'
    event.target.value = ''
    return
  }
  try {
    photoData.value = await resizeImage(file)
    formError.value = ''
  } catch (e) {
    formError.value = e.message
    event.target.value = ''
    return
  }
  // 스마트폰 사진이면 촬영 날짜 · 위치로 미리 채움
  const exif = await readExif(file)
  if (exif.date && !form.visitDate && exif.date <= today) form.visitDate = exif.date
  if (exif.lat && map) {
    selectPosition(exif.lat, exif.lng)
    markProgrammaticMove()
    map.setLevel(4)
  } else if (!selected.value) {
    locationText.value = '사진에 위치 정보가 없어요. 지도를 클릭하거나 장소를 검색해 위치를 지정해주세요.'
  }
}

function resetForm() {
  Object.assign(form, { name: '', visitDate: '', type: '', desc: '' })
  photoData.value = null
  if (photoInput.value) photoInput.value.value = ''
  selected.value = null
  formError.value = ''
  locationText.value = '지도를 클릭하거나 장소를 검색해 위치를 지정해주세요.'
  pickedMarker?.setMap(null)
  setChosenPlace(null)
  infoCard.close()
}

async function submit() {
  formError.value = ''
  if (!auth.isLoggedIn) {
    ui.notify('로그인하면 핫플을 등록할 수 있어요.')
    ui.openAuth('login')
    return
  }
  form.name = form.name.trim()
  form.desc = form.desc.trim()
  if (!photoData.value) return (formError.value = '사진을 선택해주세요.')
  if (!form.name) return (formError.value = '핫플 이름을 입력해주세요.')
  if (!form.visitDate) return (formError.value = '다녀온 날짜를 선택해주세요.')
  if (!form.type) return (formError.value = '장소 유형을 선택해주세요.')
  if (!form.desc) return (formError.value = '소개를 입력해주세요.')
  if (!selected.value) return (formError.value = '지도를 클릭하거나 장소를 검색해 위치를 지정해주세요.')

  const body = new FormData()
  body.append('photo', await dataUrlToBlob(photoData.value), 'photo.jpg')
  Object.entries(form).forEach(([key, value]) => body.append(key, value))
  const { lat, lng, roadAddr, jibunAddr } = selected.value
  Object.entries({ lat, lng, roadAddr, jibunAddr }).forEach(([key, value]) => body.append(key, value))

  submitting.value = true
  try {
    const saved = await registHotplace(body)
    hotplaces.value = [saved, ...hotplaces.value]
    ui.notify('핫플을 등록했습니다.', { type: 'success' })
    resetForm()
    tab.value = 'list' // 등록된 목록에서 바로 확인
    renderSavedOverlays()
    focusHotplace(saved)
  } catch (e) {
    formError.value = e.message
  } finally {
    submitting.value = false
  }
}

/* ---------- 위치 (빨간 별 핀) ---------- */

// 별 아이콘 (Bootstrap Icons star-fill, MIT License)
const STAR_ICON =
  '<path d="M3.612 15.443c-.386.198-.824-.149-.746-.592l.83-4.73L.173 6.765c-.329-.314-.158-.888.283-.95l4.898-.696L7.538.792c.197-.39.73-.39.927 0l2.184 4.327 4.898.696c.441.062.612.636.282.95l-3.522 3.356.83 4.73c.078.443-.36.79-.746.592L8 13.187l-4.389 2.256z"/>'
let pickedMarker = null

const infoCard = useMapCard(() => map) // 정보창 (내 핫플 위치 · 등록된 핫플)
const placeCard = useMapCard(() => map) // 주변 관광지 카드

function selectPosition(lat, lng) {
  const position = new kakao.maps.LatLng(lat, lng)
  const target = { lat, lng, roadAddr: '', jibunAddr: '' }
  selected.value = target
  setChosenPlace(null) // 검색 결과에서 고른 경우 choosePlace 가 다시 표시함
  placeCard.close()
  pickedMarker ??= new kakao.maps.Marker({
    map,
    image: svgMarkerImage(pinSvg('#e53935', STAR_ICON, { width: 40, height: 53 }), 40, 53),
    title: '내 핫플 위치',
    zIndex: 20,
  })
  pickedMarker.setPosition(position)
  pickedMarker.setMap(map)
  map.panTo(position)
  addressPending.value = true
  locationText.value = '주소를 확인하는 중...'

  const isCurrent = () => selected.value === target // 그사이 다른 위치를 골랐는지
  const { Status } = kakao.maps.services
  const done = () => {
    addressPending.value = false
    selected.value = { ...target }
    locationText.value = target.roadAddr || target.jibunAddr || `위도 ${lat.toFixed(5)}, 경도 ${lng.toFixed(5)}`
    infoCard.open({ kind: 'picked', title: form.name.trim() || '선택한 위치', image: photoData.value, ...target })
  }
  geocoder.coord2Address(lng, lat, (result, status) => {
    if (!isCurrent()) return
    if (status === Status.OK && result[0]) {
      target.roadAddr = result[0].road_address?.address_name ?? ''
      target.jibunAddr = result[0].address?.address_name ?? ''
      return done()
    }
    // 백사장, 산, 공원 안처럼 번지가 없는 곳은 법정동 이름까지만
    geocoder.coord2RegionCode(lng, lat, (regions, regionStatus) => {
      if (!isCurrent()) return
      const region = regionStatus === Status.OK && regions.find((r) => r.region_type === 'B')
      if (region) target.jibunAddr = region.address_name
      done()
    })
  })
}

/* ---------- 장소 검색 (카카오 장소 검색: 한 번에 15건, 최대 3페이지 45건) ---------- */

const keyword = ref('')
const places = shallowRef([])
const placeSearch = reactive({ active: false, open: false, loading: false, message: '', hasNext: false, chosen: null, hover: null })
let pagination = null
let placeOverlays = []

const searchPanelShown = computed(() => placeSearch.active && placeSearch.open)

function submitPlaceSearch() {
  const word = keyword.value.trim()
  if (!word || !placesService) return
  clearPlaces()
  Object.assign(placeSearch, { active: true, open: true, loading: true, message: '' })
  if (isStackedLayout()) document.getElementById('search-panel')?.scrollIntoView({ behavior: 'smooth' })
  placesService.keywordSearch(word, onPlaceResults)
}

// 첫 검색과 '결과 더 보기'(pagination.nextPage) 모두 여기로 옴
function onPlaceResults(data, status, page) {
  const { Status } = kakao.maps.services
  placeSearch.loading = false
  if (status !== Status.OK) {
    if (places.value.length === 0) {
      placeSearch.message = status === Status.ZERO_RESULT ? '검색 결과가 없습니다.' : '장소를 검색하지 못했습니다. 잠시 후 다시 시도해주세요.'
    }
    return
  }
  places.value = [...places.value, ...data]
  pagination = page
  placeSearch.hasNext = page.hasNextPage
  renderPlacePins()
}

function loadMorePlaces() {
  placeSearch.loading = true
  pagination?.nextPage()
}

// 검색 결과를 번호 핀으로 지도에 표시하고, 모두 보이도록 지도를 맞춤
function renderPlacePins() {
  placeOverlays.forEach((o) => o.setMap(null))
  if (!map) return
  placeOverlays = places.value.map((place, i) => {
    const pin = document.createElement('button')
    pin.type = 'button'
    pin.className = 'place-num place-pin'
    pin.textContent = String(i + 1)
    pin.title = place.place_name
    pin.setAttribute('aria-label', `${i + 1}번 ${place.place_name}을(를) 핫플 위치로 선택`)
    pin.addEventListener('click', () => choosePlace(i))
    pin.addEventListener('mouseenter', () => (placeSearch.hover = i))
    pin.addEventListener('mouseleave', () => (placeSearch.hover = null))
    const overlay = new kakao.maps.CustomOverlay({ content: pin, position: new kakao.maps.LatLng(Number(place.y), Number(place.x)), yAnchor: 1, zIndex: 3, clickable: true })
    overlay.setMap(map)
    return overlay
  })
  syncPlacePins()
  fitMapBounds(map, placeOverlays.map((o) => o.getPosition()), { padding: [mapTopPadding(), 60, 40, 40] })
}

// 고른 곳 · 마우스를 올린 곳을 핀에도 표시
function syncPlacePins() {
  placeOverlays.forEach((overlay, i) => {
    const pin = overlay.getContent()
    pin.classList.toggle('is-chosen', i === placeSearch.chosen)
    pin.classList.toggle('is-hover', i === placeSearch.hover)
    overlay.setZIndex(i === placeSearch.hover ? 15 : 3)
  })
}

function setHover(index) {
  placeSearch.hover = index
  syncPlacePins()
}

function setChosenPlace(index) {
  placeSearch.chosen = index
  syncPlacePins()
}

// 검색 결과를 핫플 위치로 선택 (검색 결과는 그대로 두어 다른 곳으로 바꿀 수 있음)
function choosePlace(index) {
  const place = places.value[index]
  if (!place) return
  if (!form.name.trim()) form.name = place.place_name
  markProgrammaticMove()
  map.setLevel(Math.min(map.getLevel(), 4))
  selectPosition(Number(place.y), Number(place.x))
  setChosenPlace(index)
  placeSearch.open = false // 위치를 골랐으니 패널을 핫플 등록 폼으로 되돌림 (번호 핀은 그대로)
  tab.value = 'form'
}

function clearPlaces() {
  places.value = []
  pagination = null
  placeOverlays.forEach((o) => o.setMap(null))
  placeOverlays = []
  Object.assign(placeSearch, { active: false, open: false, loading: false, message: '', hasNext: false, chosen: null, hover: null })
}

function clearPlaceSearch() {
  keyword.value = ''
  clearPlaces()
}

const placeCategory = (place) => place.category_name?.split('>').at(-1).trim() ?? ''

// 지도 위쪽 가운데 검색창이 가리는 높이
function mapTopPadding() {
  if (!searchFormEl.value || !mapEl.value || isStackedLayout()) return 40
  return Math.round(searchFormEl.value.getBoundingClientRect().bottom - mapEl.value.getBoundingClientRect().top) + 30
}

/* ---------- 주변 관광지 → 핫플 위치로 지정 ---------- */

// TourAPI 콘텐츠 유형 → 핫플 장소 유형
const HOTPLACE_TYPE_OF_CONTENT = { 12: '관광지', 14: '문화시설', 15: '행사/공연/축제', 28: '레포츠', 32: '숙박', 38: '쇼핑', 39: '음식점' }
const nearbyOn = ref(true)
const nearbyLabel = ref('주변 관광지')
const searchHere = useSearchHere()
const detailModal = ref(null)
const detailTarget = shallowRef(null)

const isPicked = (attraction) => selected.value?.lat === attraction.lat && selected.value?.lng === attraction.lng
const pickAction = (attraction) =>
  attraction && { label: '★ 핫플 위치로 지정', doneLabel: '✓ 핫플 위치로 지정됨', done: isPicked(attraction) }

function pickAttraction(attraction) {
  if (!form.name.trim()) form.name = attraction.title
  if (!form.type) form.type = HOTPLACE_TYPE_OF_CONTENT[attraction.contentTypeId] ?? '기타'
  detailModal.value?.hide()
  tab.value = 'form'
  selectPosition(attraction.lat, attraction.lng)
}

function openNearbyCard(attraction) {
  infoCard.close()
  placeCard.open(attraction)
  focusOnMap(map, new kakao.maps.LatLng(attraction.lat, attraction.lng))
}

function openDetail(attraction) {
  detailTarget.value = attraction
  detailModal.value.open(attraction)
}

function toggleNearby() {
  nearbyOn.value = !nearbyOn.value
  searchHere.setEnabled(nearbyOn.value)
  nearbyLayer?.setVisible(nearbyOn.value)
  if (!nearbyOn.value) placeCard.close()
}

function loadNearby() {
  searchHere.hide()
  nearbyLayer?.load().catch(() => {})
}

/* ---------- 등록된 핫플 ---------- */

const hotplaces = ref([])
let savedOverlays = []
const sortedHotplaces = computed(() => [...hotplaces.value].sort((a, b) => String(b.createdAt).localeCompare(String(a.createdAt))))
const canDelete = (h) => auth.isLoggedIn && (h.writer === auth.user.id || auth.isAdmin)

// 등록된 핫플을 지도에 동그란 사진으로
function renderSavedOverlays() {
  savedOverlays.forEach((o) => o.setMap(null))
  if (!map) return
  savedOverlays = hotplaces.value.map((h) => {
    const thumb = document.createElement('button')
    thumb.type = 'button'
    thumb.className = 'hotplace-thumb'
    thumb.setAttribute('aria-label', `${h.name} 정보 보기`)
    const img = document.createElement('img')
    img.src = h.image
    img.alt = ''
    thumb.append(img)
    thumb.addEventListener('click', () => focusHotplace(h))
    const overlay = new kakao.maps.CustomOverlay({ content: thumb, position: new kakao.maps.LatLng(h.lat, h.lng), zIndex: 2, clickable: true })
    overlay.setMap(map)
    return overlay
  })
}

function focusHotplace(h) {
  if (!map) return
  placeCard.close()
  map.panTo(new kakao.maps.LatLng(h.lat, h.lng))
  infoCard.open({ kind: 'saved', title: h.name, image: h.image, roadAddr: h.roadAddr, jibunAddr: h.jibunAddr, extra: `${h.type} · ${h.visitDate}`, lat: h.lat, lng: h.lng })
  if (isStackedLayout()) mapEl.value?.scrollIntoView({ behavior: 'smooth', block: 'center' })
}

async function removeHotplace(h) {
  if (!confirm('이 핫플을 삭제할까요?')) return
  try {
    await deleteHotplace(h.id)
  } catch (e) {
    ui.notify(e.message, { type: 'danger' })
    return
  }
  hotplaces.value = hotplaces.value.filter((x) => x.id !== h.id)
  infoCard.close()
  renderSavedOverlays()
}

/* ---------- 시작 ---------- */

onMounted(async () => {
  unbindLayout = bindMapAppLayout(() => map)
  const loaded = Promise.all([
    fetchHotplaceTypes().then((list) => (types.value = list)),
    fetchHotplaces().then((list) => (hotplaces.value = list)),
  ]).catch((e) => ui.notify(e.message, { type: 'danger' }))
  try {
    await loadKakaoMap()
    map = createMap(mapEl.value, { ...DEFAULT_CENTER, level: 5 }) // 지역별 관광지와 같은 축척 (주변 관광지 핀이 묶이지 않고 보임)
    geocoder = new kakao.maps.services.Geocoder()
    placesService = new kakao.maps.services.Places()
    searchHere.bind(map)
    // 첫 화면: 지도 주변 관광지 (작은 핀). 눌러서 바로 핫플 위치로 고를 수 있음
    nearbyLayer = createNearbyLayer({
      map,
      onSelect: openNearbyCard,
      onStatus: (status) => {
        nearbyLabel.value = status === 'far' ? '주변 관광지 (지도를 확대하면 보여요)' : '주변 관광지'
        if (status === 'loaded') searchHere.markSearched()
      },
    })
    nearbyLayer.setVisible(true)
    kakao.maps.event.addListener(map, 'click', (e) => selectPosition(e.latLng.getLat(), e.latLng.getLng()))
  } catch (e) {
    mapError.value = e.message
  }
  await loaded
  renderSavedOverlays()
})

onBeforeUnmount(() => {
  unbindLayout?.()
  infoCard.close()
  placeCard.close()
  nearbyLayer?.destroy()
  placeOverlays.forEach((o) => o.setMap(null))
  savedOverlays.forEach((o) => o.setMap(null))
  searchHere.unbind()
  map = null
})
</script>

<template>
  <!-- 지도 앱 레이아웃: 왼쪽 패널(핫플 등록 / 등록된 핫플) + 오른쪽 지도(장소 검색이 지도 위에 떠 있음) -->
  <main class="map-app map-app-2col">
    <aside class="app-panel" :class="{ 'is-searching': searchPanelShown }" aria-labelledby="page-title">
      <div class="app-panel-head">
        <h2 id="page-title" class="app-title">나만의 핫플 자랑하기</h2>
        <p class="app-desc mb-0">사진과 함께 나만 아는 장소를 지도에 남겨보세요.</p>
      </div>

      <!-- 장소 검색 결과: 검색하면 이 패널의 나머지 내용 대신 보임 -->
      <section v-show="searchPanelShown" id="search-panel" class="search-panel" aria-label="검색 결과">
        <div class="search-panel-head">
          <button type="button" class="btn btn-link btn-sm px-0" @click="placeSearch.open = false">← 핫플 등록</button>
          <span class="search-panel-count" role="status" aria-live="polite">
            {{ placeSearch.loading && places.length === 0 ? '검색 중...' : `검색 결과 ${places.length}건${placeSearch.hasNext ? ' +' : ''}` }}
          </span>
          <button type="button" class="btn btn-link btn-sm px-0" @click="clearPlaceSearch">검색 지우기</button>
        </div>
        <ul class="list-group list-group-flush map-search-list">
          <li v-if="placeSearch.loading && places.length === 0" class="list-group-item small text-secondary">검색 중...</li>
          <li v-else-if="placeSearch.message" class="list-group-item small text-secondary">{{ placeSearch.message }}</li>
          <li v-for="(p, i) in places" :key="p.id" class="list-group-item list-group-item-action small place-item"
            :class="{ 'is-selected': i === placeSearch.chosen, 'is-hover': i === placeSearch.hover }" role="button" tabindex="0"
            @click="choosePlace(i)" @keydown.enter="choosePlace(i)" @mouseenter="setHover(i)" @mouseleave="setHover(null)">
            <span class="place-num place-num-sm" aria-hidden="true">{{ i + 1 }}</span>
            <span class="min-w-0 flex-grow-1">
              <span class="d-flex justify-content-between gap-2">
                <strong class="text-truncate">{{ p.place_name }}</strong>
                <span v-if="placeCategory(p)" class="text-secondary flex-shrink-0">{{ placeCategory(p) }}</span>
              </span>
              <span class="text-secondary d-block text-truncate">{{ p.road_address_name || p.address_name }}</span>
            </span>
          </li>
          <li v-if="placeSearch.hasNext" class="list-group-item text-center p-1">
            <button type="button" class="btn btn-link btn-sm" :disabled="placeSearch.loading" @click="loadMorePlaces">
              {{ placeSearch.loading ? '불러오는 중...' : '결과 더 보기' }}
            </button>
          </li>
        </ul>
      </section>

      <ul class="nav nav-tabs app-tabs" role="tablist">
        <li class="nav-item" role="presentation">
          <button id="tab-form" class="nav-link" :class="{ active: tab === 'form' }" type="button" role="tab" aria-controls="pane-form"
            :aria-selected="tab === 'form'" @click="tab = 'form'">핫플 등록</button>
        </li>
        <li class="nav-item" role="presentation">
          <button id="tab-list" class="nav-link" :class="{ active: tab === 'list' }" type="button" role="tab" aria-controls="pane-list"
            :aria-selected="tab === 'list'" @click="tab = 'list'">
            등록된 핫플 <span class="badge rounded-pill text-bg-light border">{{ hotplaces.length }}</span>
          </button>
        </li>
      </ul>

      <div class="tab-content app-panel-body">
        <div v-show="tab === 'form'" id="pane-form" class="tab-pane fade show active app-panel-pad" role="tabpanel" aria-labelledby="tab-form" tabindex="0">
          <p v-if="!auth.isLoggedIn" class="et-notice">
            <svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="9" /><path d="M12 8h.01M11 12h1v4h1" /></svg>
            핫플은 로그인한 뒤 등록할 수 있어요. 등록된 핫플은 누구나 볼 수 있어요.
          </p>
          <form class="et-form" novalidate @submit.prevent="submit" @reset.prevent="resetForm">
            <section class="et-section">
              <div class="et-section-head"><span class="et-step">1</span><h3>사진</h3></div>
              <label class="et-dropzone" for="photo">
                <input id="photo" ref="photoInput" type="file" accept="image/*" required @change="onPhotoChange" />
                <span class="et-dropzone-empty">
                  <span class="et-dropzone-icon" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M4 8h3l2-3h6l2 3h3v11H4V8z" /><circle cx="12" cy="13" r="3.5" /></svg></span>
                  <strong>사진을 끌어다 놓거나 눌러서 고르세요</strong>
                  <small>스마트폰으로 찍은 사진이면 위치와 날짜가 자동으로 채워져요</small>
                </span>
                <img id="photo-preview" :hidden="!photoData" :src="photoData || undefined" alt="선택한 사진 미리보기" />
                <span class="et-dropzone-change" aria-hidden="true">사진 바꾸기</span>
              </label>
            </section>
            <section class="et-section">
              <div class="et-section-head"><span class="et-step">2</span><h3>어떤 곳인가요?</h3></div>
              <div class="mb-3">
                <label for="hp-name" class="form-label">핫플 이름</label>
                <input id="hp-name" v-model="form.name" type="text" class="form-control" maxlength="50" placeholder="예: 골목 끝 작은 카페" required />
              </div>
              <div class="row g-2 mb-3">
                <div class="col-6">
                  <label for="hp-date" class="form-label">다녀온 날짜</label>
                  <input id="hp-date" v-model="form.visitDate" type="date" class="form-control" :max="today" required />
                </div>
                <div class="col-6">
                  <label for="hp-type" class="form-label">장소 유형</label>
                  <select id="hp-type" v-model="form.type" class="form-select" required>
                    <option value="">선택</option>
                    <option v-for="t in types" :key="t" :value="t">{{ t }}</option>
                  </select>
                </div>
              </div>
              <label for="hp-desc" class="form-label">소개</label>
              <textarea id="hp-desc" v-model="form.desc" class="form-control" rows="4" maxlength="500" placeholder="어떤 점이 좋았는지 들려주세요." required></textarea>
            </section>
            <section class="et-section">
              <div class="et-section-head"><span class="et-step">3</span><h3>위치</h3><small>지도를 클릭하거나 위쪽에서 검색</small></div>
              <p class="et-location" :class="{ 'is-set': selected && !addressPending }" aria-live="polite">{{ locationText }}</p>
            </section>
            <p v-if="formError" class="text-danger small mb-2" role="alert">{{ formError }}</p>
            <div class="et-actions">
              <button type="reset" class="btn-ghost">초기화</button>
              <button type="submit" class="btn btn-primary" :disabled="submitting">{{ submitting ? '등록 중...' : '핫플 등록하기' }}</button>
            </div>
          </form>
        </div>

        <div v-show="tab === 'list'" id="pane-list" class="tab-pane fade show active" role="tabpanel" aria-labelledby="tab-list" tabindex="0">
          <h3 class="visually-hidden">등록된 핫플</h3>
          <div v-if="hotplaces.length === 0" class="et-empty m-3">
            <span class="et-empty-icon" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M4 8h3l2-3h6l2 3h3v11H4V8z" /><circle cx="12" cy="13" r="3.5" /></svg></span>
            <strong>아직 등록된 핫플이 없어요</strong>첫 번째 핫플을 자랑해 보세요!
          </div>
          <article v-for="h in sortedHotplaces" :key="h.id" class="hotplace-item">
            <button type="button" class="hotplace-item-img p-0 border-0 bg-transparent" :aria-label="`${h.name} 지도에서 보기`" @click="focusHotplace(h)">
              <img :src="h.image" alt="" />
            </button>
            <div class="min-w-0 flex-grow-1 d-flex flex-column">
              <div class="d-flex justify-content-between align-items-start gap-2">
                <h4 class="h6 fw-bold mb-0 text-truncate">{{ h.name }}</h4>
                <span class="badge text-bg-light border flex-shrink-0">{{ h.type }}</span>
              </div>
              <p class="small text-secondary mb-1 text-truncate">{{ h.visitDate }} · {{ h.writerName }} · {{ h.roadAddr || h.jibunAddr || '주소 정보 없음' }}</p>
              <p class="small mb-1 hotplace-desc">{{ h.desc }}</p>
              <div class="d-flex gap-2 justify-content-end mt-auto">
                <button type="button" class="btn btn-sm btn-outline-primary py-0" @click="focusHotplace(h)">지도에서 보기</button>
                <button v-if="canDelete(h)" type="button" class="btn btn-sm btn-outline-danger py-0" @click="removeHotplace(h)">삭제</button>
              </div>
            </div>
          </article>
        </div>
      </div>
    </aside>

    <div class="app-map">
      <div class="map-top">
        <section class="map-search" aria-label="장소 검색">
          <form ref="searchFormEl" class="map-search-form" role="search" @submit.prevent="submitPlaceSearch">
            <svg class="map-search-icon" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path d="M11.742 10.344a6.5 6.5 0 1 0-1.397 1.398h-.001q.044.06.098.115l3.85 3.85a1 1 0 0 0 1.415-1.414l-3.85-3.85a1 1 0 0 0-.115-.1zM12 6.5a5.5 5.5 0 1 1-11 0 5.5 5.5 0 0 1 11 0" /></svg>
            <input v-model="keyword" type="search" class="form-control" placeholder="핫플 위치 찾기 (가게·장소 이름)" aria-label="장소 검색" autocomplete="off" required
              @search="!keyword && clearPlaceSearch()" />
            <button type="submit" class="btn btn-primary btn-sm">찾기</button>
          </form>
        </section>
        <button v-if="placeSearch.active && !placeSearch.open" type="button" class="map-results-btn" aria-controls="search-panel" @click="placeSearch.open = true">
          검색 결과 {{ places.length }}건 보기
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
        <li>
          <svg width="17" height="23" viewBox="0 0 36 48" aria-hidden="true">
            <path fill="#e53935" stroke="#fff" stroke-width="2" d="M18 2.5C9.9 2.5 3.5 8.9 3.5 16.9c0 10.4 12.6 24.8 13.4 25.7a1.5 1.5 0 0 0 2.2 0c.8-.9 13.4-15.3 13.4-25.7C32.5 8.9 26.1 2.5 18 2.5z" />
            <g transform="translate(11 9.6) scale(0.875)" fill="#fff" v-html="STAR_ICON"></g>
          </svg>
          <span>내 핫플 위치 (지도 클릭)</span>
        </li>
        <li><span class="place-num place-num-sm" aria-hidden="true">1</span><span>검색 결과</span></li>
        <li v-if="nearbyOn">
          <span class="legend-icons legend-small" aria-hidden="true"><TypeIcon v-for="id in ['12', '39']" :key="id" :type-id="id" :size="12" :show-title="false" /></span>
          <span>{{ nearbyLabel }}</span>
        </li>
        <li><span class="legend-thumb" aria-hidden="true"></span><span>등록된 핫플</span></li>
      </ul>
    </div>

    <!-- 지도 위 카드들: 카카오 오버레이 안으로 옮겨서 보여 줌 -->
    <div hidden>
      <div :ref="infoCard.hostRef" class="map-info-anchor" @wheel.stop @mousedown.stop @touchstart.stop>
        <MapInfoCard v-if="infoCard.item.value" v-bind="infoCard.item.value" :raised="infoCard.item.value.kind === 'picked'" @close="infoCard.close" />
      </div>
      <div :ref="placeCard.hostRef" class="map-info-anchor" @wheel.stop @mousedown.stop @touchstart.stop>
        <PlaceCard v-if="placeCard.item.value" :attraction="placeCard.item.value" :action="pickAction(placeCard.item.value)"
          @close="placeCard.close" @detail="openDetail(placeCard.item.value)" @action="pickAttraction(placeCard.item.value)" />
      </div>
    </div>

    <AttractionDetailModal ref="detailModal" :action="pickAction(detailTarget)" @action="pickAttraction(detailTarget)" />
  </main>
</template>
