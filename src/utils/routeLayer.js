/* global kakao */
import { fetchRoute } from '@/api/routes'

/**
 * 지도 위 동선 선 (여행계획 · 월드컵 코스 · 낙서 코스 공통)
 * draw([{ points, color }]) - 먼저 지점 사이를 점선 직선으로 바로 그리고, 서버에서 도로 경로를 받으면 도로를 따라가는 선으로 바꿈
 * 내비게이션처럼 흰 테두리 위에 색 선. 길찾기를 못 한 구간은 점선 직선으로 남김
 * onRoute(route, index): 그룹마다 도로 경로를 받았을 때 (구간 거리 · 시간 라벨을 바꾸는 데 씀). 그사이 다시 그렸으면 부르지 않음
 */
export function createRouteLayer(map, { onRoute = () => {} } = {}) {
  let lines = []
  let token = 0

  const toLatLngs = (path) => path.map(([lat, lng]) => new kakao.maps.LatLng(lat, lng))

  function clearLines() {
    lines.forEach((line) => line.setMap(null))
    lines = []
  }

  // 만든 선 목록을 돌려줌 (나중에 그 선만 지울 수 있도록)
  function addLine(path, color, { road }) {
    const added = road
      ? [
          new kakao.maps.Polyline({ map, path, strokeWeight: 9, strokeColor: '#ffffff', strokeOpacity: 0.9, zIndex: 1 }),
          new kakao.maps.Polyline({ map, path, strokeWeight: 5, strokeColor: color, strokeOpacity: 0.95, zIndex: 2 }),
        ]
      : [new kakao.maps.Polyline({ map, path, strokeWeight: 3, strokeColor: color, strokeOpacity: 0.75, strokeStyle: 'shortdash', zIndex: 2 })]
    lines.push(...added)
    return added
  }

  return {
    draw(groups) {
      const current = ++token
      clearLines()
      groups.forEach(({ points, color }, index) => {
        if (points.length < 2) return
        const straight = addLine(toLatLngs(points.map((p) => [p.lat, p.lng])), color, { road: false })
        fetchRoute(points)
          .then((route) => {
            if (current !== token) return // 그사이 다시 그렸음
            straight.forEach((line) => line.setMap(null))
            lines = lines.filter((line) => !straight.includes(line))
            route.legs.forEach((leg) => addLine(toLatLngs(leg.path), color, { road: leg.road }))
            onRoute(route, index)
          })
          .catch(() => {}) // 직선 그대로
      })
    },
    clear() {
      token++
      clearLines()
    },
  }
}

/** 구간 라벨 위치: 경로 좌표의 가운데 (도로가 휘어도 선 위에 놓이도록) */
export function legMidpoint(leg) {
  const path = leg.path
  if (path.length === 2) return new kakao.maps.LatLng((path[0][0] + path[1][0]) / 2, (path[0][1] + path[1][1]) / 2)
  // 거리 기준 가운데
  const seg = []
  let total = 0
  for (let i = 1; i < path.length; i++) {
    const d = Math.hypot(path[i][0] - path[i - 1][0], (path[i][1] - path[i - 1][1]) * Math.cos((path[i][0] * Math.PI) / 180))
    seg.push(d)
    total += d
  }
  let half = total / 2
  for (let i = 0; i < seg.length; i++) {
    if (half <= seg[i]) {
      const t = seg[i] ? half / seg[i] : 0
      return new kakao.maps.LatLng(path[i][0] + (path[i + 1][0] - path[i][0]) * t, path[i][1] + (path[i + 1][1] - path[i][1]) * t)
    }
    half -= seg[i]
  }
  const last = path[path.length - 1]
  return new kakao.maps.LatLng(last[0], last[1])
}

/** 자동차 시간 (초) → '12분', '1시간 5분' */
export function formatDrive(seconds) {
  const minutes = Math.max(1, Math.round(seconds / 60))
  const hours = Math.floor(minutes / 60)
  return hours > 0 ? `${hours}시간${minutes % 60 ? ` ${minutes % 60}분` : ''}` : `${minutes}분`
}
