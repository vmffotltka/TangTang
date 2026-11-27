/**
 * 공통 - 서버 설정 읽기, 서버 API 호출(apiFetch), localStorage 헬퍼
 *
 * navbar / footer / 로그인 모달은 서버(JSP include)가 그립니다.
 * JSP 의 <div id="app-config"> 에 컨텍스트 경로, 카카오맵 키, 로그인 사용자가 data-* 로 들어 있습니다.
 */

const APP = (() => {
  const { root = '', kakaoKey = '', userId = '', userName = '', userRole = '' } = document.getElementById('app-config')?.dataset ?? {};
  return {
    root,
    kakaoKey,
    user: userId ? { id: userId, name: userName, role: userRole } : null,
  };
})();

// 카카오맵 SDK 로더(tourapi.js)가 쓰는 설정. 공공데이터 인증키는 서버에만 있습니다.
const CONFIG = { KAKAO_MAP_KEY: APP.kakaoKey };

const APP_ROOT = APP.root;

// 페이지 이동 경로: pageUrl('/plan'), pageUrl('/board/list?type=notice')
function pageUrl(path) {
  return `${APP_ROOT}${path}`;
}

// localStorage 키 - 작성 중인 여행계획만 브라우저에 둡니다. (회원·게시글·계획·핫플은 서버 DB)
const STORAGE_KEYS = {
  PLAN_DRAFT: 'enjoytrip.planDraft', // 작성 중인 여행계획 (관광지 페이지에서 담은 여행지 포함)
};

const AppStorage = {
  get(key, fallback = null) {
    try {
      const value = localStorage.getItem(key);
      return value === null ? fallback : JSON.parse(value);
    } catch {
      return fallback;
    }
  },
  set(key, value) {
    localStorage.setItem(key, JSON.stringify(value));
  },
  remove(key) {
    localStorage.removeItem(key);
  },
};

function getLoginUser() {
  return APP.user;
}

function isLoggedIn() {
  return APP.user !== null;
}

/**
 * 서버 API 호출 → JSON. 실패하면 서버가 보낸 message 로 Error 를 던집니다. (error.status, error.data)
 * body: FormData(파일 업로드) / URLSearchParams(폼) / 그 외 객체(JSON)
 */
async function apiFetch(path, { method = 'GET', params, body } = {}) {
  const query = params
    ? `?${new URLSearchParams(Object.entries(params).filter(([, v]) => v !== undefined && v !== null && v !== ''))}`
    : '';
  const options = { method, headers: { Accept: 'application/json' } };
  if (body instanceof FormData || body instanceof URLSearchParams) {
    options.body = body;
  } else if (body !== undefined) {
    options.headers['Content-Type'] = 'application/json';
    options.body = JSON.stringify(body);
  }

  let res;
  try {
    res = await fetch(pageUrl(path) + query, options);
  } catch {
    throw new Error('서버에 연결하지 못했습니다. 잠시 후 다시 시도해주세요.');
  }
  const data = await res.json().catch(() => null);
  if (!res.ok) {
    const error = new Error(data?.message ?? `요청을 처리하지 못했습니다. (${res.status})`);
    error.status = res.status;
    error.data = data;
    throw error;
  }
  return data;
}

// 사용자/API 데이터를 innerHTML 에 넣을 때는 반드시 escapeHtml 을 거칩니다.
function escapeHtml(value) {
  const map = { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' };
  return String(value ?? '').replace(/[&<>"']/g, (ch) => map[ch]);
}

// 로컬 기준 YYYY-MM-DD (toISOString 은 UTC 라 오전 9시 전엔 하루 밀립니다)
function toDateString(date = new Date()) {
  const pad = (n) => String(n).padStart(2, '0');
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
}
