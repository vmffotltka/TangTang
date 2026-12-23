import http from "./http";

// PUBLIC: 오늘의 사건과, 양쪽이 공개에 동의한 재판. 비공개 재판은 목록에 섞지 않습니다.
export async function getPublicPreview(limit = 3) {
  const result = await http.get("/cases", {
    params: { type: "PUBLIC", size: limit, page: 1, sort: "activeFirst" },
  });
  return result.items || [];
}
export function getPublicCases(params = {}) {
  return http.get("/cases", { params: { ...params, type: "PUBLIC" } });
}
export async function getMyCases() {
  const page = await http.get("/members/me");
  return page.cases || [];
}
export function caseDestination(c, mine = false) {
  if (c.type === "CONSULT") return `/consultations/${c.caseId}`;
  if (c.status === "SENTENCED") return `/cases/${c.caseId}/verdict`;
  if (mine && c.status === "CLOSED") return `/cases/${c.caseId}/room`;
  if (mine && ["FILED", "CONSULTING"].includes(c.status))
    return `/cases/${c.caseId}/room`;
  return `/cases/${c.caseId}`;
}
export function caseAction(c) {
  if (c.type === "CONSULT")
    return c.status === "CLOSED" ? "상담 기록 보기" : "상담 이어가기";
  if (c.status === "CLOSED") return "재판 기록 보기";
  if (c.status === "SENTENCED") return "판결문 보기";
  if (["FILED", "CONSULTING"].includes(c.status)) return "준비 이어가기";
  return "재판 입장하기";
}
