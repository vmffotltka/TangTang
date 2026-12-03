// 작성 중인 여행계획 - 관광지 화면에서 담은 곳이 여행계획 화면에 바로 보이도록 브라우저(localStorage)에 둠
// ('일정 저장'을 누르면 서버 DB 에 저장) - 키는 기존 화면과 같아 담아 둔 목록이 그대로 이어짐
export const PLAN_DRAFT_KEY = 'enjoytrip.planDraft'

const EMPTY = { editingPlanId: null, title: '', startDate: '', endDate: '', budget: '', memo: '', places: [] }

export function getPlanDraft() {
  try {
    const draft = JSON.parse(localStorage.getItem(PLAN_DRAFT_KEY))
    return draft && Array.isArray(draft.places) ? { ...EMPTY, ...draft } : { ...EMPTY, places: [] }
  } catch {
    return { ...EMPTY, places: [] }
  }
}

export function savePlanDraft(draft) {
  localStorage.setItem(PLAN_DRAFT_KEY, JSON.stringify(draft))
}

export function isInPlanDraft(contentId) {
  return getPlanDraft().places.some((p) => p.contentId === contentId)
}

/** 작성 중인 여행계획 끝에 추가하고, 담긴 여행지 수를 돌려줌 */
export function addToPlanDraft({ contentId, title, addr, image, lat, lng }) {
  const draft = getPlanDraft()
  if (!draft.places.some((p) => p.contentId === contentId)) {
    draft.places.push({ contentId, title, addr, image, lat, lng, day: draft.places.at(-1)?.day ?? 1 })
    savePlanDraft(draft)
  }
  return draft.places.length
}
