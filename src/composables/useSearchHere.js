/* global kakao */
import { ref } from 'vue'
import { currentMapArea, distanceBetween, isProgrammaticMove } from '@/utils/kakaoMap'

/**
 * '이 지도에서 다시 찾기' 버튼
 * 마지막으로 찾은 영역에서 지도가 많이 움직였거나, 사용자가 확대 · 축소했을 때 버튼을 보여줌.
 * (카드를 열 때처럼 코드로 옮기거나 확대한 것은 그 축척을 새 기준으로 삼고 버튼을 띄우지 않음)
 * bind(map) 은 지도를 만든 뒤 한 번
 */
export function useSearchHere() {
  const visible = ref(false)
  let map = null
  let searched = null
  let enabled = true

  function update() {
    if (!map || !enabled || !searched) {
      visible.value = false
      return
    }
    if (isProgrammaticMove()) searched.level = map.getLevel()
    const moved = distanceBetween(map.getCenter(), searched.center) > searched.radius * 0.35
    visible.value = moved || map.getLevel() !== searched.level
  }

  return {
    visible,
    bind(target) {
      map = target
      kakao.maps.event.addListener(map, 'idle', update)
    },
    /** 지금 보이는 영역을 '찾은 영역'으로 기록 (지도 이동이 끝난 뒤) */
    markSearched() {
      requestAnimationFrame(() =>
        setTimeout(() => {
          if (!map) return
          searched = { center: map.getCenter(), radius: currentMapArea(map).radius, level: map.getLevel() }
          update()
        }, 350),
      )
    },
    hide() {
      visible.value = false
    },
    setEnabled(value) {
      enabled = value
      update()
    },
    unbind() {
      map = null
    },
  }
}
