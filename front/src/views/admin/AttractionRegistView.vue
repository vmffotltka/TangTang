<script setup>
/* global kakao */
/**
 * 관광지 등록 (관리자, F115)
 * 지도를 클릭하면 그 위치의 주소를 채우고, 주소로 찾기도 할 수 있음.
 * 등록한 관광지는 지역별 관광지 · 관광지 검색 · 여행계획에서 한국관광공사 관광지와 함께 보임.
 */
import { onBeforeUnmount, onMounted, reactive, ref } from 'vue'
import { deleteAttraction, fetchAdminAttractions, registAttraction } from '@/api/attractions'
import { CONTENT_TYPES } from '@/utils/contentTypes'
import { DEFAULT_CENTER, createMap, loadKakaoMap } from '@/utils/kakaoMap'
import { useUiStore } from '@/stores/ui'
import RegionSelect from '@/components/common/RegionSelect.vue'

const ui = useUiStore()

const EMPTY = { title: '', contentTypeId: '', sido: '', gugun: '', addr: '', tel: '', homepage: '', image: '', overview: '', lat: null, lng: null }
const form = reactive({ ...EMPTY })
const submitting = ref(false)
const error = ref('')
const registered = ref([])
const listError = ref('')

const mapEl = ref(null)
const mapError = ref('')
let map = null
let marker = null
let geocoder = null

async function loadList() {
  try {
    registered.value = await fetchAdminAttractions()
    listError.value = ''
  } catch (e) {
    listError.value = e.message
  }
}

// 지도에서 고른 위치 → 핀 + 주소 채우기
function setPosition(lat, lng) {
  form.lat = Number(lat.toFixed(10))
  form.lng = Number(lng.toFixed(10))
  const position = new kakao.maps.LatLng(lat, lng)
  marker ??= new kakao.maps.Marker({ map })
  marker.setPosition(position)
  marker.setMap(map)
  geocoder.coord2Address(lng, lat, (result, status) => {
    if (status !== kakao.maps.services.Status.OK || !result[0]) return
    const addr = result[0].road_address?.address_name || result[0].address?.address_name || ''
    if (addr) form.addr = addr
  })
}

// 주소로 위치 찾기
function findAddress() {
  const query = form.addr.trim()
  if (!query || !geocoder) return
  geocoder.addressSearch(query, (result, status) => {
    if (status !== kakao.maps.services.Status.OK || !result[0]) {
      ui.notify('주소를 찾지 못했습니다. 지도를 클릭해 위치를 지정하세요.', { type: 'danger' })
      return
    }
    const lat = Number(result[0].y)
    const lng = Number(result[0].x)
    map.setCenter(new kakao.maps.LatLng(lat, lng))
    map.setLevel(4)
    setPosition(lat, lng)
  })
}

function reset() {
  Object.assign(form, EMPTY)
  error.value = ''
  marker?.setMap(null)
}

async function submit() {
  error.value = ''
  if (!form.title.trim()) return (error.value = '관광지 이름을 입력하세요.')
  if (!form.contentTypeId) return (error.value = '유형을 선택하세요.')
  if (!form.sido) return (error.value = '시도를 선택하세요.')
  if (form.lat === null) return (error.value = '지도를 클릭해 관광지 위치를 지정하세요.')
  submitting.value = true
  try {
    const result = await registAttraction({ ...form })
    ui.notify(result.message, { type: 'success' })
    reset()
    await loadList()
  } catch (e) {
    error.value = e.message
  } finally {
    submitting.value = false
  }
}

async function remove(attraction) {
  if (!confirm(`'${attraction.title}'을(를) 삭제할까요? 여행계획에 담긴 곳은 삭제할 수 없어요.`)) return
  try {
    await deleteAttraction(attraction.contentId)
    ui.notify('삭제되었습니다.')
    await loadList()
  } catch (e) {
    ui.notify(e.message, { type: 'danger' }) // 여행계획에 담긴 관광지 (409)
  }
}

onMounted(async () => {
  loadList()
  try {
    await loadKakaoMap()
    map = createMap(mapEl.value, { ...DEFAULT_CENTER, level: 6 })
    geocoder = new kakao.maps.services.Geocoder()
    kakao.maps.event.addListener(map, 'click', (e) => setPosition(e.latLng.getLat(), e.latLng.getLng()))
  } catch (e) {
    mapError.value = e.message
  }
})

onBeforeUnmount(() => {
  map = null
})
</script>

<template>
  <main class="et-page container">
    <header class="et-page-head">
      <span class="et-eyebrow">관리자 전용</span>
      <h1>관광지 등록</h1>
      <p>등록한 관광지는 지역별 관광지·관광지 검색·여행계획에서 한국관광공사 관광지와 함께 보여요.</p>
    </header>

    <div class="et-regist">
      <form class="et-card et-form" novalidate @submit.prevent="submit" @reset.prevent="reset">
        <section class="et-section">
          <div class="et-section-head"><span class="et-step">1</span><h3>기본 정보</h3></div>
          <div class="row g-2">
            <div class="col-sm-8">
              <label for="title" class="form-label">관광지 이름</label>
              <input id="title" v-model="form.title" type="text" class="form-control" maxlength="200" placeholder="예: 해운대 블루라인파크" required />
            </div>
            <div class="col-sm-4">
              <label for="contentTypeId" class="form-label">유형</label>
              <select id="contentTypeId" v-model="form.contentTypeId" class="form-select" required>
                <option value="">선택</option>
                <option v-for="(name, id) in CONTENT_TYPES" :key="id" :value="id">{{ name }}</option>
              </select>
            </div>
          </div>
        </section>

        <section class="et-section">
          <div class="et-section-head"><span class="et-step">2</span><h3>위치</h3><small>오른쪽 지도를 클릭하면 주소가 채워져요</small></div>
          <div class="mb-3">
            <RegionSelect v-model:sido="form.sido" v-model:gugun="form.gugun" id-prefix="regist" gugun-placeholder="구군 선택 (선택)"
              @error="error = $event" />
          </div>
          <label for="addr" class="form-label">주소</label>
          <div class="et-input-action mb-3">
            <input id="addr" v-model="form.addr" type="text" class="form-control" maxlength="300" placeholder="지도를 클릭하거나 주소를 입력하세요"
              @keydown.enter.prevent="findAddress" />
            <button type="button" class="btn btn-light" @click="findAddress">주소로 찾기</button>
          </div>
          <p class="et-location" :class="{ 'is-set': form.lat !== null }">
            {{ form.lat !== null ? `위도 ${form.lat.toFixed(5)}, 경도 ${form.lng.toFixed(5)}` : '지도를 클릭해 위치를 지정하세요.' }}
          </p>
        </section>

        <section class="et-section">
          <div class="et-section-head"><span class="et-step">3</span><h3>추가 정보</h3><small>선택</small></div>
          <div class="row g-2 mb-3">
            <div class="col-sm-6">
              <label for="tel" class="form-label">전화번호</label>
              <input id="tel" v-model="form.tel" type="text" class="form-control" maxlength="100" placeholder="051-000-0000" />
            </div>
            <div class="col-sm-6">
              <label for="homepage" class="form-label">홈페이지</label>
              <input id="homepage" v-model="form.homepage" type="url" class="form-control" maxlength="500" placeholder="https://" />
            </div>
          </div>
          <div class="mb-3">
            <label for="image" class="form-label">대표 사진 주소</label>
            <input id="image" v-model="form.image" type="url" class="form-control" maxlength="500" placeholder="https://" />
          </div>
          <label for="overview" class="form-label">소개</label>
          <textarea id="overview" v-model="form.overview" class="form-control" rows="5" maxlength="5000" placeholder="방문객에게 보여 줄 소개 글을 적어 주세요."></textarea>
        </section>

        <p v-if="error" class="text-danger small mb-2" role="alert">{{ error }}</p>
        <div class="et-actions">
          <button type="reset" class="btn-ghost">초기화</button>
          <button type="submit" class="btn btn-primary" :disabled="submitting">{{ submitting ? '등록 중...' : '관광지 등록하기' }}</button>
        </div>
      </form>

      <div class="et-card et-map-card">
        <div class="et-map-head"><strong>지도에서 위치 지정</strong><small>클릭한 곳에 핀이 꽂혀요</small></div>
        <div id="map" ref="mapEl">
          <div v-if="mapError" class="h-100 d-flex align-items-center justify-content-center bg-body-tertiary text-center p-3">
            <p class="text-danger mb-0">{{ mapError }}</p>
          </div>
        </div>
      </div>
    </div>

    <section class="et-registered" aria-labelledby="registered-title">
      <h2 id="registered-title">등록한 관광지 <span class="et-count">{{ registered.length }}</span></h2>
      <p v-if="listError" class="text-danger">{{ listError }}</p>
      <div v-else-if="registered.length === 0" class="et-empty">
        <span class="et-empty-icon" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M12 21s-7-6.2-7-11.5A7 7 0 0 1 19 9.5C19 14.8 12 21 12 21z" /><circle cx="12" cy="9.5" r="2.5" /></svg></span>
        <strong>아직 등록한 관광지가 없어요</strong>위에서 첫 관광지를 등록해 보세요.
      </div>
      <div v-else class="et-registered-grid">
        <article v-for="a in registered" :key="a.contentId" class="et-registered-item">
          <span class="et-type-badge">{{ CONTENT_TYPES[a.contentTypeId] }}</span>
          <h3>{{ a.title }}</h3>
          <p>{{ a.addr }}</p>
          <div class="et-registered-foot">
            <small>#{{ a.contentId }}</small>
            <button type="button" class="btn-ghost btn-ghost-danger" @click="remove(a)">삭제</button>
          </div>
        </article>
      </div>
    </section>
  </main>
</template>
