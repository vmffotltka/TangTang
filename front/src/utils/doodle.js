/* global kakao */

/**
 * 낙서로 코스 만들기 - 그린 선 다루기
 * 화면 좌표(px)로 그린 선 → 지도 좌표(위도 · 경도), 모양 버튼(하트 · 별 · 동그라미 · 물결)의 선
 */

/** 모양 버튼 - 가운데 (0, 0), 반지름 1 정도 크기의 점 목록 (화면 좌표: 아래가 +y) */
export const SHAPES = [
  { key: 'heart', label: '하트', icon: '♡', points: heart },
  { key: 'star', label: '별', icon: '☆', points: star },
  { key: 'circle', label: '동그라미', icon: '○', points: circle },
  { key: 'wave', label: '물결', icon: '〰', points: wave },
]

function heart() {
  const points = []
  for (let i = 0; i <= 80; i++) {
    const t = Math.PI + (i / 80) * Math.PI * 2 // 아래 뾰족한 끝에서 시작해 한 바퀴
    const x = 16 * Math.sin(t) ** 3
    const y = 13 * Math.cos(t) - 5 * Math.cos(2 * t) - 2 * Math.cos(3 * t) - Math.cos(4 * t)
    points.push([x / 17, -y / 17])
  }
  return points
}

function star() {
  const corners = []
  for (let i = 0; i <= 10; i++) {
    const angle = -Math.PI / 2 + (i * Math.PI) / 5
    const r = i % 2 === 0 ? 1 : 0.42
    corners.push([Math.cos(angle) * r, Math.sin(angle) * r])
  }
  return densify(corners, 8)
}

function circle() {
  const points = []
  for (let i = 0; i <= 64; i++) {
    const angle = -Math.PI / 2 + (i / 64) * Math.PI * 2
    points.push([Math.cos(angle), Math.sin(angle)])
  }
  return points
}

function wave() {
  const points = []
  for (let i = 0; i <= 60; i++) {
    const x = -1.2 + (i / 60) * 2.4
    points.push([x, Math.sin((i / 60) * Math.PI * 3) * 0.45])
  }
  return points
}

// 꼭짓점 사이에 점을 채움 (그리는 애니메이션이 고르게 보이도록)
function densify(corners, steps) {
  const points = []
  for (let i = 1; i < corners.length; i++) {
    const [ax, ay] = corners[i - 1]
    const [bx, by] = corners[i]
    for (let s = 0; s < steps; s++) points.push([ax + ((bx - ax) * s) / steps, ay + ((by - ay) * s) / steps])
  }
  points.push(corners[corners.length - 1])
  return points
}

/** 모양을 화면 가운데에 맞춰 px 좌표로 (size: 모양 지름 px) */
export function shapeToScreen(shape, { width, height, size }) {
  const scale = size / 2
  return shape.points().map(([x, y]) => [width / 2 + x * scale, height / 2 + y * scale])
}

/** 그린 선 길이 (px) */
export function screenLength(points) {
  let sum = 0
  for (let i = 1; i < points.length; i++) sum += Math.hypot(points[i][0] - points[i - 1][0], points[i][1] - points[i - 1][1])
  return sum
}

/** 점이 너무 많으면 고르게 줄임 (서버로 보내는 양을 줄이려고) */
export function thin(points, max = 400) {
  if (points.length <= max) return points
  const step = (points.length - 1) / (max - 1)
  return Array.from({ length: max }, (_, i) => points[Math.round(i * step)])
}

/** 지도 컨테이너 안 px 좌표 → [위도, 경도] */
export function screenToLatLng(map, points) {
  const projection = map.getProjection()
  return points.map(([x, y]) => {
    const latLng = projection.coordsFromContainerPoint(new kakao.maps.Point(x, y))
    return [Number(latLng.getLat().toFixed(6)), Number(latLng.getLng().toFixed(6))]
  })
}

/** 그린 선의 작은 미리보기 SVG path (결과 카드에 쓰는 낙서 모양) */
export function doodleSvgPath(latLngs, size = 56, pad = 6) {
  const lats = latLngs.map((p) => p[0])
  const lngs = latLngs.map((p) => p[1])
  const cos = Math.cos((((Math.min(...lats) + Math.max(...lats)) / 2) * Math.PI) / 180)
  const xs = lngs.map((v) => v * cos)
  const [minX, maxX, minY, maxY] = [Math.min(...xs), Math.max(...xs), Math.min(...lats), Math.max(...lats)]
  const scale = (size - pad * 2) / Math.max(maxX - minX, maxY - minY, 1e-6)
  const offX = (size - (maxX - minX) * scale) / 2
  const offY = (size - (maxY - minY) * scale) / 2
  return latLngs
    .map(([lat], i) => `${i ? 'L' : 'M'}${(offX + (xs[i] - minX) * scale).toFixed(1)} ${(offY + (maxY - lat) * scale).toFixed(1)}`)
    .join(' ')
}
