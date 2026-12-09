/* global kakao */
import { getAppConfig } from '@/api/config'
import { typeColor, typeIconPaths } from './contentTypes'

/**
 * 카카오맵 공통 - SDK 로드, 지도 생성, 유형별 핀 마커, 클러스터 모양, 지도 맞추기
 * (기존 tourapi.js · map-ui.js 의 지도 부분)
 */

export const DEFAULT_CENTER = { lat: 37.5665, lng: 126.978 } // 서울시청

let sdkRequest = null

/** 카카오맵 SDK 를 한 번만 불러옴 (키는 서버 설정 /api/config) */
export function loadKakaoMap() {
  sdkRequest ??= (async () => {
    if (window.kakao?.maps?.Map) return
    const { kakaoJsKey } = await getAppConfig()
    if (!kakaoJsKey) throw new Error('카카오맵 키가 없습니다. 서버의 config.properties (kakao.js-key) 를 확인하세요.')
    await new Promise((resolve, reject) => {
      const script = document.createElement('script')
      script.src = `https://dapi.kakao.com/v2/maps/sdk.js?appkey=${kakaoJsKey}&autoload=false&libraries=services,clusterer`
      script.onload = () => kakao.maps.load(resolve)
      script.onerror = () => reject(new Error('카카오맵을 불러오지 못했습니다. 앱 키와 등록된 사이트 도메인을 확인하세요.'))
      document.head.appendChild(script)
    })
  })().catch((e) => {
    sdkRequest = null
    throw e
  })
  return sdkRequest
}

/** 지도 생성 (확대/축소, 지도/스카이뷰 컨트롤 포함) */
export function createMap(container, { lat, lng, level = 8 } = DEFAULT_CENTER) {
  const map = new kakao.maps.Map(container, { center: new kakao.maps.LatLng(lat, lng), level })
  map.addControl(new kakao.maps.MapTypeControl(), kakao.maps.ControlPosition.TOPRIGHT)
  map.addControl(new kakao.maps.ZoomControl(), kakao.maps.ControlPosition.RIGHT)
  return map
}

/** 좁은 화면(패널과 지도가 위아래로 쌓이는 레이아웃)인지 */
export const isStackedLayout = () => window.matchMedia('(max-width: 991.98px)').matches

/* ---------- 거리 · 영역 ---------- */

/** 두 LatLng 사이 거리 (m) */
export function distanceBetween(a, b) {
  const toRad = (deg) => (deg * Math.PI) / 180
  const dLat = toRad(b.getLat() - a.getLat())
  const dLng = toRad(b.getLng() - a.getLng())
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(toRad(a.getLat())) * Math.cos(toRad(b.getLat())) * Math.sin(dLng / 2) ** 2
  return 2 * 6371000 * Math.asin(Math.sqrt(h))
}

/** 지금 보이는 지도 영역 (중심 + 화면 모서리까지 반경) */
export function currentMapArea(map) {
  const center = map.getCenter()
  return { lat: center.getLat(), lng: center.getLng(), radius: distanceBetween(center, map.getBounds().getNorthEast()) }
}

/* ---------- 코드로 지도를 움직였는지 ('이 지도에서 다시 찾기'는 사용자가 움직였을 때만) ---------- */

let lastProgrammaticMove = 0
export const markProgrammaticMove = () => (lastProgrammaticMove = Date.now())
export const isProgrammaticMove = () => Date.now() - lastProgrammaticMove < 1500

/** 좌표 목록이 모두 보이도록 지도 범위 조정 (한 곳뿐이면 그곳을 가운데로 확대). padding: [위, 오른쪽, 아래, 왼쪽] */
export function fitMapBounds(map, positions, { padding = [40, 40, 40, 40] } = {}) {
  if (positions.length === 0) return
  markProgrammaticMove()
  if (positions.length === 1) {
    map.setLevel(4)
    map.setCenter(positions[0])
    return
  }
  const bounds = new kakao.maps.LatLngBounds()
  positions.forEach((p) => bounds.extend(p))
  map.setBounds(bounds, ...padding)
}

/** 위치를 보여주기: 너무 멀면 확대하고, 위쪽 카드가 잘리지 않게 지도 가운데보다 조금 아래에 둠 */
export function focusOnMap(map, position, { maxLevel = 4 } = {}) {
  markProgrammaticMove()
  if (map.getLevel() > maxLevel) map.setLevel(maxLevel)
  const offsetY = Math.min(150, map.getNode().offsetHeight * 0.18)
  const projection = map.getProjection()
  const point = projection.pointFromCoords(position)
  map.panTo(projection.coordsFromPoint(new kakao.maps.Point(point.x, point.y - offsetY)))
  if (isStackedLayout()) map.getNode().scrollIntoView({ behavior: 'smooth', block: 'center' })
}

/* ---------- 유형별 핀 마커 ---------- */

// '#rrggbb' 색을 흰색과 섞어 밝게 (amount 0~1)
function lightenColor(hex, amount) {
  const value = parseInt(hex.slice(1), 16)
  const mix = (shift) => Math.round(((value >> shift) & 255) + (255 - ((value >> shift) & 255)) * amount)
  return `#${[16, 8, 0].map((shift) => mix(shift).toString(16).padStart(2, '0')).join('')}`
}

// 핀 끝 위치 (viewBox 36x48 에서 (18, 44.5))
const PIN_TIP_Y = 44.5 / 48

/** 색 핀 SVG (iconMarkup: 16x16 흰색 아이콘 path) */
export function pinSvg(color, iconMarkup, { width, height }) {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 36 48">
    <defs>
      <linearGradient id="g" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="${lightenColor(color, 0.22)}"/><stop offset="1" stop-color="${color}"/>
      </linearGradient>
      <filter id="s" x="-40%" y="-20%" width="180%" height="150%">
        <feDropShadow dx="0" dy="2" stdDeviation="1.6" flood-color="#0f172a" flood-opacity="0.35"/>
      </filter>
    </defs>
    <ellipse cx="18" cy="45.2" rx="5.5" ry="1.8" fill="#0f172a" opacity="0.22"/>
    <path filter="url(#s)" fill="url(#g)" stroke="#fff" stroke-width="2"
      d="M18 2.5C9.9 2.5 3.5 8.9 3.5 16.9c0 10.4 12.6 24.8 13.4 25.7a1.5 1.5 0 0 0 2.2 0c.8-.9 13.4-15.3 13.4-25.7C32.5 8.9 26.1 2.5 18 2.5z"/>
    <circle cx="18" cy="16.6" r="10" fill="#fff" opacity="0.16"/>
    <g transform="translate(11 9.6) scale(0.875)" fill="#fff">${iconMarkup}</g>
  </svg>`
}

/** SVG 문자열 → 카카오 마커 이미지 (핀 끝이 좌표에 오도록) */
export function svgMarkerImage(svg, width, height) {
  return new kakao.maps.MarkerImage(
    `data:image/svg+xml;charset=utf-8,${encodeURIComponent(svg)}`,
    new kakao.maps.Size(width, height),
    { offset: new kakao.maps.Point(width / 2, Math.round(height * PIN_TIP_Y)) },
  )
}

const markerImages = {}

/** 콘텐츠 유형 색상 핀 + 흰색 아이콘 마커 이미지. large: 선택된 곳, small: 보조 표시 */
export function getMarkerImage(contentTypeId, { large = false, small = false } = {}) {
  const size = large ? 'large' : small ? 'small' : 'normal'
  const key = `${contentTypeId}.${size}`
  if (!markerImages[key]) {
    const [width, height] = { large: [45, 60], small: [25, 33], normal: [33, 44] }[size]
    markerImages[key] = svgMarkerImage(pinSvg(typeColor(contentTypeId), typeIconPaths(contentTypeId), { width, height }), width, height)
  }
  return markerImages[key]
}

/** 가까운 마커를 묶은 클러스터 모양 (개수가 많을수록 크고 진하게) */
export const CLUSTER_STYLES = [
  { size: 40, bg: 'rgba(20, 184, 166, 0.88)' },
  { size: 48, bg: 'rgba(14, 116, 144, 0.9)' },
  { size: 56, bg: 'rgba(21, 94, 117, 0.92)' },
].map(({ size, bg }) => ({
  width: `${size}px`,
  height: `${size}px`,
  lineHeight: `${size - 6}px`,
  background: bg,
  border: '3px solid rgba(255, 255, 255, 0.9)',
  borderRadius: '50%',
  boxShadow: '0 0 0 6px rgba(14, 116, 144, 0.18), 0 6px 14px rgba(15, 23, 42, 0.3)',
  color: '#fff',
  fontFamily: 'Pretendard Variable, Pretendard, sans-serif',
  fontSize: '14px',
  fontWeight: '800',
  textAlign: 'center',
}))

/** 지도 화면 높이: navbar 를 뺀 화면 높이를 CSS 변수(--header-h)로. 정리 함수를 돌려줌 */
export function bindMapAppLayout(getMap) {
  const update = () => {
    const header = document.getElementById('header')
    document.documentElement.style.setProperty('--header-h', `${header?.offsetHeight ?? 56}px`)
    getMap()?.relayout()
  }
  update()
  window.addEventListener('resize', update)
  return () => window.removeEventListener('resize', update)
}
