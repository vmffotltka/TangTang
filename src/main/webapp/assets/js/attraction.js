/**
 * 지역별 관광지 (F101, F102, F103)
 * 담당: 현서님
 *
 * - 처음 들어오면 지도 중심 주변 관광지를 보여주고, 지도를 옮긴 뒤 '이 지도에서 다시 찾기'로 다시 조회
 * - 시도/구군으로 지역 조회, 지도 위 검색창으로 관광지 이름 검색
 * - 콘텐츠 유형 버튼(여러 개 선택 가능)으로 원하는 유형만 보기. 아무것도 고르지 않으면 전체
 * 지도에는 콘텐츠 유형별 색상·아이콘 마커(가까운 마커는 클러스터로 묶음), 왼쪽 패널에는 목록/추천 사진 탭.
 * 마커·목록·검색 결과를 누르면 관광지 카드가 열리고, 카드에서 상세보기와 여행계획에 추가(F104 연동)를 할 수 있습니다.
 * (카드·상세보기·검색창·다시 찾기 버튼은 map-ui.js 공통 모듈)
 */

const CLUSTER_MIN_LEVEL = 6; // 이 레벨(축척)부터 가까운 마커를 묶어서 표시
const START_LEVEL = 5; // 첫 화면 축척 (마커 아이콘이 묶이지 않고 보이는 정도)

let map = null;
let geocoder = null;
let clusterer = null;
let searchHere = null;
let markers = [];
let attractions = [];
let galleryPhotos = []; // 추천 사진 (크게 보기용)
const resultCache = new Map(); // 같은 조건 재조회 시 API 호출 절약
const selectedTypes = new Set(); // 고른 콘텐츠 유형 (비어 있으면 전체)
let lastQuery = null; // 마지막 조회 조건 { mode: 'nearby' | 'region', params, label } - 유형 버튼을 바꾸면 다시 조회
let queryToken = 0;
let chargerLayer = null; // 범례의 '전기차 충전소' 스위치 (charger-layer.js)

function setChargerVisible(visible) {
  setLegendItemVisible('charger', visible);
  chargerLayer?.setVisible(visible);
}

/* ---------- 콘텐츠 유형 버튼 (여러 개 선택) ---------- */

function renderTypeFilter() {
  document.getElementById('type-filter').innerHTML = [
    '<button type="button" class="type-chip type-chip-all" data-type="" aria-pressed="true">전체</button>',
    ...Object.keys(CONTENT_TYPES).map((id) => `
      <button type="button" class="type-chip" data-type="${id}" aria-pressed="false" style="--type-color:${MARKER_COLORS[id]}">
        ${typeIconHtml(id, { size: 18, title: false })}${CONTENT_TYPES[id]}
      </button>`),
  ].join('');
}

function updateTypeFilter() {
  document.querySelectorAll('#type-filter [data-type]').forEach((chip) => {
    const type = chip.dataset.type;
    chip.setAttribute('aria-pressed', String(type === '' ? selectedTypes.size === 0 : selectedTypes.has(type)));
  });
}

// '전체' → 선택 해제, 유형 → 켜고 끄기. 전부 켜면 '전체'와 같으므로 해제
function handleTypeFilterClick(event) {
  const chip = event.target.closest('[data-type]');
  if (!chip) return;
  const type = chip.dataset.type;
  if (type === '') selectedTypes.clear();
  else if (selectedTypes.has(type)) selectedTypes.delete(type);
  else selectedTypes.add(type);
  if (selectedTypes.size === Object.keys(CONTENT_TYPES).length) selectedTypes.clear();

  updateTypeFilter();
  if (lastQuery) runQuery({ fit: lastQuery.mode === 'region' });
}

function selectedTypeLabel() {
  return selectedTypes.size === 0 ? '관광정보' : [...selectedTypes].map((id) => CONTENT_TYPES[id]).join('·');
}

// 같은 조건은 캐시에서
async function cachedFetch(fetchFn, params, maxItems) {
  const key = JSON.stringify([fetchFn.name, params, maxItems]);
  if (!resultCache.has(key)) {
    const request = fetchFn(params, maxItems);
    resultCache.set(key, request);
    request.catch(() => resultCache.delete(key));
  }
  return resultCache.get(key);
}

// 고른 유형만 조회. API 는 유형을 하나씩만 받으므로 여러 개면 유형별로 나눠 조회해서 합침
// 여행코스(25)는 TourAPI 데이터의 95% 가 지역 코드 없이 좌표만 있어서 지역·위치 조회로는 거의 나오지 않음.
// 그래서 여행코스만 따로 courseArea(지역 중심 또는 지도 중심 반경) 안에서 찾음 (tourapi.js fetchCoursesNear)
const COURSE_TYPE = '25';

async function fetchByTypes(fetchFn, params, courseArea = null) {
  const types = [...selectedTypes];
  const jobs = [];
  if (types.length === 0) {
    jobs.push([fetchFn, { ...params, contentTypeId: '' }, undefined]);
    if (courseArea) jobs.push([fetchCoursesNear, courseArea, TOUR_API_PAGE_SIZE]);
  } else {
    const perType = types.length === 1 ? TOUR_API_MAX_ITEMS : TOUR_API_PAGE_SIZE;
    types.forEach((type) => {
      if (type === COURSE_TYPE && courseArea) jobs.push([fetchCoursesNear, courseArea, perType]);
      else jobs.push([fetchFn, { ...params, contentTypeId: type }, perType]);
    });
  }

  const results = await Promise.all(jobs.map(([fn, jobParams, max]) => cachedFetch(fn, jobParams, max)));
  const seen = new Set();
  return {
    items: results.flatMap((r) => r.items).filter((a) => !seen.has(a.contentId) && seen.add(a.contentId)),
    totalCount: results.reduce((sum, r) => sum + r.totalCount, 0),
    isTruncated: results.some((r) => r.isTruncated),
    skipped: results.reduce((sum, r) => sum + r.skipped, 0),
  };
}

// lastQuery 조건 + 고른 유형으로 조회해서 지도·목록에 표시
async function runQuery({ fit }) {
  const query = lastQuery;
  const token = ++queryToken;
  const button = document.getElementById('btn-search');
  button.disabled = true;
  setSummary('조회 중입니다...');

  try {
    const isNearby = query.mode === 'nearby';
    const result = await fetchByTypes(isNearby ? fetchNearbyAttractions : fetchAttractions, query.params, query.courseArea);
    if (token !== queryToken) return; // 그사이 다른 조건으로 다시 조회함

    // 유형별로 나눠 받은 결과를 합쳤으므로 다시 정렬 (지도 주변: 가까운 순, 지역: 이름순)
    const items = [...result.items].sort(isNearby ? (a, b) => a.dist - b.dist : (a, b) => a.title.localeCompare(b.title, 'ko'));
    showResults({ ...result, items }, {
      fit,
      label: `${query.label} ${selectedTypeLabel()}`,
      truncatedHint: isNearby ? '가까운 곳부터 보여줘요. 지도를 확대하면 더 자세히 볼 수 있어요.' : '구군이나 콘텐츠 유형으로 범위를 좁혀보세요.',
    });
    searchHere?.markSearched();
  } catch (e) {
    console.error(e);
    if (token === queryToken) setSummary(e.message, true);
  } finally {
    if (token === queryToken) button.disabled = false;
  }
}

function clearMarkers() {
  closePlaceCard();
  clusterer?.clear();
  markers = [];
}

// 조회 결과로 마커 표시 (기존 마커 제거 후 다시 그리기). fit: 결과가 모두 보이게 지도 맞춤
function renderMarkers(list, { fit = true } = {}) {
  if (!map) return;
  clearMarkers();

  markers = list.map((attraction) => {
    const marker = new kakao.maps.Marker({
      position: new kakao.maps.LatLng(attraction.lat, attraction.lng),
      title: attraction.title,
      image: getMarkerImage(attraction.contentTypeId),
    });
    kakao.maps.event.addListener(marker, 'click', () => openCard(attraction));
    return marker;
  });
  clusterer.addMarkers(markers);

  if (fit) fitMapBounds(map, markers.map((m) => m.getPosition()), { padding: [mapTopPadding(), 50, 50, 50] });
}

/* ---------- 관광지 카드 · 여행계획에 추가 (F104 연동) ---------- */

function planAction(attraction) {
  return {
    label: '여행계획에 추가',
    doneLabel: '✓ 여행계획에 담김',
    isDone: () => isInPlanDraft(attraction.contentId),
    onClick: () => addToPlan(attraction),
  };
}

function addToPlan(attraction) {
  const count = addToPlanDraft(attraction);
  document.getElementById('plan-toast-message').textContent =
    `'${attraction.title}'을(를) 여행계획에 담았어요. (총 ${count}곳)`;
  bootstrap.Toast.getOrCreateInstance(document.getElementById('plan-toast')).show();
}

// 마커·목록·검색 결과 공통: 그곳으로 이동해서 카드 열기
// (목록에서 연 경우 마커가 클러스터에 묶여 있을 수 있으므로 마커가 보이는 축척까지 확대)
function openCard(attraction, { large = false } = {}) {
  if (!map) return openAttractionDetail(attraction, { action: planAction(attraction) });
  openPlaceCard(map, attraction, { actions: [planAction(attraction)], large });
  focusOnMap(map, new kakao.maps.LatLng(attraction.lat, attraction.lng), { maxLevel: CLUSTER_MIN_LEVEL - 1 });
}

/* ---------- 추천 사진 (한국관광공사 관광사진 갤러리) ---------- */

async function renderGallery(sidoName, gugunName) {
  const list = document.getElementById('gallery-list');
  const empty = document.getElementById('gallery-empty');
  const keyword = gugunName ? `${sidoName} ${gugunName}` : sidoName;
  document.getElementById('gallery-title').textContent = `${keyword} 추천 사진`;
  list.innerHTML = '';
  empty.hidden = false;
  empty.textContent = '사진을 불러오는 중...';

  try {
    const photos = await fetchGalleryPhotos(keyword, 12);
    if (document.getElementById('gallery-title').textContent !== `${keyword} 추천 사진`) return; // 그사이 다시 조회함
    empty.hidden = photos.length > 0;
    empty.textContent = '이 지역의 추천 사진이 없어요.';
    galleryPhotos = photos;
    list.innerHTML = photos
      .map((p, i) => `
        <div class="col-6">
          <a class="gallery-item" href="${escapeHtml(p.image)}" data-zoom="${i}" aria-label="${escapeHtml(p.title)} 사진 크게 보기">
            <img src="${escapeHtml(p.image)}" alt="${escapeHtml(p.title)}" loading="lazy" />
            <span class="gallery-caption">
              <strong>${escapeHtml(p.title)}</strong>
              <span>${escapeHtml([p.photographer && `📷 ${p.photographer}`, p.month].filter(Boolean).join(' · '))}</span>
            </span>
          </a>
        </div>`)
      .join('');
  } catch (e) {
    console.error(e);
    empty.textContent = '추천 사진을 불러오지 못했습니다.'; // 부가 기능이라 안내만
  }
}

// 지도 중심의 시도·시군구 이름으로 추천 사진 (예: '서울특별시 중구')
function renderGalleryForMapCenter() {
  const center = map.getCenter();
  geocoder.coord2RegionCode(center.getLng(), center.getLat(), (regions, status) => {
    const region = status === kakao.maps.services.Status.OK && regions.find((r) => r.region_type === 'B');
    if (region) renderGallery(region.region_1depth_name, region.region_2depth_name);
  });
}

/* ---------- 조회 ---------- */

function renderResultList(list) {
  document.getElementById('list-count').textContent = list.length;
  const container = document.getElementById('result-list');
  if (list.length === 0) {
    container.innerHTML = '<p class="small text-secondary text-center p-4 mb-0">표시할 관광지가 없어요.<br />지도를 옮기거나 지역을 바꿔 다시 찾아보세요.</p>';
    return;
  }
  container.innerHTML = list
    .map((a, i) => `
      <button type="button" class="list-group-item list-group-item-action result-item" data-index="${i}">
        ${typeIconHtml(a.contentTypeId, { size: 28 })}
        <span class="flex-grow-1 min-w-0">
          <span class="d-block fw-semibold text-truncate">${escapeHtml(a.title)}</span>
          <span class="d-block small text-secondary text-truncate">${escapeHtml(a.addr)}</span>
        </span>
        <span class="small text-secondary flex-shrink-0 text-end">
          ${CONTENT_TYPES[a.contentTypeId] ?? ''}
          ${a.dist !== null ? `<span class="d-block">${formatMeters(a.dist)}</span>` : ''}
        </span>
      </button>`)
    .join('');
  container.scrollTop = 0;
}

// 조회 결과를 화면에 반영 (지역 조회 / 지도 주변 조회 공통)
// truncatedHint: 최대 건수에 걸려 일부만 보여줄 때 덧붙일 안내
function showResults({ items, totalCount, isTruncated, skipped }, { fit, label, truncatedHint }) {
  attractions = items;
  if (map) renderMarkers(items, { fit });
  renderResultList(items);
  bootstrap.Tab.getOrCreateInstance(document.getElementById('tab-list')).show();

  const skippedText = skipped > 0 ? ` (위치 정보가 잘못된 ${skipped}건 제외)` : '';
  if (items.length === 0) {
    setSummary(`${label} 조회 결과가 없습니다.${skippedText}`);
  } else if (isTruncated) {
    setSummary(`${label} 총 ${totalCount.toLocaleString()}건 중 ${items.length}건을 표시합니다.${skippedText} ${truncatedHint}`);
  } else {
    setSummary(`${label} ${items.length}건을 찾았습니다.${skippedText}`);
  }
}

// 지금 보이는 지도 영역의 관광지 조회 (첫 화면, '이 지도에서 다시 찾기')
async function searchMapArea() {
  if (!map) return;
  const area = currentMapArea(map); // 화면 모서리까지
  lastQuery = {
    mode: 'nearby',
    params: area,
    courseArea: { lat: area.lat, lng: area.lng, radius: Math.min(area.radius, 20000) },
    label: `지도 중심 ${formatMeters(Math.min(area.radius, 20000))} 안`,
  };
  renderGalleryForMapCenter();
  await runQuery({ fit: false });
}

function setSummary(message, isError = false) {
  const summary = document.getElementById('result-summary');
  summary.textContent = message;
  summary.classList.toggle('text-danger', isError);
  summary.classList.toggle('text-secondary', !isError);
}

// 여행코스를 찾을 지역 중심 좌표와 반경 (구군: 8km, 시도: 20km). 못 찾으면 null
const regionAreaCache = new Map();
function findRegionArea(sidoName, gugunName) {
  const query = [sidoName, gugunName].filter(Boolean).join(' ');
  if (!geocoder) return Promise.resolve(null);
  if (!regionAreaCache.has(query)) {
    regionAreaCache.set(query, new Promise((resolve) => {
      geocoder.addressSearch(query, (result, status) => {
        if (status !== kakao.maps.services.Status.OK || !result[0]) return resolve(null);
        resolve({ lat: Number(result[0].y), lng: Number(result[0].x), radius: gugunName ? 8000 : 20000 });
      });
    }));
  }
  return regionAreaCache.get(query);
}

async function handleSearch(event) {
  event.preventDefault();

  const sidoSelect = document.getElementById('sido');
  const gugunSelect = document.getElementById('gugun');
  if (!sidoSelect.value) {
    setSummary('시도를 선택해주세요.', true);
    sidoSelect.focus();
    return;
  }

  const sidoName = sidoSelect.selectedOptions[0].text;
  const gugunName = gugunSelect.value ? gugunSelect.selectedOptions[0].text : '';
  lastQuery = {
    mode: 'region',
    params: { sidoCode: sidoSelect.value, gugunCode: gugunSelect.value },
    label: [sidoName, gugunName].filter(Boolean).join(' '),
    courseArea: await findRegionArea(sidoName, gugunName),
  };
  renderGallery(sidoName, gugunName);
  await runQuery({ fit: true });
}

async function handleSidoChange(event) {
  const gugunSelect = document.getElementById('gugun');
  fillSelect(gugunSelect, [], '구군 전체');
  gugunSelect.disabled = true;
  if (!event.target.value) return;

  try {
    fillSelect(gugunSelect, await getGugunList(event.target.value), '구군 전체');
    gugunSelect.disabled = false;
  } catch (e) {
    console.error(e);
    setSummary(`구군 목록을 불러오지 못했습니다. ${e.message}`, true);
  }
}

document.addEventListener('DOMContentLoaded', async () => {
  fillSelect(document.getElementById('sido'), await getSidoList(), '시도 선택');
  renderTypeFilter();
  document.getElementById('type-filter').addEventListener('click', handleTypeFilterClick);
  document.getElementById('plan-toast-link').href = pageUrl('/plan');

  document.getElementById('sido').addEventListener('change', handleSidoChange);
  document.getElementById('search-form').addEventListener('submit', handleSearch);
  document.getElementById('result-list').addEventListener('click', (event) => {
    const item = event.target.closest('[data-index]');
    if (!item) return;
    openCard(attractions[Number(item.dataset.index)]);
  });
  // 관광사진 데이터에 지워진 사진 주소가 섞여 있어, 불러오지 못한 사진은 목록에서 뺌 (error 는 버블링되지 않아 캡처 단계에서 받음)
  document.getElementById('gallery-list').addEventListener('error', (event) => {
    if (event.target.tagName === 'IMG') event.target.closest('.col-6')?.remove();
  }, true);
  // 추천 사진 / 상세보기 사진을 누르면 크게 보기 (화면에 남아 있는 사진들끼리 넘겨 봄)
  document.getElementById('gallery-list').addEventListener('click', (event) => {
    const item = event.target.closest('[data-zoom]');
    if (!item) return;
    event.preventDefault();
    const shown = [...document.querySelectorAll('#gallery-list [data-zoom]')].map((el) => Number(el.dataset.zoom));
    const items = shown.map((i) => {
      const p = galleryPhotos[i];
      return { src: p.image, caption: [p.title, p.location, p.photographer && `📷 ${p.photographer}`, p.month].filter(Boolean).join(' · ') };
    });
    openLightbox(items, shown.indexOf(Number(item.dataset.zoom)));
  });
  // 다른 탭(여행계획 페이지)에서 목록이 바뀌면 버튼 상태 갱신
  window.addEventListener('storage', (event) => {
    if (event.key !== STORAGE_KEYS.PLAN_DRAFT) return;
    syncPlaceCardActions();
    syncDetailAction();
  });
  renderMapLegend([
    { icon: legendTypeIcons(), label: '관광지 (유형별 색·아이콘)' },
    { icon: legendClusterIcon(), label: '가까운 관광지 묶음 (누르면 확대)' },
    { icon: legendBigPinIcon(), label: '검색 결과에서 고른 곳', key: 'search' },
    chargerLegendItem(),
  ], {
    // 관광지와 함께 주변 전기차 충전소 보기 (F114)
    toggles: [{ label: '전기차 충전소', pressed: false, onChange: setChargerVisible }],
  });
  setLegendItemVisible('search', false);
  setLegendItemVisible('charger', false);

  initMapAppLayout(() => map);
  const mapContainer = document.getElementById('map');
  try {
    await loadKakaoMap();
    map = createMap(mapContainer, { ...DEFAULT_CENTER, level: START_LEVEL });
    geocoder = new kakao.maps.services.Geocoder();
    clusterer = new kakao.maps.MarkerClusterer({
      map,
      averageCenter: true,
      minLevel: CLUSTER_MIN_LEVEL,
      styles: CLUSTER_STYLES,
      calculator: [10, 30], // 10개 미만 / 30개 미만 / 그 이상 → CLUSTER_STYLES 순서
    });
    searchHere = createSearchHere({ map, onSearch: searchMapArea });
    chargerLayer = createChargerLayer({ map, onStatus: chargerStatusHandler() });
    createAttractionSearch({
      map,
      onSelect: (attraction, index, { large }) => {
        setLegendItemVisible('search', true);
        openCard(attraction, { large });
      },
      onClear: () => setLegendItemVisible('search', false),
    });
    searchMapArea(); // 첫 화면: 지도 주변 관광지
  } catch (e) {
    console.error(e);
    showMapError(mapContainer, e.message);
    setSummary(e.message, true);
  }
});
