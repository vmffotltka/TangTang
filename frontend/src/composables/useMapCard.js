/* global kakao */
import { nextTick, ref, shallowRef } from 'vue'

/**
 * 지도 위 카드 (관광지 카드 · 정보창)
 * 화면 템플릿의 hostRef 요소(.map-info-anchor, 높이 0 기준점)를 카카오 오버레이 안으로 옮겨서 보여 줌.
 * 카드 내용은 item(열린 대상)으로 Vue 가 그림
 */
export function useMapCard(getMap) {
  const hostRef = ref(null)
  const item = shallowRef(null)
  let overlay = null

  function close() {
    overlay?.setMap(null)
    overlay = null
    item.value = null
  }

  /** target: 카드에 넘길 값, lat · lng: 카드를 띄울 위치 */
  async function open(target, { lat = target.lat, lng = target.lng } = {}) {
    const map = getMap()
    if (!map) return
    close()
    item.value = target
    await nextTick()
    overlay = new kakao.maps.CustomOverlay({
      content: hostRef.value,
      position: new kakao.maps.LatLng(lat, lng),
      zIndex: 10,
      clickable: true,
    })
    overlay.setMap(map)
  }

  return { hostRef, item, open, close }
}
