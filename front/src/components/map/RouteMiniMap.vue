<script setup>
/* global kakao */
import { onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { fitMapBounds, loadKakaoMap } from '@/utils/kakaoMap'
import { createRouteLayer } from '@/utils/routeLayer'

/**
 * 작은 동선 지도 (월드컵 코스 결과 · 낙서 코스 결과)
 * days: [{ day, color, stops: [{ lat, lng, n, title }] }] - 일차마다 색이 다른 번호 핀과 도로를 따라가는 선
 * 페이지를 스크롤할 때 지도가 확대되지 않도록 마우스 휠 확대는 끔 (+/- 버튼, 끌기는 됨)
 * 여러 날이면 위쪽 버튼(전체 · 1일차 · 2일차 …)으로 그날 동선만 크게 볼 수 있음 (날마다 멀리 떨어지면 핀이 겹쳐 보이므로)
 */
const props = defineProps({ days: { type: Array, required: true } })
const emit = defineEmits(['route']) // (route, dayIndex) 도로 경로를 받았을 때

const el = ref(null)
const error = ref('')
const focusDay = ref(0) // 0 = 전체
let map = null
let routeLayer = null
let pins = []
let resizeObserver = null

function render() {
  if (!map) return
  pins.forEach((p) => p.setMap(null))
  pins = []
  props.days.forEach(({ color, stops }) => {
    stops.forEach((s) => {
      const position = new kakao.maps.LatLng(s.lat, s.lng)
      const pin = document.createElement('div')
      pin.className = 'mini-pin'
      pin.style.background = color
      pin.textContent = String(s.n)
      pin.title = s.title
      pins.push(new kakao.maps.CustomOverlay({ map, position, content: pin, zIndex: 3 }))
    })
  })
  routeLayer.draw(props.days.map(({ color, stops }) => ({ color, points: stops.map(({ lat, lng }) => ({ lat, lng })) })))
  fit()
}

// 고른 날(0 이면 전체)의 핀이 모두 보이도록
function fit() {
  if (!map) return
  const days = focusDay.value ? props.days.filter((d) => d.day === focusDay.value) : props.days
  const positions = days.flatMap((d) => d.stops.map((s) => new kakao.maps.LatLng(s.lat, s.lng)))
  fitMapBounds(map, positions, { padding: [focusDay.value || props.days.length > 1 ? 52 : 36, 36, 36, 36] })
}

function showDay(day) {
  focusDay.value = day
  fit()
}

onMounted(async () => {
  try {
    await loadKakaoMap()
    if (!el.value) return
    map = new kakao.maps.Map(el.value, { center: new kakao.maps.LatLng(37.5665, 126.978), level: 7, scrollwheel: false })
    map.addControl(new kakao.maps.ZoomControl(), kakao.maps.ControlPosition.RIGHT)
    routeLayer = createRouteLayer(map, { onRoute: (route, index) => emit('route', route, index) })
    render()
    // 화면 폭이 바뀌면 지도 크기를 다시 계산하고 동선이 다 보이게
    let width = el.value.clientWidth
    resizeObserver = new ResizeObserver(() => {
      if (!map || el.value.clientWidth === width) return
      width = el.value.clientWidth
      map.relayout()
      render()
    })
    resizeObserver.observe(el.value)
  } catch (e) {
    error.value = e.message
  }
})

watch(
  () => props.days,
  () => {
    focusDay.value = 0
    render()
  },
  { deep: true },
)

onBeforeUnmount(() => {
  resizeObserver?.disconnect()
  pins.forEach((p) => p.setMap(null))
  routeLayer?.clear()
  map = null
})
</script>

<template>
  <div class="route-mini-map">
    <div ref="el" class="route-mini-map-canvas" role="img" aria-label="동선 지도: 번호 순서대로 이동"></div>
    <div v-if="days.length > 1 && !error" class="route-mini-map-days" role="group" aria-label="지도에서 볼 날짜">
      <button type="button" :aria-pressed="focusDay === 0" @click="showDay(0)">전체</button>
      <button v-for="d in days" :key="d.day" type="button" :aria-pressed="focusDay === d.day" :style="{ '--day': d.color }"
        @click="showDay(d.day)">{{ d.day }}일차</button>
    </div>
    <p v-if="error" class="route-mini-map-error">{{ error }}</p>
  </div>
</template>
