/** 분야별 대표 색 - 사건 카드의 방 벽 색과 맞춥니다 (모르는 분야는 생활) */
const COLORS = {
  생활: "#2f5c4a",
  연애: "#8e4a5c",
  직장: "#34506e",
  음식: "#a0573a",
  돈: "#75612a",
  가족: "#6c4a36",
  친구: "#2b6a6d",
  이웃: "#874a3b",
};

export function categoryColor(name) {
  return COLORS[name] || COLORS.생활;
}
