<script setup>
/* global kakao */
/**
 * 핫플 자랑하기 (F105)
 * 둘러보기: 화면 전체가 '모두의 핫플 지도' - 동그란 사진 핀, 아래쪽 폴라로이드 줄, 유형(이모지)으로 거르기
 * 자랑하기: 월드컵처럼 한 화면에 한 질문 - ① 사진 한 장 → ② 여기 맞나요? (지도) → ③ 이름 · 한 줄 자랑 · 유형 → 🎉 지도에 꽂기
 *
 * - 사진은 서버 폴더에, 나머지는 DB 에 (로그인 필요). 사진 EXIF 에 위치 · 날짜가 있으면 미리 채움
 * - 위치 정하기: 지도 누르기, 장소 이름 검색(카카오 장소 검색), 주변 관광지 핀 → '여기가 내 핫플'
 */
import { computed, nextTick, onBeforeUnmount, onMounted, reactive, ref, shallowRef, watch } from 'vue'
import { deleteHotplace, fetchHotplaceTypes, fetchHotplaces, registHotplace } from '@/api/hotplaces'
import { dataUrlToBlob, readExif, resizeImage } from '@/utils/photo'
import { toDateString } from '@/utils/format'
import { DEFAULT_CENTER, bindMapAppLayout, createMap, fitMapBounds, focusOnMap, isStackedLayout, loadKakaoMap, markProgrammaticMove } from '@/utils/kakaoMap'
import { createNearbyLayer } from '@/utils/nearbyLayer'
import { useMapCard } from '@/composables/useMapCard'
import { useAuthStore } from '@/stores/auth'
import { useUiStore } from '@/stores/ui'
import PlaceCard from '@/components/attraction/PlaceCard.vue'
import AttractionDetailModal from '@/components/attraction/AttractionDetailModal.vue'
import '@/assets/css/hotplace.css'

const TYPE_EMOJI = { 관광지: '🏞️', 문화시설: '🎨', '행사/공연/축제': '🎉', 레포츠: '🏄', 숙박: '🛏️', 쇼핑: '🛍️', 음식점: '🍜', 기타: '✨' }
const emojiOf = (type) => TYPE_EMOJI[type] ?? '📍'
const STEPS = ['photo', 'place', 'about']
// TourAPI 콘텐츠 유형 → 핫플 장소 유형
const HOTPLACE_TYPE_OF_CONTENT = { 12: '관광지', 14: '문화시설', 15: '행사/공연/축제', 28: '레포츠', 32: '숙박', 38: '쇼핑', 39: '음식점' }

const auth = useAuthStore()
const ui = useUiStore()

let map = null
let geocoder = null
let placesService = null
let nearbyLayer = null
let unbindLayout = null

const mapEl = ref(null)
const mapError = ref('')
const stripEl = ref(null)

/* ---------- 등록된 핫플 (둘러보기) ---------- */

const types = ref([])
const hotplaces = ref([])
const filterType = ref('') // '' = 전체
const focusedId = ref(null)
const newId = ref(null) // 방금 꽂은 핫플 (핀이 떨어지는 효과)
let pinOverlays = new Map() // id → CustomOverlay

const sortedHotplaces = computed(() => [...hotplaces.value].sort((a, b) => String(b.createdAt).localeCompare(String(a.createdAt))))
const shownHotplaces = computed(() => sortedHotplaces.value.filter((h) => !filterType.value || h.type === filterType.value))
const writerCount = computed(() => new Set(hotplaces.value.map((h) => h.writer)).size)
const usedTypes = computed(() => types.value.filter((t) => hotplaces.value.some((h) => h.type === t)))
const canDelete = (h) => auth.isLoggedIn && (h.writer === auth.user.id || auth.isAdmin)
const tilt = (h) => `${((h.id * 37) % 5) - 2}deg` // 폴라로이드마다 살짝 다르게 기울임

// 등록된 핫플을 지도에 동그란 사진 핀으로 (유형으로 거르면 그 유형만). drop: 핀이 차례로 떨어지는 효과
function renderPins({ drop = false } = {}) {
  pinOverlays.forEach((o) => o.setMap(null))
  pinOverlays = new Map()
  if (!map || step.value) return
  shownHotplaces.value.forEach((h, i) => {
    const pin = document.createElement('button')
    pin.type = 'button'
    pin.className = `hp-pin${drop ? ' is-drop' : ''}${h.id === focusedId.value ? ' is-focused' : ''}${h.id === newId.value ? ' is-new' : ''}`
    pin.style.setProperty('--i', String(Math.min(i, 20)))
    pin.setAttribute('aria-label', `${h.name} 보기`)
    const img = document.createElement('img')
    img.src = h.image
    img.alt = ''
    const badge = document.createElement('span')
    badge.className = 'hp-pin-badge'
    badge.textContent = emojiOf(h.type)
    pin.append(img, badge)
    pin.addEventListener('click', () => focusHotplace(h, { scroll: true }))
    const overlay = new kakao.maps.CustomOverlay({
      map, content: pin, position: new kakao.maps.LatLng(h.lat, h.lng), yAnchor: 1, zIndex: h.id === focusedId.value ? 6 : 2, clickable: true,
    })
    pinOverlays.set(h.id, overlay)
  })
}

// 고른 핫플만 크게 (핀을 다시 그리지 않음)
function syncFocus() {
  pinOverlays.forEach((overlay, id) => {
    overlay.getContent().classList.toggle('is-focused', id === focusedId.value)
    overlay.setZIndex(id === focusedId.value ? 6 : 2)
  })
}

function fitHotplaces() {
  const list = shownHotplaces.value
  if (!map || list.length === 0) return
  const stacked = isStackedLayout()
  fitMapBounds(map, list.map((h) => new kakao.maps.LatLng(h.lat, h.lng)), { padding: stacked ? [150, 40, 240, 40] : [80, 80, 260, 440] })
}

const hotplaceCard = useMapCard(() => map) // 지도 위 폴라로이드

function focusHotplace(h, { scroll = false } = {}) {
  if (!map) return
  placeCard.close()
  focusedId.value = h.id
  syncFocus()
  focusOnMap(map, new kakao.maps.LatLng(h.lat, h.lng), { maxLevel: 6 })
  hotplaceCard.open(h)
  if (scroll) nextTick(() => stripEl.value?.querySelector(`[data-id="${h.id}"]`)?.scrollIntoView({ behavior: 'smooth', inline: 'center', block: 'nearest' }))
}

function closeHotplaceCard() {
  hotplaceCard.close()
  focusedId.value = null
  syncFocus()
}

watch(filterType, () => {
  closeHotplaceCard()
  renderPins({ drop: true })
  fitHotplaces()
})

async function removeHotplace(h) {
  if (!confirm('이 핫플을 삭제할까요?')) return
  try {
    await deleteHotplace(h.id)
  } catch (e) {
    ui.notify(e.message, { type: 'danger' })
    return
  }
  hotplaces.value = hotplaces.value.filter((x) => x.id !== h.id)
  closeHotplaceCard()
}

/* ---------- 자랑하기 (한 화면에 한 질문) ---------- */

const step = ref(null) // null(둘러보기) | photo | place | about | done
const stepIndex = computed(() => STEPS.indexOf(step.value))
const today = toDateString()
const form = reactive({ name: '', visitDate: today, type: '', desc: '' })
const photoData = ref(null) // 줄인 사진 (data URL)
const photoNote = ref('')
const photoBusy = ref(false)
const selected = shallowRef(null) // { lat, lng, roadAddr, jibunAddr }
const fromPhoto = ref(false) // 위치를 사진에서 찾았는지
const addressPending = ref(false)
const submitting = ref(false)
const formError = ref('')
const nameEl = ref(null)
let photoTimer = null

const addressText = computed(() => {
  const s = selected.value
  if (!s) return ''
  if (addressPending.value) return '주소를 확인하는 중...'
  return s.roadAddr || s.jibunAddr || `위도 ${s.lat.toFixed(5)}, 경도 ${s.lng.toFixed(5)}`
})

function startFlow() {
  if (!auth.isLoggedIn) {
    ui.notify('로그인하면 핫플을 자랑할 수 있어요.')
    ui.openAuth('login')
    return
  }
  resetFlow()
  step.value = 'photo'
}

function resetFlow() {
  clearTimeout(photoTimer)
  Object.assign(form, { name: '', visitDate: today, type: '', desc: '' })
  photoData.value = null
  photoNote.value = ''
  selected.value = null
  fromPhoto.value = false
  formError.value = ''
  clearPicked()
  clearPlaceSearch()
  placeCard.close()
}

function closeFlow() {
  resetFlow()
  step.value = null
}

function goBack() {
  formError.value = ''
  step.value = STEPS[stepIndex.value - 1] ?? null
  if (!step.value) resetFlow()
}

// 단계가 바뀔 때 지도 모습: 위치 고르기에서만 주변 관광지 · 내 사진 핀, 둘러보기에서는 등록된 핫플
watch(step, (now, was) => {
  nearbyLayer?.setVisible(now === 'place')
  if (now !== 'place') placeCard.close()
  if (now && !was) closeHotplaceCard()
  renderPins()
  if (now === 'place') {
    nextTick(() => {
      if (selected.value) return showPicked({ pan: true })
      // 아직 위치가 없으면 주변 관광지 핀이 보일 만큼 확대
      markProgrammaticMove()
      map?.setLevel(Math.min(map.getLevel(), 6))
    })
  }
  if (now === 'about') nextTick(() => nameEl.value?.focus())
})

// ① 사진: 고르면 줄이고, 사진 속 날짜 · 위치로 미리 채운 뒤 다음 질문으로
async function onPhotoChange(event) {
  const file = event.target.files[0]
  event.target.value = '' // 같은 사진을 다시 골라도 change 가 오도록
  if (!file) return
  if (!file.type.startsWith('image/')) {
    photoNote.value = '이미지 파일만 올릴 수 있어요.'
    return
  }
  photoBusy.value = true
  try {
    photoData.value = await resizeImage(file)
  } catch (e) {
    photoNote.value = e.message
    return
  } finally {
    photoBusy.value = false
  }
  const exif = await readExif(file)
  if (exif.date && exif.date <= today) form.visitDate = exif.date
  if (exif.lat && map) {
    fromPhoto.value = true
    markProgrammaticMove()
    map.setLevel(4)
    selectPosition(exif.lat, exif.lng)
    photoNote.value = '📍 사진에서 찍은 곳을 찾았어요!'
  } else {
    photoNote.value = exif.date ? `📅 ${exif.date}에 찍은 사진이네요` : '멋진 사진이에요!'
  }
  clearTimeout(photoTimer)
  photoTimer = setTimeout(() => step.value === 'photo' && (step.value = 'place'), 1100)
}

/* ---------- ② 위치: 내 사진이 핀이 됨 ---------- */

let pickedOverlay = null

function showPicked({ pan = false } = {}) {
  const s = selected.value
  if (!map || !s) return
  const position = new kakao.maps.LatLng(s.lat, s.lng)
  if (!pickedOverlay) {
    const pin = document.createElement('div')
    pin.className = 'hp-pin hp-pin-picked'
    pin.innerHTML = '<span class="hp-pin-ring"></span><img alt="">'
    pickedOverlay = new kakao.maps.CustomOverlay({ content: pin, position, yAnchor: 1, zIndex: 20 })
  }
  pickedOverlay.getContent().querySelector('img').src = photoData.value ?? ''
  pickedOverlay.setPosition(position)
  pickedOverlay.setMap(map)
  if (pan) panToVisible(position)
}

function clearPicked() {
  pickedOverlay?.setMap(null)
}

// 아래(좁은 화면) · 왼쪽(넓은 화면) 질문 카드에 가리지 않는 곳으로
function panToVisible(position) {
  markProgrammaticMove()
  const projection = map.getProjection()
  const point = projection.pointFromCoords(position)
  const [dx, dy] = isStackedLayout() ? [0, Math.min(170, map.getNode().offsetHeight * 0.22)] : [-200, 0]
  map.panTo(projection.coordsFromPoint(new kakao.maps.Point(point.x + dx, point.y + dy)))
}

function selectPosition(lat, lng) {
  const target = { lat, lng, roadAddr: '', jibunAddr: '' }
  selected.value = target
  placeCard.close()
  showPicked({ pan: true })
  addressPending.value = true

  const isCurrent = () => selected.value === target // 그사이 다른 위치를 골랐는지
  const { Status } = kakao.maps.services
  const done = () => {
    addressPending.value = false
    selected.value = { ...target }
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

function onMapClick(e) {
  if (step.value === 'place') {
    fromPhoto.value = false
    selectPosition(e.latLng.getLat(), e.latLng.getLng())
  } else if (!step.value) {
    closeHotplaceCard()
  }
}

/* 장소 이름 검색 (카카오 장소 검색: 한 번에 15건, 최대 3페이지) */

const keyword = ref('')
const places = shallowRef([])
const placeSearch = reactive({ active: false, loading: false, message: '', hasNext: false, chosen: null })
let pagination = null
let placeOverlays = []

function submitPlaceSearch() {
  const word = keyword.value.trim()
  if (!word || !placesService) return
  clearPlaces()
  Object.assign(placeSearch, { active: true, loading: true, message: '' })
  placesService.keywordSearch(word, onPlaceResults)
}

function onPlaceResults(data, status, page) {
  const { Status } = kakao.maps.services
  placeSearch.loading = false
  if (status !== Status.OK) {
    if (places.value.length === 0) {
      placeSearch.message = status === Status.ZERO_RESULT ? '검색 결과가 없어요. 지도를 직접 눌러도 돼요.' : '장소를 찾지 못했어요. 잠시 후 다시 해 주세요.'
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

function renderPlacePins() {
  placeOverlays.forEach((o) => o.setMap(null))
  if (!map) return
  placeOverlays = places.value.map((place, i) => {
    const pin = document.createElement('button')
    pin.type = 'button'
    pin.className = 'place-num place-pin'
    pin.textContent = String(i + 1)
    pin.title = place.place_name
    pin.setAttribute('aria-label', `${i + 1}번 ${place.place_name}을(를) 핫플 위치로`)
    pin.addEventListener('click', () => choosePlace(i))
    return new kakao.maps.CustomOverlay({ map, content: pin, position: new kakao.maps.LatLng(Number(place.y), Number(place.x)), yAnchor: 1, zIndex: 3, clickable: true })
  })
  const stacked = isStackedLayout()
  fitMapBounds(map, placeOverlays.map((o) => o.getPosition()), { padding: stacked ? [40, 40, 380, 40] : [60, 60, 60, 480] })
}

function choosePlace(index) {
  const place = places.value[index]
  if (!place) return
  if (!form.name.trim()) form.name = place.place_name
  placeSearch.chosen = index
  placeOverlays.forEach((o, i) => o.getContent().classList.toggle('is-chosen', i === index))
  fromPhoto.value = false
  markProgrammaticMove()
  map.setLevel(Math.min(map.getLevel(), 4))
  selectPosition(Number(place.y), Number(place.x))
}

function clearPlaces() {
  places.value = []
  pagination = null
  placeOverlays.forEach((o) => o.setMap(null))
  placeOverlays = []
  Object.assign(placeSearch, { active: false, loading: false, message: '', hasNext: false, chosen: null })
}

function clearPlaceSearch() {
  keyword.value = ''
  clearPlaces()
}

const placeCategory = (place) => place.category_name?.split('>').at(-1).trim() ?? ''

/* 주변 관광지 핀 → 여기가 내 핫플 */

const placeCard = useMapCard(() => map)
const detailModal = ref(null)
const detailTarget = shallowRef(null)
const isPicked = (a) => selected.value?.lat === a.lat && selected.value?.lng === a.lng
const pickAction = (a) => a && { label: '📍 여기가 내 핫플', doneLabel: '✓ 내 핫플 위치', done: isPicked(a) }

function pickAttraction(attraction) {
  if (!form.name.trim()) form.name = attraction.title
  if (!form.type) form.type = HOTPLACE_TYPE_OF_CONTENT[attraction.contentTypeId] ?? '기타'
  detailModal.value?.hide()
  fromPhoto.value = false
  selectPosition(attraction.lat, attraction.lng)
}

function openNearbyCard(attraction) {
  placeCard.open(attraction)
  focusOnMap(map, new kakao.maps.LatLng(attraction.lat, attraction.lng))
}

function openDetail(attraction) {
  detailTarget.value = attraction
  detailModal.value.open(attraction)
}

/* ---------- ③ 이름 · 한 줄 자랑 · 유형 → 🎉 지도에 꽂기 ---------- */

async function submit() {
  formError.value = ''
  form.name = form.name.trim()
  form.desc = form.desc.trim()
  if (!form.name) return (formError.value = '핫플 이름을 알려 주세요.')
  if (!form.desc) return (formError.value = '한 줄 자랑을 남겨 주세요.')
  if (!form.type) return (formError.value = '어떤 곳인지 하나 골라 주세요.')
  if (!form.visitDate) return (formError.value = '다녀온 날짜를 골라 주세요.')
  if (!photoData.value || !selected.value) return (formError.value = '사진과 위치를 다시 확인해 주세요.')

  const body = new FormData()
  body.append('photo', await dataUrlToBlob(photoData.value), 'photo.jpg')
  Object.entries(form).forEach(([key, value]) => body.append(key, value))
  const { lat, lng, roadAddr, jibunAddr } = selected.value
  Object.entries({ lat, lng, roadAddr, jibunAddr }).forEach(([key, value]) => body.append(key, value))

  submitting.value = true
  try {
    const saved = await registHotplace(body)
    hotplaces.value = [saved, ...hotplaces.value]
    celebrate(saved)
  } catch (e) {
    formError.value = e.message
  } finally {
    submitting.value = false
  }
}

// 🎉 등록 완료: 핀이 떨어지고 폴라로이드가 열림
const doneHotplace = shallowRef(null)
let doneTimer = null

function celebrate(saved) {
  resetFlow()
  filterType.value = ''
  step.value = null
  newId.value = saved.id
  doneHotplace.value = saved
  nextTick(() => {
    markProgrammaticMove()
    map.setLevel(Math.min(map.getLevel(), 5))
    focusHotplace(saved, { scroll: true })
  })
  clearTimeout(doneTimer)
  doneTimer = setTimeout(() => {
    doneHotplace.value = null
    newId.value = null
  }, 6000)
}

function anotherOne() {
  doneHotplace.value = null
  startFlow()
}

/* ---------- 시작 ---------- */

function onKeydown(e) {
  if (e.key !== 'Escape' || document.querySelector('.modal.show')) return
  if (step.value) closeFlow()
  else if (hotplaceCard.item.value) closeHotplaceCard()
}

onMounted(async () => {
  unbindLayout = bindMapAppLayout(() => map)
  window.addEventListener('keydown', onKeydown)
  const loaded = Promise.all([
    fetchHotplaceTypes().then((list) => (types.value = list)),
    fetchHotplaces().then((list) => (hotplaces.value = list)),
  ]).catch((e) => ui.notify(e.message, { type: 'danger' }))
  try {
    await loadKakaoMap()
    map = createMap(mapEl.value, { ...DEFAULT_CENTER, level: 8 })
    geocoder = new kakao.maps.services.Geocoder()
    placesService = new kakao.maps.services.Places()
    nearbyLayer = createNearbyLayer({ map, onSelect: openNearbyCard })
    kakao.maps.event.addListener(map, 'click', onMapClick)
  } catch (e) {
    mapError.value = e.message
  }
  await loaded
  renderPins({ drop: true })
  fitHotplaces()
})

watch(hotplaces, () => renderPins())

onBeforeUnmount(() => {
  unbindLayout?.()
  window.removeEventListener('keydown', onKeydown)
  clearTimeout(photoTimer)
  clearTimeout(doneTimer)
  hotplaceCard.close()
  placeCard.close()
  nearbyLayer?.destroy()
  placeOverlays.forEach((o) => o.setMap(null))
  pinOverlays.forEach((o) => o.setMap(null))
  clearPicked()
  map = null
})
</script>

<template>
  <main class="hp" :class="step ? `is-${step}` : 'is-browse'">
    <div id="map" ref="mapEl" class="hp-map">
      <div v-if="mapError" class="h-100 d-flex align-items-center justify-content-center bg-body-tertiary text-center p-3">
        <p class="text-danger mb-0">{{ mapError }}</p>
      </div>
    </div>

    <!-- 둘러보기: 왼쪽 위 소개 + 자랑하기 -->
    <section v-if="!step" class="hp-intro" aria-labelledby="page-title">
      <span class="hp-eyebrow">HOT PLACE MAP</span>
      <h1 id="page-title" class="hp-title">모두의 핫플 지도</h1>
      <p class="hp-desc">다녀온 곳, 사진 한 장이면 지도에 꽂혀요.</p>
      <p class="hp-count"><strong>📍 {{ hotplaces.length }}곳</strong><span>👥 {{ writerCount }}명이 자랑했어요</span></p>
      <button type="button" class="hp-cta" @click="startFlow"><span aria-hidden="true">📸</span> 내 핫플 자랑하기</button>
    </section>

    <!-- 둘러보기: 아래 폴라로이드 줄 -->
    <section v-if="!step" class="hp-strip-wrap" aria-label="등록된 핫플">
      <div v-if="usedTypes.length > 1" class="hp-filters" role="group" aria-label="유형으로 거르기">
        <button type="button" :class="{ 'is-active': !filterType }" :aria-pressed="!filterType" @click="filterType = ''">전체</button>
        <button v-for="t in usedTypes" :key="t" type="button" :class="{ 'is-active': filterType === t }" :aria-pressed="filterType === t"
          @click="filterType = filterType === t ? '' : t">
          {{ emojiOf(t) }} {{ t }}
        </button>
      </div>
      <div ref="stripEl" class="hp-strip">
        <button v-if="hotplaces.length === 0" type="button" class="hp-polaroid hp-polaroid-empty" @click="startFlow">
          <span class="hp-polaroid-photo"><span aria-hidden="true">📸</span></span>
          <strong>첫 핫플을 꽂아 보세요</strong>
          <small>아직 아무도 자랑하지 않았어요</small>
        </button>
        <button v-for="(h, i) in shownHotplaces" :key="h.id" type="button" class="hp-polaroid" :data-id="h.id"
          :class="{ 'is-focused': focusedId === h.id }" :style="{ '--tilt': tilt(h), animationDelay: `${Math.min(i, 12) * 50}ms` }"
          :aria-label="`${h.name} 지도에서 보기`" @click="focusHotplace(h)">
          <span class="hp-polaroid-photo"><img :src="h.image" alt="" loading="lazy" /></span>
          <strong>{{ emojiOf(h.type) }} {{ h.name }}</strong>
          <small>{{ h.desc }}</small>
        </button>
      </div>
    </section>

    <!-- 🎉 방금 꽂은 핫플 -->
    <Transition name="hp-toast">
      <div v-if="doneHotplace && !step" class="hp-done" role="status">
        <span class="hp-confetti" aria-hidden="true"><i v-for="n in 14" :key="n" :style="{ '--n': n }"></i></span>
        <strong>🎉 {{ doneHotplace.name }}, 지도에 꽂혔어요!</strong>
        <button type="button" class="hp-done-more" @click="anotherOne">하나 더 자랑하기</button>
      </div>
    </Transition>

    <!-- 자랑하기: 한 화면에 한 질문 -->
    <section v-if="step" class="hp-flow" :aria-label="`핫플 자랑하기 ${stepIndex + 1}/3`">
      <header class="hp-flow-head">
        <button type="button" class="hp-flow-back" :aria-label="stepIndex === 0 ? '그만두기' : '이전 질문'" @click="goBack">←</button>
        <ol class="hp-progress" aria-hidden="true">
          <li v-for="(s, i) in STEPS" :key="s" :class="{ 'is-done': i < stepIndex, 'is-now': i === stepIndex }"></li>
        </ol>
        <span class="hp-flow-count">{{ stepIndex + 1 }} / 3</span>
        <button type="button" class="btn-close" aria-label="자랑하기 닫기" @click="closeFlow"></button>
      </header>

      <!-- ① 사진 -->
      <div v-if="step === 'photo'" key="photo" class="hp-q">
        <p class="hp-q-kicker">Q1</p>
        <h2 class="hp-q-title">어떤 곳을 자랑할까요?</h2>
        <p class="hp-q-desc">사진 한 장 골라 주세요. 스마트폰 사진이면 찍은 곳을 찾아 드려요.</p>
        <label class="hp-drop" :class="{ 'has-photo': photoData, 'is-busy': photoBusy }">
          <input type="file" accept="image/*" aria-label="사진 고르기" @change="onPhotoChange" />
          <span v-if="photoData" class="hp-drop-preview" :style="{ '--tilt': '-3deg' }"><img :src="photoData" alt="고른 사진" /></span>
          <span v-else class="hp-drop-empty">
            <span class="hp-drop-icon" aria-hidden="true">📸</span>
            <strong>{{ photoBusy ? '사진을 읽는 중...' : '눌러서 사진 고르기' }}</strong>
            <small>또는 여기로 끌어다 놓기</small>
          </span>
        </label>
        <p v-if="photoNote" class="hp-photo-note" role="status">{{ photoNote }}</p>
        <button v-if="photoData" type="button" class="hp-next" @click="step = 'place'">다음 →</button>
      </div>

      <!-- ② 위치 -->
      <div v-else-if="step === 'place'" key="place" class="hp-q hp-q-place">
        <p class="hp-q-kicker">Q2</p>
        <template v-if="selected">
          <h2 class="hp-q-title">여기 맞나요?</h2>
          <p class="hp-q-desc">{{ fromPhoto ? '사진에서 찾은 곳이에요. ' : '' }}아니면 지도를 눌러 옮기거나 이름으로 찾아 주세요.</p>
          <p class="hp-address" aria-live="polite"><span aria-hidden="true">📍</span> {{ addressText }}</p>
        </template>
        <template v-else>
          <h2 class="hp-q-title">핫플이 어디인가요?</h2>
          <p class="hp-q-desc">지도를 누르거나 가게 · 장소 이름으로 찾아 주세요. 주변 관광지 핀을 눌러도 돼요.</p>
        </template>
        <form class="hp-search" role="search" @submit.prevent="submitPlaceSearch">
          <input v-model="keyword" type="search" placeholder="가게 · 장소 이름 (예: 해운대 블루라인파크)" aria-label="장소 이름 검색" autocomplete="off"
            @search="!keyword && clearPlaceSearch()" />
          <button type="submit">찾기</button>
        </form>
        <ul v-if="placeSearch.active" class="hp-results">
          <li v-if="placeSearch.loading && places.length === 0" class="hp-results-note">찾는 중...</li>
          <li v-else-if="placeSearch.message" class="hp-results-note">{{ placeSearch.message }}</li>
          <li v-for="(p, i) in places" :key="p.id">
            <button type="button" :class="{ 'is-chosen': placeSearch.chosen === i }" @click="choosePlace(i)">
              <span class="place-num place-num-sm" aria-hidden="true">{{ i + 1 }}</span>
              <span class="min-w-0">
                <strong>{{ p.place_name }}</strong>
                <small>{{ placeCategory(p) }} · {{ p.road_address_name || p.address_name }}</small>
              </span>
            </button>
          </li>
          <li v-if="placeSearch.hasNext"><button type="button" class="hp-results-more" :disabled="placeSearch.loading" @click="loadMorePlaces">결과 더 보기</button></li>
        </ul>
        <button type="button" class="hp-next" :disabled="!selected || addressPending" @click="step = 'about'">
          {{ selected ? '네, 여기예요 →' : '위치를 골라 주세요' }}
        </button>
      </div>

      <!-- ③ 이름 · 한 줄 자랑 · 유형 -->
      <form v-else-if="step === 'about'" key="about" class="hp-q" novalidate @submit.prevent="submit">
        <p class="hp-q-kicker">Q3</p>
        <div class="hp-about-top">
          <span class="hp-mini-polaroid" aria-hidden="true"><img :src="photoData" alt="" /></span>
          <div class="min-w-0">
            <h2 class="hp-q-title">어떤 곳인지 알려 주세요</h2>
            <p class="hp-q-desc text-truncate">📍 {{ addressText }}</p>
          </div>
        </div>
        <label class="hp-field">
          <span>이름</span>
          <input ref="nameEl" v-model="form.name" type="text" maxlength="50" placeholder="예: 골목 끝 작은 카페" required />
        </label>
        <label class="hp-field">
          <span>한 줄 자랑</span>
          <input v-model="form.desc" type="text" maxlength="200" placeholder="예: 창가 자리에서 보는 노을이 최고예요" required />
        </label>
        <fieldset class="hp-types">
          <legend>어떤 곳인가요?</legend>
          <button v-for="t in types" :key="t" type="button" :class="{ 'is-active': form.type === t }" :aria-pressed="form.type === t" @click="form.type = t">
            <span aria-hidden="true">{{ emojiOf(t) }}</span>{{ t }}
          </button>
        </fieldset>
        <label class="hp-date">
          <span>📅 다녀온 날</span>
          <input v-model="form.visitDate" type="date" :max="today" required />
        </label>
        <p v-if="formError" class="hp-error" role="alert">{{ formError }}</p>
        <button type="submit" class="hp-next hp-submit" :disabled="submitting">{{ submitting ? '꽂는 중...' : '🎉 지도에 꽂기' }}</button>
      </form>
    </section>

    <!-- 지도 위 카드: 카카오 오버레이 안으로 옮겨서 보여 줌 -->
    <div hidden>
      <div :ref="hotplaceCard.hostRef" class="map-info-anchor" @wheel.stop @mousedown.stop @touchstart.stop>
        <article v-if="hotplaceCard.item.value" class="hp-card" :class="{ 'is-new': hotplaceCard.item.value.id === newId }">
          <button type="button" class="btn-close btn-sm hp-card-close" aria-label="닫기" @click="closeHotplaceCard"></button>
          <img class="hp-card-photo" :src="hotplaceCard.item.value.image" :alt="hotplaceCard.item.value.name" />
          <div class="hp-card-body">
            <strong class="hp-card-name">{{ emojiOf(hotplaceCard.item.value.type) }} {{ hotplaceCard.item.value.name }}</strong>
            <p class="hp-card-desc">“{{ hotplaceCard.item.value.desc }}”</p>
            <p class="hp-card-meta">
              {{ hotplaceCard.item.value.writerName }} · {{ hotplaceCard.item.value.visitDate }}<br />
              {{ hotplaceCard.item.value.roadAddr || hotplaceCard.item.value.jibunAddr || '주소 정보 없음' }}
            </p>
            <button v-if="canDelete(hotplaceCard.item.value)" type="button" class="hp-card-delete" @click="removeHotplace(hotplaceCard.item.value)">삭제</button>
          </div>
        </article>
      </div>
      <div :ref="placeCard.hostRef" class="map-info-anchor" @wheel.stop @mousedown.stop @touchstart.stop>
        <PlaceCard v-if="placeCard.item.value" :attraction="placeCard.item.value" :action="pickAction(placeCard.item.value)"
          @close="placeCard.close" @detail="openDetail(placeCard.item.value)" @action="pickAttraction(placeCard.item.value)" />
      </div>
    </div>

    <AttractionDetailModal ref="detailModal" :action="pickAction(detailTarget)" @action="pickAttraction(detailTarget)" />
  </main>
</template>
