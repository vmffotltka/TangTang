/**
 * 관광지 데이터(서버 API) + 카카오맵 공통
 *
 * 관광지 조회는 모두 서버(AttractionController)를 거칩니다. TourAPI 인증키는 서버에만 있습니다.
 * - 지역별 조회: 서버 DB (처음 조회하는 지역은 서버가 TourAPI 에서 수집해 저장)
 * - 위치 기반·검색·상세·관광사진: 서버가 TourAPI 를 호출하고 결과를 잠시 캐시
 * 응답 모양은 Web Front PJT 에서 쓰던 것과 같아서 지도 화면 코드(map-ui.js, attraction.js)는 그대로입니다.
 */

// 콘텐츠 타입 ID (F102: 관광지/숙박/음식점, F103: 문화시설/공연/여행코스/쇼핑)
const CONTENT_TYPES = {
  12: '관광지',
  14: '문화시설',
  15: '축제공연행사',
  25: '여행코스',
  28: '레포츠',
  32: '숙박',
  38: '쇼핑',
  39: '음식점',
};

const TOUR_API_PAGE_SIZE = 100;
const TOUR_API_MAX_ITEMS = 300; // 서버가 한 번에 돌려주는 최대 건수

const DEFAULT_CENTER = { lat: 37.5665, lng: 126.978 }; // 서울시청

function hasConfig() {
  return typeof CONFIG !== 'undefined';
}

// 좌표가 없거나 국내 범위를 벗어난 데이터 제외 (공유 링크 검사에도 사용)
function hasPosition({ lat, lng }) {
  return lat >= 33 && lat <= 39 && lng >= 124 && lng <= 132;
}

/* ---------- 관광지 (서버 API) ---------- */
// 모두 { items, totalCount, isTruncated, skipped } 를 돌려줍니다.

// 지역 기반 관광정보 조회 - F101 ~ F103
function fetchAttractions({ sidoCode, gugunCode, contentTypeId }, maxItems) {
  return apiFetch('/api/attractions', { params: { sido: sidoCode, gugun: gugunCode, type: contentTypeId, max: maxItems } });
}

// 위치 기반 관광정보 조회 (지도 중심 반경 radius m 안, 가까운 순)
function fetchNearbyAttractions({ lat, lng, radius, contentTypeId }, maxItems) {
  return apiFetch('/api/attractions/nearby', {
    params: { lat: lat.toFixed(6), lng: lng.toFixed(6), radius: Math.round(radius), type: contentTypeId, max: maxItems },
  });
}

// 반경 안 여행코스 (여행코스는 대부분 지역 코드가 없어 서버가 전국 목록을 받아 두고 좌표로 고름)
function fetchCoursesNear({ lat, lng, radius }, maxItems = TOUR_API_PAGE_SIZE) {
  return apiFetch('/api/attractions/courses', {
    params: { lat: lat.toFixed(6), lng: lng.toFixed(6), radius: Math.round(radius), max: maxItems },
  });
}

// 키워드 검색 - 서버가 '이름 일치 → 검색어로 시작 → 나머지' 순으로 정렬해 줌
function searchAttractions(keyword) {
  return apiFetch('/api/attractions/search', { params: { keyword } });
}

const detailCache = new Map();

// 관광지 상세 (개요, 홈페이지, 추가 사진)
function fetchAttractionDetail(contentId) {
  if (!detailCache.has(contentId)) {
    const request = apiFetch(`/api/attractions/${encodeURIComponent(contentId)}`);
    detailCache.set(contentId, request);
    request.catch(() => detailCache.delete(contentId)); // 실패하면 다음에 다시 시도
  }
  return detailCache.get(contentId);
}

const galleryCache = new Map();

// 키워드(예: '부산 해운대구')로 관광공사 추천 사진 검색 (F112)
function fetchGalleryPhotos(keyword, limit = 8) {
  const key = `${keyword}.${limit}`;
  if (!galleryCache.has(key)) {
    const request = apiFetch('/api/attractions/gallery', { params: { keyword, limit } });
    galleryCache.set(key, request);
    request.catch(() => galleryCache.delete(key));
  }
  return galleryCache.get(key);
}

/* ---------- 작성 중인 여행계획 (지역별 관광지 ↔ 나의 여행계획) ---------- */
// 작성 중인 여행계획을 localStorage 에 두어, 관광지 페이지에서 담은 곳이 여행계획 페이지에 바로 보이게 합니다.
// '일정 저장'을 누르면 서버 DB 에 저장됩니다.

function toPlanPlace({ contentId, title, addr, image, lat, lng }, day = 1) {
  return { contentId, title, addr, image, lat, lng, day };
}

function getPlanDraft() {
  const empty = { editingPlanId: null, title: '', startDate: '', endDate: '', budget: '', memo: '', places: [] };
  const draft = AppStorage.get(STORAGE_KEYS.PLAN_DRAFT);
  return draft && Array.isArray(draft.places) ? { ...empty, ...draft } : empty;
}

function savePlanDraft(draft) {
  AppStorage.set(STORAGE_KEYS.PLAN_DRAFT, draft);
}

function isInPlanDraft(contentId) {
  return getPlanDraft().places.some((p) => p.contentId === contentId);
}

// 여행지를 작성 중인 여행계획 끝에 추가하고, 담긴 여행지 수를 돌려줌
function addToPlanDraft(attraction) {
  const draft = getPlanDraft();
  if (!draft.places.some((p) => p.contentId === attraction.contentId)) {
    draft.places.push(toPlanPlace(attraction, draft.places.at(-1)?.day ?? 1));
    savePlanDraft(draft);
  }
  return draft.places.length;
}

/* ---------- 카카오맵 ---------- */

// 카카오맵 SDK 동적 로드 → 로드 완료 후 resolve
function loadKakaoMap() {
  return new Promise((resolve, reject) => {
    if (!hasConfig() || !CONFIG.KAKAO_MAP_KEY) {
      return reject(new Error('카카오맵 키가 없습니다. 서버의 config.properties (kakao.js-key) 를 확인하세요.'));
    }
    if (window.kakao && window.kakao.maps) return kakao.maps.load(resolve);

    const script = document.createElement('script');
    script.src = `https://dapi.kakao.com/v2/maps/sdk.js?appkey=${CONFIG.KAKAO_MAP_KEY}&autoload=false&libraries=services,clusterer`;
    script.onload = () => kakao.maps.load(resolve);
    script.onerror = () => reject(new Error('카카오맵을 불러오지 못했습니다. 앱 키와 등록된 사이트 도메인을 확인하세요.'));
    document.head.appendChild(script);
  });
}

// 콘텐츠 유형별 마커 색상 (지역별 관광지, 여행계획 검색 결과 공용)
const MARKER_COLORS = {
  12: '#2e7d32', // 관광지
  14: '#ef6c00', // 문화시설
  15: '#c2185b', // 축제공연행사
  25: '#6a1b9a', // 여행코스
  28: '#00838f', // 레포츠
  32: '#1565c0', // 숙박
  38: '#6d4c41', // 쇼핑
  39: '#d32f2f', // 음식점
};

// 콘텐츠 유형별 아이콘 (Bootstrap Icons 1.11.3, MIT License - 16x16 SVG 내부 도형)
const CONTENT_TYPE_ICONS = {
  12: '<path d="M10.5 8.5a2.5 2.5 0 1 1-5 0 2.5 2.5 0 0 1 5 0"/> <path d="M2 4a2 2 0 0 0-2 2v6a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V6a2 2 0 0 0-2-2h-1.172a2 2 0 0 1-1.414-.586l-.828-.828A2 2 0 0 0 9.172 2H6.828a2 2 0 0 0-1.414.586l-.828.828A2 2 0 0 1 3.172 4zm.5 2a.5.5 0 1 1 0-1 .5.5 0 0 1 0 1m9 2.5a3.5 3.5 0 1 1-7 0 3.5 3.5 0 0 1 7 0"/>',  // 관광지 - camera
  14: '<path d="M8.277.084a.5.5 0 0 0-.554 0l-7.5 5A.5.5 0 0 0 .5 6h1.875v7H1.5a.5.5 0 0 0 0 1h13a.5.5 0 1 0 0-1h-.875V6H15.5a.5.5 0 0 0 .277-.916zM12.375 6v7h-1.25V6zm-2.5 0v7h-1.25V6zm-2.5 0v7h-1.25V6zm-2.5 0v7h-1.25V6zM8 4a1 1 0 1 1 0-2 1 1 0 0 1 0 2M.5 15a.5.5 0 0 0 0 1h15a.5.5 0 1 0 0-1z"/>',  // 문화시설 - bank
  15: '<path d="M5 3a3 3 0 0 1 6 0v5a3 3 0 0 1-6 0z"/> <path d="M3.5 6.5A.5.5 0 0 1 4 7v1a4 4 0 0 0 8 0V7a.5.5 0 0 1 1 0v1a5 5 0 0 1-4.5 4.975V15h3a.5.5 0 0 1 0 1h-7a.5.5 0 0 1 0-1h3v-2.025A5 5 0 0 1 3 8V7a.5.5 0 0 1 .5-.5"/>',  // 축제공연행사 - microphone
  25: '<path d="M7 16h2V6h5a1 1 0 0 0 .8-.4l.975-1.3a.5.5 0 0 0 0-.6L14.8 2.4A1 1 0 0 0 14 2H9v-.586a1 1 0 0 0-2 0V7H2a1 1 0 0 0-.8.4L.225 8.7a.5.5 0 0 0 0 .6l.975 1.3a1 1 0 0 0 .8.4h5z"/>',  // 여행코스 - signpost
  28: '<path d="M4 4.5a.5.5 0 0 1 .5-.5H6a.5.5 0 0 1 0 1v.5h4.14l.386-1.158A.5.5 0 0 1 11 4h1a.5.5 0 0 1 0 1h-.64l-.311.935.807 1.29a3 3 0 1 1-.848.53l-.508-.812-2.076 3.322A.5.5 0 0 1 8 10.5H5.959a3 3 0 1 1-1.815-3.274L5 5.856V5h-.5a.5.5 0 0 1-.5-.5m1.5 2.443-.508.814c.5.444.85 1.054.967 1.743h1.139zM8 9.057 9.598 6.5H6.402zM4.937 9.5a2 2 0 0 0-.487-.877l-.548.877zM3.603 8.092A2 2 0 1 0 4.937 10.5H3a.5.5 0 0 1-.424-.765zm7.947.53a2 2 0 1 0 .848-.53l1.026 1.643a.5.5 0 1 1-.848.53z"/>',  // 레포츠 - bicycle
  32: '<path d="M3 0a1 1 0 0 0-1 1v14a1 1 0 0 0 1 1h3v-3.5a.5.5 0 0 1 .5-.5h3a.5.5 0 0 1 .5.5V16h3a1 1 0 0 0 1-1V1a1 1 0 0 0-1-1zm1 2.5a.5.5 0 0 1 .5-.5h1a.5.5 0 0 1 .5.5v1a.5.5 0 0 1-.5.5h-1a.5.5 0 0 1-.5-.5zm3 0a.5.5 0 0 1 .5-.5h1a.5.5 0 0 1 .5.5v1a.5.5 0 0 1-.5.5h-1a.5.5 0 0 1-.5-.5zm3.5-.5h1a.5.5 0 0 1 .5.5v1a.5.5 0 0 1-.5.5h-1a.5.5 0 0 1-.5-.5v-1a.5.5 0 0 1 .5-.5M4 5.5a.5.5 0 0 1 .5-.5h1a.5.5 0 0 1 .5.5v1a.5.5 0 0 1-.5.5h-1a.5.5 0 0 1-.5-.5zM7.5 5h1a.5.5 0 0 1 .5.5v1a.5.5 0 0 1-.5.5h-1a.5.5 0 0 1-.5-.5v-1a.5.5 0 0 1 .5-.5m2.5.5a.5.5 0 0 1 .5-.5h1a.5.5 0 0 1 .5.5v1a.5.5 0 0 1-.5.5h-1a.5.5 0 0 1-.5-.5zM4.5 8h1a.5.5 0 0 1 .5.5v1a.5.5 0 0 1-.5.5h-1a.5.5 0 0 1-.5-.5v-1a.5.5 0 0 1 .5-.5m2.5.5a.5.5 0 0 1 .5-.5h1a.5.5 0 0 1 .5.5v1a.5.5 0 0 1-.5.5h-1a.5.5 0 0 1-.5-.5zm3.5-.5h1a.5.5 0 0 1 .5.5v1a.5.5 0 0 1-.5.5h-1a.5.5 0 0 1-.5-.5v-1a.5.5 0 0 1 .5-.5"/>',  // 숙박 - building
  38: '<path d="M8 1a2.5 2.5 0 0 1 2.5 2.5V4h-5v-.5A2.5 2.5 0 0 1 8 1m3.5 3v-.5a3.5 3.5 0 1 0-7 0V4H1v10a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V4z"/>',  // 쇼핑 - bag
  39: '<path fill-rule="evenodd" d="M.5 6a.5.5 0 0 0-.488.608l1.652 7.434A2.5 2.5 0 0 0 4.104 16h5.792a2.5 2.5 0 0 0 2.44-1.958l.131-.59a3 3 0 0 0 1.3-5.854l.221-.99A.5.5 0 0 0 13.5 6zM13 12.5a2 2 0 0 1-.316-.025l.867-3.898A2.001 2.001 0 0 1 13 12.5"/> <path d="m4.4.8-.003.004-.014.019a4 4 0 0 0-.204.31 2 2 0 0 0-.141.267c-.026.06-.034.092-.037.103v.004a.6.6 0 0 0 .091.248c.075.133.178.272.308.445l.01.012c.118.158.26.347.37.543.112.2.22.455.22.745 0 .188-.065.368-.119.494a3 3 0 0 1-.202.388 5 5 0 0 1-.253.382l-.018.025-.005.008-.002.002A.5.5 0 0 1 3.6 4.2l.003-.004.014-.019a4 4 0 0 0 .204-.31 2 2 0 0 0 .141-.267c.026-.06.034-.092.037-.103a.6.6 0 0 0-.09-.252A4 4 0 0 0 3.6 2.8l-.01-.012a5 5 0 0 1-.37-.543A1.53 1.53 0 0 1 3 1.5c0-.188.065-.368.119-.494.059-.138.134-.274.202-.388a6 6 0 0 1 .253-.382l.025-.035A.5.5 0 0 1 4.4.8m3 0-.003.004-.014.019a4 4 0 0 0-.204.31 2 2 0 0 0-.141.267c-.026.06-.034.092-.037.103v.004a.6.6 0 0 0 .091.248c.075.133.178.272.308.445l.01.012c.118.158.26.347.37.543.112.2.22.455.22.745 0 .188-.065.368-.119.494a3 3 0 0 1-.202.388 5 5 0 0 1-.253.382l-.018.025-.005.008-.002.002A.5.5 0 0 1 6.6 4.2l.003-.004.014-.019a4 4 0 0 0 .204-.31 2 2 0 0 0 .141-.267c.026-.06.034-.092.037-.103a.6.6 0 0 0-.09-.252A4 4 0 0 0 6.6 2.8l-.01-.012a5 5 0 0 1-.37-.543A1.53 1.53 0 0 1 6 1.5c0-.188.065-.368.119-.494.059-.138.134-.274.202-.388a6 6 0 0 1 .253-.382l.025-.035A.5.5 0 0 1 7.4.8m3 0-.003.004-.014.019a4 4 0 0 0-.204.31 2 2 0 0 0-.141.267c-.026.06-.034.092-.037.103v.004a.6.6 0 0 0 .091.248c.075.133.178.272.308.445l.01.012c.118.158.26.347.37.543.112.2.22.455.22.745 0 .188-.065.368-.119.494a3 3 0 0 1-.202.388 5 5 0 0 1-.252.382l-.019.025-.005.008-.002.002A.5.5 0 0 1 9.6 4.2l.003-.004.014-.019a4 4 0 0 0 .204-.31 2 2 0 0 0 .141-.267c.026-.06.034-.092.037-.103a.6.6 0 0 0-.09-.252A4 4 0 0 0 9.6 2.8l-.01-.012a5 5 0 0 1-.37-.543A1.53 1.53 0 0 1 9 1.5c0-.188.065-.368.119-.494.059-.138.134-.274.202-.388a6 6 0 0 1 .253-.382l.025-.035A.5.5 0 0 1 10.4.8"/>',  // 음식점 - cup
};
const DEFAULT_TYPE_ICON = '<circle cx="8" cy="8" r="4"/>';

// 색상 원 안에 흰색 아이콘 (목록, 범례, 정보창 등 HTML 용)
function typeIconHtml(contentTypeId, { size = 22, title = true } = {}) {
  const color = MARKER_COLORS[contentTypeId] ?? '#555';
  const name = CONTENT_TYPES[contentTypeId] ?? '기타';
  return `<span class="type-icon" style="--type-color:${color};--type-size:${size}px" ${title ? `title="${name}"` : ''} aria-hidden="true">
    <svg viewBox="0 0 16 16" fill="#fff">${CONTENT_TYPE_ICONS[contentTypeId] ?? DEFAULT_TYPE_ICON}</svg></span>`;
}

// 아이콘 + 유형 이름 배지 (정보창, 상세보기)
function typeBadgeHtml(contentTypeId) {
  return `<span class="type-badge" style="--type-color:${MARKER_COLORS[contentTypeId] ?? '#555'}">
    ${typeIconHtml(contentTypeId, { size: 18, title: false })}${CONTENT_TYPES[contentTypeId] ?? '기타'}</span>`;
}

const markerImages = {};

// '#rrggbb' 색을 흰색과 섞어 밝게 (amount 0~1)
function lightenColor(hex, amount) {
  const value = parseInt(hex.slice(1), 16);
  const mix = (shift) => Math.round(((value >> shift) & 255) + (255 - ((value >> shift) & 255)) * amount);
  return `#${[16, 8, 0].map((shift) => mix(shift).toString(16).padStart(2, '0')).join('')}`;
}

// 핀 모양 마커 SVG: 위→아래 그라데이션, 흰 테두리, 그림자, 바닥 그림자, 가운데 흰 아이콘
// (viewBox 36x48 에서 핀 끝은 (18, 44.5))
const PIN_TIP_Y = 44.5 / 48;

function pinSvg(color, iconMarkup, { width, height }) {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 36 48">
    <defs>
      <linearGradient id="g" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="${lightenColor(color, 0.22)}"/><stop offset="1" stop-color="${color}"/>
      </linearGradient>
      <filter id="s" x="-40%" y="-20%" width="180%" height="150%">
        <feDropShadow dx="0" dy="2" stdDeviation="1.6" flood-color="#0f172a" flood-opacity="0.35"/>
      </filter>
    </defs>
    <ellipse cx="18" cy="45.2" rx="5.5" ry="1.8" fill="#0f172a" opacity="0.22"/>
    <path filter="url(#s)" fill="url(#g)" stroke="#fff" stroke-width="2"
      d="M18 2.5C9.9 2.5 3.5 8.9 3.5 16.9c0 10.4 12.6 24.8 13.4 25.7a1.5 1.5 0 0 0 2.2 0c.8-.9 13.4-15.3 13.4-25.7C32.5 8.9 26.1 2.5 18 2.5z"/>
    <circle cx="18" cy="16.6" r="10" fill="#fff" opacity="0.16"/>
    <g transform="translate(11 9.6) scale(0.875)" fill="#fff">${iconMarkup}</g>
  </svg>`;
}

function pinMarkerImage(svg, width, height) {
  return new kakao.maps.MarkerImage(
    `data:image/svg+xml;charset=utf-8,${encodeURIComponent(svg)}`,
    new kakao.maps.Size(width, height),
    { offset: new kakao.maps.Point(width / 2, Math.round(height * PIN_TIP_Y)) }
  );
}

// 콘텐츠 유형 색상 핀 + 흰색 아이콘 마커 이미지. large: 선택된 마커처럼 크게
// small: 주변 관광지처럼 보조로 보여줄 때 (작게)
function getMarkerImage(contentTypeId, { large = false, small = false } = {}) {
  const size = large ? 'large' : small ? 'small' : 'normal';
  const key = `${contentTypeId}.${size}`;
  if (!markerImages[key]) {
    const [width, height] = { large: [45, 60], small: [25, 33], normal: [33, 44] }[size];
    const color = MARKER_COLORS[contentTypeId] ?? '#555555';
    markerImages[key] = pinMarkerImage(
      pinSvg(color, CONTENT_TYPE_ICONS[contentTypeId] ?? DEFAULT_TYPE_ICON, { width, height }),
      width,
      height
    );
  }
  return markerImages[key];
}

// 가까운 마커를 묶은 클러스터 모양 (개수가 많을수록 크고 진하게)
const CLUSTER_STYLES = [
  { size: 40, bg: 'rgba(20, 184, 166, 0.88)' },
  { size: 48, bg: 'rgba(14, 116, 144, 0.9)' },
  { size: 56, bg: 'rgba(21, 94, 117, 0.92)' },
].map(({ size, bg }) => ({
  width: `${size}px`,
  height: `${size}px`,
  lineHeight: `${size - 6}px`,
  background: bg,
  border: '3px solid rgba(255, 255, 255, 0.9)',
  borderRadius: '50%',
  boxShadow: '0 0 0 6px rgba(14, 116, 144, 0.18), 0 6px 14px rgba(15, 23, 42, 0.3)',
  color: '#fff',
  fontFamily: 'Pretendard Variable, Pretendard, sans-serif',
  fontSize: '14px',
  fontWeight: '800',
  textAlign: 'center',
}));

// 지도 앱 레이아웃: navbar 를 뺀 화면 높이를 CSS 변수로 (지도·패널이 한 화면에 들어오도록)
function initMapAppLayout(getMap) {
  const update = () => {
    const header = document.getElementById('header');
    document.documentElement.style.setProperty('--header-h', `${header?.offsetHeight ?? 56}px`);
    getMap()?.relayout();
  };
  update();
  window.addEventListener('resize', update);
}

// 좁은 화면(패널과 지도가 위아래로 쌓이는 레이아웃)인지
function isStackedLayout() {
  return window.matchMedia('(max-width: 991.98px)').matches;
}

// 지도 생성 (확대/축소, 지도/스카이뷰 컨트롤 포함)
function createMap(container, { lat, lng, level = 8 } = { ...DEFAULT_CENTER }) {
  const map = new kakao.maps.Map(container, {
    center: new kakao.maps.LatLng(lat, lng),
    level,
  });
  map.addControl(new kakao.maps.MapTypeControl(), kakao.maps.ControlPosition.TOPRIGHT);
  map.addControl(new kakao.maps.ZoomControl(), kakao.maps.ControlPosition.RIGHT);
  return map;
}

// 코드로 지도를 옮기거나 확대한 시각 - '이 지도에서 다시 찾기'는 사용자가 직접 움직였을 때만 보여줌
let lastProgrammaticMove = 0;

function markProgrammaticMove() {
  lastProgrammaticMove = Date.now();
}

function isProgrammaticMove() {
  return Date.now() - lastProgrammaticMove < 1500;
}

// 좌표 목록이 모두 보이도록 지도 범위 조정 (한 곳뿐이면 그곳을 가운데로 확대)
// padding: [위, 오른쪽, 아래, 왼쪽] 여백(px) - 지도 위에 떠 있는 검색창 등이 가리는 만큼
function fitMapBounds(map, positions, { padding = [40, 40, 40, 40] } = {}) {
  if (positions.length === 0) return;
  markProgrammaticMove();
  if (positions.length === 1) {
    map.setLevel(4);
    map.setCenter(positions[0]);
    return;
  }
  const bounds = new kakao.maps.LatLngBounds();
  positions.forEach((p) => bounds.extend(p));
  map.setBounds(bounds, ...padding);
}

function showMapError(container, message) {
  container.innerHTML = `
    <div class="h-100 d-flex align-items-center justify-content-center bg-light text-center p-3">
      <p class="text-danger mb-0">${escapeHtml(message)}</p>
    </div>`;
}
