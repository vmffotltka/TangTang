/* global kakao */
import { PAGE_SIZE, fetchNearby } from '@/api/attractions'
import { CLUSTER_STYLES, currentMapArea, getMarkerImage } from './kakaoMap'

/**
 * 주변 관광지 표시 (여행계획 · 핫플)
 * 지도 중심 반경 안 관광지를 작은 유형별 핀으로 보여줌. 가까운 핀은 숫자로 묶음.
 * 지도가 너무 넓게 보이면(시 · 도 단위보다 축소) 조회하지 않고, 확대하면 그때 자동으로 불러옴.
 * onStatus('far' | 'loaded') 로 화면에 알림
 */
const NEARBY_MAX_LEVEL = 8

export function createNearbyLayer({ map, onSelect, onStatus = () => {}, maxItems = PAGE_SIZE, contentTypeId = '' }) {
  const clusterer = new kakao.maps.MarkerClusterer({ averageCenter: true, minLevel: 6, styles: CLUSTER_STYLES, calculator: [10, 30] })
  let markers = []
  let items = []
  let visible = false
  let loaded = false
  let token = 0

  function draw() {
    clusterer.clear()
    if (visible) clusterer.addMarkers(markers)
  }

  const layer = {
    async load() {
      if (map.getLevel() > NEARBY_MAX_LEVEL) {
        onStatus('far')
        return false
      }
      const current = ++token
      const result = await fetchNearby({ ...currentMapArea(map), contentTypeId }, maxItems)
      if (current !== token) return false
      items = result.items
      markers = items.map((attraction) => {
        const marker = new kakao.maps.Marker({
          position: new kakao.maps.LatLng(attraction.lat, attraction.lng),
          title: attraction.title,
          image: getMarkerImage(attraction.contentTypeId, { small: true }),
          zIndex: 1,
        })
        kakao.maps.event.addListener(marker, 'click', () => onSelect(attraction))
        return marker
      })
      loaded = true
      draw()
      onStatus('loaded')
      return true
    },
    setVisible(value) {
      visible = value
      clusterer.setMap(value ? map : null)
      draw()
      if (value && !loaded) layer.load().catch(() => {})
    },
    destroy() {
      visible = false
      clusterer.clear()
      clusterer.setMap(null)
    },
    get count() {
      return items.length
    },
  }

  // 켜져 있는데 아직 못 불러왔으면(너무 축소돼 있었으면) 확대했을 때 불러옴
  kakao.maps.event.addListener(map, 'idle', () => {
    if (visible && !loaded && map.getLevel() <= NEARBY_MAX_LEVEL) layer.load().catch(() => {})
  })
  return layer
}
