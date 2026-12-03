/* global kakao */
import { nextTick, ref, shallowRef } from 'vue'
import { fitCardInMap, whenMapIdle } from '@/utils/charger'
import { markProgrammaticMove } from '@/utils/kakaoMap'

/**
 * 지도 위 충전소 카드 (핀을 누르면 열림)
 * 화면 템플릿의 hostRef 요소(ChargerCard 를 담은 .map-info-anchor)를 카카오 오버레이 안으로 옮겨서 보여 줌
 */
export function useChargerCard(getMap) {
  const hostRef = ref(null)
  const station = shallowRef(null)
  const small = ref(false)
  let overlay = null

  function close() {
    overlay?.setMap(null)
    overlay = null
    station.value = null
  }

  /** small: 관광지 · 여행계획 지도의 작은 충전소 핀 위에 열 때 */
  async function open(target, { small: isSmall = false } = {}) {
    const map = getMap()
    if (!map) return
    close()
    station.value = target
    small.value = isSmall
    await nextTick()
    const current = new kakao.maps.CustomOverlay({
      content: hostRef.value,
      position: new kakao.maps.LatLng(target.lat, target.lng),
      yAnchor: 0,
      zIndex: 10,
      clickable: true,
    })
    overlay = current
    current.setMap(map)
    // 그려진 카드가 지도 밖으로 나가면 나간 만큼만 지도를 옮김. 확대 직후엔 위치가 바뀌는 중일 수 있어 멈춘 뒤 한 번 더
    const card = () => hostRef.value?.firstElementChild
    requestAnimationFrame(() => requestAnimationFrame(() => card() && fitCardInMap(map, card())))
    whenMapIdle(map, () => {
      if (overlay === current && card()) fitCardInMap(map, card())
    })
  }

  /** 목록에서 고른 충전소: 묶음이 풀리는 축척까지 확대한 뒤 카드 열기 */
  function focus(target, { maxLevel = 3, small: isSmall = false } = {}) {
    const map = getMap()
    if (!map) return
    markProgrammaticMove()
    if (map.getLevel() > maxLevel) map.setLevel(maxLevel)
    map.setCenter(new kakao.maps.LatLng(target.lat, target.lng))
    // 방금 일으킨 이동의 idle 을 기다림 (같은 순간 이미 쌓여 있던 idle 은 건너뜀)
    setTimeout(() => whenMapIdle(map, () => open(target, { small: isSmall })), 0)
  }

  return { hostRef, station, small, open, close, focus }
}
