export const STATUS = {
  FILED: { label: "접수", tone: "gray" },
  CONSULTING: { label: "상담 중", tone: "blue" },
  ARGUING: { label: "변론 중", tone: "amber" },
  DELIBERATING: { label: "배심원 심리", tone: "red" },
  JUDGING: { label: "판결 작성 중", tone: "amber" },
  SENTENCED: { label: "선고", tone: "ink" },
  RECESS: { label: "휴정", tone: "gray" },
  CLOSED: { label: "재판 종료", tone: "gray" },
};

export const RULING = { P: "원고 승", D: "피고 승", SETTLE: "화해 권고" };
export const SIDE = { P: "원고", D: "피고" };
export const ROUND = { 1: "모두진술", 2: "반박", 3: "최종변론" };
export const CATEGORIES = [
  "생활",
  "연애",
  "직장",
  "음식",
  "돈",
  "가족",
  "친구",
  "이웃",
];

/** 비회원에게 서버가 붙이는 "원고-1a2b3c4d" 같은 이름은 사람이 읽기 좋게 바꿉니다. */
export function personName(nickname) {
  return (nickname || "").replace(/^(원고|피고)-[0-9a-f]{8}$/, "익명의 $1");
}

export function statusLabel(s) {
  return STATUS[s]?.label || s;
}

export function rulingLabel(r) {
  return RULING[r] || "-";
}

const pad = (n) => String(n).padStart(2, "0");

export function formatDate(v, withTime = false) {
  if (!v) return "";
  const d = new Date(v);
  const date = `${d.getFullYear()}. ${d.getMonth() + 1}. ${d.getDate()}.`;
  return withTime
    ? `${date} ${pad(d.getHours())}:${pad(d.getMinutes())}`
    : date;
}

/** "3분 전", "어제" 처럼 */
export function timeAgo(v) {
  if (!v) return "";
  const diff = (Date.now() - new Date(v).getTime()) / 1000;
  if (diff < 60) return "방금";
  if (diff < 3600) return `${Math.floor(diff / 60)}분 전`;
  if (diff < 86400) return `${Math.floor(diff / 3600)}시간 전`;
  if (diff < 86400 * 7) return `${Math.floor(diff / 86400)}일 전`;
  return formatDate(v);
}

/** 마감까지 남은 시간 - 지났으면 "마감" */
export function remaining(v) {
  if (!v) return "";
  const diff = (new Date(v).getTime() - Date.now()) / 1000;
  if (diff <= 0) return "마감";
  const h = Math.floor(diff / 3600);
  const m = Math.floor((diff % 3600) / 60);
  if (h >= 48) return `${Math.floor(h / 24)}일 남음`;
  return h > 0 ? `${h}시간 ${m}분 남음` : `${m}분 남음`;
}

export function percent(part, total) {
  return total ? Math.round((part / total) * 100) : 0;
}
