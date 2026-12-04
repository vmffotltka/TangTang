/* global kakao */
import { fetchSpread } from '@/api/attractions'
import { getMarkerImage } from './kakaoMap'

/**
 * 주변 관광지 표시 (여행계획 · 핫플)
 * 지금 보이는 지도 화면 전체에 고르게 퍼진 대표 관광지를 작은 유형별 핀으로 보여 줌.
 * 화면을 약 CELL_PX 크기 칸으로 나눠 칸마다 한 곳 (서버가 고름) - 가운데에만 몰려 보이지 않도록.
 * 지도를 움직이거나 확대 · 축소하면 알아서 다시 불러옴 (바뀐 핀만 바꿔 깜빡이지 않음).
 * 너무 넓게 보이면(시 · 도 단위보다 축소, 또는 반경 20km 넘음) 조회하지 않음. onStatus('far' | 'loaded', count)
 */
const NEARBY_MAX_LEVEL = 8
const MAX_RADIUS = 19_500 // 서버(TourAPI) 반경 한도 20km 보다 조금 작게 - 넓은 화면이면 레벨 8 에서도 넘음
const CELL_PX = 84
const RELOAD_DELAY = 350

export function createNearbyLayer({ map, onSelect, onStatus = () => {}, contentTypeId = '' }) {
  const markers = new Map() // contentId → { marker, attraction }
  let visible = false
  let token = 0
  let timer = null
  let lastQuery = '' // 같은 화면을 두 번 묻지 않도록 (켤 때 + 지도 idle 이 겹칠 때)

  function setMarkers(items) {
    const next = new Set(items.map((a) => a.contentId))
    markers.forEach((entry, id) => {
      if (next.has(id)) return
      entry.marker.setMap(null)
      markers.delete(id)
    })
    items.forEach((attraction) => {
      if (markers.has(attraction.contentId)) return
      const marker = new kakao.maps.Marker({
        map: visible ? map : null,
        position: new kakao.maps.LatLng(attraction.lat, attraction.lng),
        title: attraction.title,
        image: getMarkerImage(attraction.contentTypeId, { small: true }),
        zIndex: 1,
      })
      kakao.maps.event.addListener(marker, 'click', () => onSelect(attraction))
      markers.set(attraction.contentId, { marker, attraction })
    })
  }

  const layer = {
    async load() {
      const current = ++token
      const bounds = map.getBounds()
      const sw = bounds.getSouthWest()
      const ne = bounds.getNorthEast()
      // 화면 가운데에서 모서리까지 (m)
      const cos = Math.cos((((sw.getLat() + ne.getLat()) / 2) * Math.PI) / 180)
      const radius = (Math.hypot(ne.getLat() - sw.getLat(), (ne.getLng() - sw.getLng()) * cos) / 2) * 111_320
      if (map.getLevel() > NEARBY_MAX_LEVEL || radius > MAX_RADIUS) {
        lastQuery = ''
        setMarkers([])
        onStatus('far', 0)
        return false
      }
      // 화면 CELL_PX 픽셀이 몇 m 인지 (지도 폭 기준)
      const metersPerPx = ((ne.getLng() - sw.getLng()) * 111_320 * Math.cos((sw.getLat() * Math.PI) / 180)) / map.getNode().clientWidth
      const query = {
        swLat: sw.getLat(), swLng: sw.getLng(), neLat: ne.getLat(), neLng: ne.getLng(),
        cell: Math.max(50, Math.round(metersPerPx * CELL_PX)), contentTypeId,
      }
      const key = JSON.stringify(query)
      if (key === lastQuery) return false
      lastQuery = key
      const result = await fetchSpread(query).catch((e) => {
        lastQuery = '' // 실패하면 같은 화면이어도 다시
        throw e
      })
      if (current !== token) return false // 그사이 지도를 또 움직였음
      setMarkers(result.items)
      onStatus('loaded', result.items.length)
      return true
    },
    setVisible(value) {
      visible = value
      markers.forEach(({ marker }) => marker.setMap(value ? map : null))
      if (value) {
        layer.load().catch(() => {})
      } else {
        token++ // 불러오던 결과는 버림
        lastQuery = ''
      }
    },
    destroy() {
      visible = false
      clearTimeout(timer)
      token++
      markers.forEach(({ marker }) => marker.setMap(null))
      markers.clear()
    },
    get count() {
      return markers.size
    },
  }

  // 지도를 움직이고 잠시 멈추면 그 화면으로 다시 불러옴
  kakao.maps.event.addListener(map, 'idle', () => {
    if (!visible) return
    clearTimeout(timer)
    timer = setTimeout(() => layer.load().catch(() => {}), RELOAD_DELAY)
  })
  return layer
}
