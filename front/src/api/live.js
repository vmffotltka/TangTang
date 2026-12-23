import http, { API_BASE_URL } from "./http";

/** 라이브 배심 (발표장 QR 투표). 투표는 기존 사건 투표 API 를 그대로 씁니다. */
export const createLive = () => http.post("/live");
export const openLiveCase = (code, caseId) =>
  http.post(`/live/${code}/open`, { caseId });
export const closeLive = (code) => http.post(`/live/${code}/close`);
export const joinLive = (code, name) =>
  http.post(`/live/${code}/join`, { name }, { skipAuthReset: true });
export const getLive = (code) => http.get(`/live/${code}`);
export const myLiveScore = (code) => http.get(`/live/${code}/me`);
export const castVote = (caseId, choice, opinion) =>
  http.post(`/cases/${caseId}/votes`, { choice, opinion });
export const deliberatingCases = () =>
  http.get("/cases", {
    params: { type: "PUBLIC", status: "DELIBERATING", size: 50, page: 1 },
  });

/** 실시간 상태 (SSE) - 끊기면 브라우저가 알아서 다시 붙습니다. 반환: 닫기 */
export function watchLive(code, onState, onError) {
  return watchState(`/live/${code}/stream`, onState, onError);
}

export function watchComments(id, onState, onError) {
  return watchState(`/cases/${id}/comments/stream`, onState, onError);
}

function watchState(path, onState, onError) {
  const es = new EventSource(`${API_BASE_URL}${path}`);
  es.addEventListener("state", (e) => onState(JSON.parse(e.data)));
  es.onerror = () => onError?.(es.readyState);
  return () => es.close();
}

export const CHOICES = [
  { key: "P", label: "원고 승", short: "원고", hint: "원고 말이 맞아요" },
  {
    key: "D",
    label: "피고 승",
    short: "피고",
    hint: "피고 쪽 사정이 더 이해돼요",
  },
  {
    key: "SETTLE",
    label: "화해 권고",
    short: "화해",
    hint: "서로 한 발씩 양보하면 좋겠어요",
  },
];
export const choiceLabel = (key) =>
  CHOICES.find((c) => c.key === key)?.label || "-";
