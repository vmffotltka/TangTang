/**
 * 시도 / 구군 데이터 (법정동 코드)
 * 회원가입 모달 / 마이페이지 / 지역별 관광지 / 충전소 / 관광지 등록에서 함께 쓰는 공통 모듈
 *
 * - 시도: 서버 /api/regions (DB sido 테이블) - 화면에 목록을 따로 두지 않아 DB 가 바뀌면 그대로 반영
 * - 구군: 서버 /api/regions/{시도}/guguns (DB gugun 테이블, data-init.sql 로 전국 269개) 후 sessionStorage 캐시
 * 두 함수 모두 [{ code, name }] 형태의 배열을 resolve 합니다.
 */

// 행정구역 개편 전 코드 → 지금 코드 (카카오 지도 법정동 코드가 예전 코드로 올 때)
// 광주(29)·전남(46) → 전남광주통합특별시(12), 강원(42) → 51, 전북(45) → 52
const LEGACY_SIDO_CODES = { 29: '12', 46: '12', 42: '51', 45: '52' };

let sidoListRequest = null;
async function getSidoList() {
  sidoListRequest ??= cachedList('enjoytrip.sido', () => apiFetch('/api/regions')).catch((e) => {
    sidoListRequest = null;
    throw e;
  });
  return sidoListRequest;
}

async function cachedList(cacheKey, loader) {
  try {
    const cached = sessionStorage.getItem(cacheKey);
    if (cached) return JSON.parse(cached);
  } catch {
    // 캐시를 못 읽으면 서버로 조회
  }
  const list = await loader();
  try {
    if (list.length > 0) sessionStorage.setItem(cacheKey, JSON.stringify(list));
  } catch {
    // 캐시 저장 실패는 무시
  }
  return list;
}

async function getGugunList(sidoCode) {
  if (!sidoCode) return [];

  return cachedList(`enjoytrip.gugun.${sidoCode}`, () => apiFetch(`/api/regions/${encodeURIComponent(sidoCode)}/guguns`));
}

// <select> 에 옵션 채우기
function fillSelect(select, items, placeholder) {
  select.innerHTML = `<option value="">${placeholder}</option>`;
  items.forEach(({ code, name }) => {
    select.add(new Option(name, code));
  });
}
