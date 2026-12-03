/* global kakao */
import { fetchChargers } from '@/api/chargers'
import { getGugunList, getSidoList } from '@/api/regions'
import { CLUSTER_STYLES, markProgrammaticMove, pinSvg, svgMarkerImage } from './kakaoMap'

/**
 * 전기차 충전소 지도 표시 공통 (F114)
 * - 충전소 화면과 지역별 관광지 · 여행계획 지도의 '전기차 충전소' 스위치에서 함께 씀
 * - 핀: 지금 충전할 수 있는 충전기가 있으면 초록, 없으면 회색 / 가까운 핀은 초록 숫자 원으로 묶음
 */

// 번개 아이콘 (Bootstrap Icons lightning-charge-fill, MIT License)
export const CHARGE_ICON_PATH =
  'M11.251.068a.5.5 0 0 1 .227.58L9.677 6.5H13a.5.5 0 0 1 .364.843l-8 8.5a.5.5 0 0 1-.842-.49L6.323 9.5H3a.5.5 0 0 1-.364-.843l8-8.5a.5.5 0 0 1 .615-.09z'
export const CHARGER_AVAILABLE_COLOR = '#2e7d32'
export const CHARGER_BUSY_COLOR = '#78909c'

// 관광지 묶음(청록)과 구별되게 초록 계열
const CHARGER_CLUSTER_STYLES = CLUSTER_STYLES.map((style, i) => ({
  ...style,
  background: ['rgba(46, 125, 50, 0.88)', 'rgba(27, 94, 32, 0.9)', 'rgba(20, 70, 25, 0.92)'][i],
  boxShadow: '0 0 0 6px rgba(46, 125, 50, 0.18), 0 6px 14px rgba(15, 23, 42, 0.3)',
}))

// 이 축척보다 넓게 보면 충전소가 너무 많아 스위치로는 불러오지 않음 (구군 몇 개 정도까지)
export const CHARGER_LAYER_MAX_LEVEL = 7

const markerImages = {}
function chargerMarkerImage(available, { small = false } = {}) {
  const key = `${available ? 'on' : 'off'}.${small ? 's' : 'n'}`
  const [width, height] = small ? [25, 33] : [33, 44]
  markerImages[key] ??= svgMarkerImage(
    pinSvg(available ? CHARGER_AVAILABLE_COLOR : CHARGER_BUSY_COLOR, `<path d="${CHARGE_ICON_PATH}"/>`, { width, height }),
    width,
    height,
  )
  return markerImages[key]
}

export function createChargerClusterer(map) {
  return new kakao.maps.MarkerClusterer({ map, averageCenter: true, minLevel: 5, styles: CHARGER_CLUSTER_STYLES, calculator: [10, 30] })
}

export function createChargerMarkers(stations, onClick, { small = false } = {}) {
  return stations.map((station) => {
    const marker = new kakao.maps.Marker({
      position: new kakao.maps.LatLng(station.lat, station.lng),
      title: station.statNm,
      image: chargerMarkerImage(station.available > 0, { small }),
      zIndex: 1,
    })
    kakao.maps.event.addListener(marker, 'click', () => onClick(station))
    return marker
  })
}

/* ---------- 충전기 상태 ---------- */

// 충전기 상태 → 카드에서 묶어 보여줄 그룹 (막대 · 목록 색)
const STAT_GROUPS = { 2: 'available', 3: 'charging', 1: 'down', 4: 'down', 5: 'down' }
export const CHARGER_GROUP_ORDER = ['available', 'charging', 'down', 'unknown']
export const CHARGER_GROUP_LABELS = { available: '충전대기', charging: '충전중', down: '점검·중지', unknown: '확인 안 됨' }
// 완속: AC완속(02), DC콤보 완속(08) / 나머지는 급속
const SLOW_CHARGER_TYPES = ['02', '08']

export const chargerGroup = (stat) => STAT_GROUPS[stat] ?? 'unknown'
export const isSlowCharger = (type) => SLOW_CHARGER_TYPES.includes(type)

// '2026-10-30 10:33' → '7분 전' (1시간 넘으면 시각 그대로)
export function formatUpdatedAgo(text) {
  if (!text) return ''
  const minutes = Math.round((Date.now() - new Date(text.replace(' ', 'T')).getTime()) / 60000)
  if (Number.isNaN(minutes) || minutes < 0 || minutes >= 60) return text.slice(5).replace('-', '/')
  return minutes === 0 ? '방금' : `${minutes}분 전`
}

/* ---------- 지도 이동 ---------- */

/** 지도가 다 움직인 뒤(idle) 한 번 실행. 움직임이 없어서 idle 이 안 오면 잠시 뒤 실행 */
export function whenMapIdle(map, callback) {
  let done = false
  const run = () => {
    if (done) return
    done = true
    kakao.maps.event.removeListener(map, 'idle', run)
    callback()
  }
  kakao.maps.event.addListener(map, 'idle', run)
  setTimeout(run, 700)
}

/** 카드가 지도 영역 안에 들어오게 지도를 픽셀 단위로 옮김 */
export function fitCardInMap(map, card) {
  const MARGIN = 14
  const m = map.getNode().getBoundingClientRect()
  const c = card.getBoundingClientRect()
  if (c.height === 0) return
  let dy = c.top < m.top + MARGIN ? c.top - (m.top + MARGIN) : 0
  // 핀(카드 아래)이 지도 아래로 빠지지 않을 만큼만 내림 - 지도가 카드보다 작으면 카드 위쪽이 잘리는 쪽을 택함
  const pinBottom = c.bottom + (parseFloat(getComputedStyle(card).marginBottom) || 50)
  dy = Math.max(dy, pinBottom - (m.bottom - 8))
  let dx = 0
  if (c.left < m.left + MARGIN) dx = c.left - (m.left + MARGIN)
  else if (c.right > m.right - MARGIN) dx = c.right - (m.right - MARGIN)
  if (Math.abs(dx) >= 1 || Math.abs(dy) >= 1) {
    markProgrammaticMove()
    map.panBy(Math.round(dx), Math.round(dy))
  }
}

/* ---------- 좌표 → 구군 ---------- */

// 행정구역 개편 전 시도 코드 → 지금 코드 (전남광주 12, 대구경북 51, 전북 52)
const LEGACY_SIDO_CODES = { 29: '12', 46: '12', 42: '51', 45: '52' }

// 카카오 법정동 코드(10자리) 앞 5자리 = 시도 2 + 구군 3 → 서버 구군 목록과 맞춤 (코드가 다르면 이름으로)
async function resolveGugun(region) {
  const rawSido = region.code.slice(0, 2)
  const sidoCode = LEGACY_SIDO_CODES[rawSido] ?? rawSido
  if (!(await getSidoList()).some((s) => s.code === sidoCode)) return null
  const guguns = await getGugunList(sidoCode)
  // 예전 코드면 구군 코드도 바뀌었으므로(광주 동구 29110 → 12210) 이름으로만 찾음
  const byCode = rawSido === sidoCode ? guguns.find((g) => g.code === region.code.slice(2, 5)) : null
  const gugun = byCode ?? guguns.find((g) => region.region_2depth_name.endsWith(g.name))
  return gugun ? { sidoCode, gugunCode: gugun.code, label: `${region.region_1depth_name} ${gugun.name}` } : null
}

function regionAt(geocoder, latLng) {
  return new Promise((resolve) => {
    geocoder.coord2RegionCode(latLng.getLng(), latLng.getLat(), (regions, status) => {
      resolve(status === kakao.maps.services.Status.OK ? (regions.find((r) => r.region_type === 'B') ?? null) : null)
    })
  })
}

/** 지도 중심의 구군 { sidoCode, gugunCode, label } */
export async function gugunAtCenter(map, geocoder) {
  const region = await regionAt(geocoder, map.getCenter())
  return region ? resolveGugun(region) : null
}

// 지금 보이는 지도에 걸친 구군들 (중심 + 네 모서리 안쪽)
async function gugunsInView(map, geocoder) {
  const bounds = map.getBounds()
  const sw = bounds.getSouthWest()
  const ne = bounds.getNorthEast()
  const at = (fx, fy) =>
    new kakao.maps.LatLng(sw.getLat() + (ne.getLat() - sw.getLat()) * fy, sw.getLng() + (ne.getLng() - sw.getLng()) * fx)
  const points = [map.getCenter(), at(0.15, 0.15), at(0.85, 0.15), at(0.15, 0.85), at(0.85, 0.85)]
  const regions = await Promise.all(points.map((p) => regionAt(geocoder, p)))
  const unique = new Map()
  for (const region of regions) {
    if (region && !unique.has(region.code.slice(0, 5))) unique.set(region.code.slice(0, 5), region)
  }
  const guguns = await Promise.all([...unique.values()].map((r) => resolveGugun(r).catch(() => null)))
  return guguns.filter(Boolean)
}

/* ---------- 관광지 · 여행계획 지도의 '전기차 충전소' 스위치 ---------- */
// 켜면 지금 보이는 지도에 걸친 구군의 충전소를 불러와 작은 핀으로 표시하고, 지도를 옮기면 새 구군만 더 불러옴.
// onStatus('far' | 'loading' | 'loaded' | 'error', 충전소 수, 오류 메시지), onOpen(station): 핀을 누름

export function createChargerLayer({ map, onStatus = () => {}, onOpen = () => {} }) {
  const geocoder = new kakao.maps.services.Geocoder()
  const clusterer = createChargerClusterer(null)
  const cache = new Map() // '시도.구군' → 충전소 목록 요청
  let visible = false
  let token = 0
  let shown = { key: '', count: 0 } // 지금 그려 둔 구군들 - 같으면 다시 그리지 않음

  async function refresh() {
    if (!visible) return
    if (map.getLevel() > CHARGER_LAYER_MAX_LEVEL) {
      clusterer.clear()
      shown = { key: '', count: 0 }
      onStatus('far', 0)
      return
    }
    const current = ++token
    try {
      const guguns = await gugunsInView(map, geocoder)
      const key = guguns.map((g) => `${g.sidoCode}.${g.gugunCode}`).sort().join(',')
      if (current !== token) return
      if (key === shown.key) {
        onStatus('loaded', shown.count)
        return
      }
      onStatus('loading', 0)
      const lists = await Promise.all(
        guguns.map(({ sidoCode, gugunCode }) => {
          const cacheKey = `${sidoCode}.${gugunCode}`
          if (!cache.has(cacheKey)) {
            cache.set(cacheKey, fetchChargers(sidoCode, gugunCode, { progress: false }).catch((e) => {
              cache.delete(cacheKey)
              throw e
            }))
          }
          return cache.get(cacheKey)
        }),
      )
      if (current !== token || !visible) return
      const stations = lists.flat()
      clusterer.clear()
      clusterer.addMarkers(createChargerMarkers(stations, onOpen, { small: true }))
      shown = { key, count: stations.length }
      onStatus('loaded', stations.length)
    } catch (e) {
      if (current === token) onStatus('error', 0, e.message)
    }
  }

  kakao.maps.event.addListener(map, 'idle', () => {
    if (visible) refresh()
  })

  return {
    setVisible(value) {
      visible = value
      clusterer.setMap(value ? map : null)
      if (value) refresh()
    },
    destroy() {
      visible = false
      clusterer.clear()
      clusterer.setMap(null)
    },
  }
}

/** 스위치 상태 → 범례 문구 */
export function chargerLayerLabel(status, count, message) {
  return {
    off: '',
    far: '전기차 충전소 (지도를 확대하면 보여요)',
    loading: '전기차 충전소 불러오는 중...',
    loaded: `전기차 충전소 ${count}곳 (초록: 지금 충전 가능)`,
    error: `전기차 충전소를 불러오지 못했어요${message ? ` - ${message}` : ''}`,
  }[status]
}
