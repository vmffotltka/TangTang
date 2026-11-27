/**
 * 나의 여행계획 (F104)
 * 담당: 현서님
 *
 * 관광지 검색(지도 위 검색창) 또는 주변 관광지 → 여행지 목록에 추가 → 드래그앤드롭으로 동선 변경 → 경로선/거리 표시
 * (관광지 카드·상세보기·검색창·주변 관광지는 map-ui.js 공통 모듈)
 * 일정(출발/도착일), 경비, 상세 계획과 함께 서버 DB 에 저장합니다. (PlanController, 로그인 필요)
 * 거리는 좌표 사이 직선거리 기준입니다. (서버가 저장할 때 다시 계산)
 *
 * - 작성 중인 내용은 STORAGE_KEYS.PLAN_DRAFT 에 계속 저장됩니다. (새로고침해도 유지,
 *   지역별 관광지 페이지에서 '여행계획에 추가'한 곳도 여기로 들어옴)
 * - 저장한 계획은 링크로 공유할 수 있습니다. (plan.html?share=... 에 계획 내용을 담음)
 */

const WALK_METERS_PER_MIN = 67;
const BIKE_METERS_PER_MIN = 227;
const MAX_DAYS = 30;
const MAX_SHARED_PLACES = 50;

let map = null;
let attractionSearch = null;
let nearbyLayer = null;
let searchHere = null;
let planPlaces = []; // 여행지 목록 (순서 = 동선) { contentId, title, addr, image, lat, lng, day }
let routeObjects = []; // 지도에 그린 번호 핀, 경로선, 거리 라벨
let editingPlanId = null;
let dragIndex = null;
let savedPlans = []; // 서버에 저장된 내 여행계획 (최근 수정 순)
let chargerLayer = null; // 범례의 '전기차 충전소' 스위치 (charger-layer.js)

/* ---------- 거리 계산 ---------- */

// 두 좌표 사이 직선거리 (m)
function getDistance(a, b) {
  const R = 6371000;
  const toRad = (deg) => (deg * Math.PI) / 180;
  const dLat = toRad(b.lat - a.lat);
  const dLng = toRad(b.lng - a.lng);
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(toRad(a.lat)) * Math.cos(toRad(b.lat)) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
}

function getTotalDistance() {
  return planPlaces.reduce((sum, place, i) => (i === 0 ? 0 : sum + getDistance(planPlaces[i - 1], place)), 0);
}

function formatDistance(meters) {
  return meters < 1000 ? `${Math.round(meters)}m` : `${(meters / 1000).toFixed(1)}km`;
}

function formatDuration(minutes) {
  const total = Math.round(minutes);
  const hours = Math.floor(total / 60);
  return hours > 0 ? `${hours}시간 ${total % 60}분` : `${total}분`;
}

/* ---------- 일정 ---------- */

function getDayCount() {
  const start = document.getElementById('start-date').value;
  const end = document.getElementById('end-date').value;
  if (!start || !end || end < start) return 1;
  const days = Math.round((new Date(end) - new Date(start)) / 86400000) + 1;
  return Math.min(days, MAX_DAYS);
}

/* ---------- 여행지 담기 (검색 결과 · 주변 관광지 · 상세보기 공통) ---------- */

function isAdded(contentId) {
  return planPlaces.some((p) => p.contentId === contentId);
}

function planAction(attraction) {
  return {
    label: '여행계획에 추가',
    doneLabel: '✓ 여행지에 담김',
    isDone: () => isAdded(attraction.contentId),
    onClick: () => addPlace(attraction),
  };
}

function openCard(attraction, { large = false } = {}) {
  openPlaceCard(map, attraction, { actions: [planAction(attraction)], large });
  focusOnMap(map, new kakao.maps.LatLng(attraction.lat, attraction.lng));
}

// 검색 결과 목록 오른쪽 '추가' 버튼
const searchAddButton = {
  render: (attraction, index) => {
    const added = isAdded(attraction.contentId);
    return `<button type="button" class="btn btn-sm btn-outline-primary flex-shrink-0" data-search-action="${index}" ${added ? 'disabled' : ''}>${added ? '담김' : '추가'}</button>`;
  },
  onClick: (attraction) => addPlace(attraction),
};

// 여행지 목록이 바뀌면 검색 결과 버튼·핀, 카드, 상세보기 버튼도 맞춤
function syncPlanActions() {
  attractionSearch?.refresh();
  syncPlaceCardActions();
  syncDetailAction();
}

function addPlace(attraction) {
  if (isAdded(attraction.contentId)) return;
  planPlaces.push(toPlanPlace(attraction, planPlaces.at(-1)?.day ?? 1));
  // 검색 결과나 카드를 보고 있는 중이면 지도를 경로에 맞추지 않고 그대로 둠
  refresh({ fit: !attractionSearch?.isActive && !placeCardState.attraction });
  syncPlanActions();
}

function removePlace(index) {
  planPlaces.splice(index, 1);
  refresh();
  syncPlanActions();
}

function movePlace(from, to) {
  if (from === to || to < 0 || to >= planPlaces.length) return;
  const [place] = planPlaces.splice(from, 1);
  planPlaces.splice(to, 0, place);
  refresh();
}

/* ---------- 여행지 목록 ---------- */

function renderPlanList() {
  const dayCount = getDayCount();
  document.getElementById('plan-empty').hidden = planPlaces.length > 0;

  document.getElementById('plan-list').innerHTML = planPlaces
    .map((place, i) => {
      place.day = Math.min(place.day, dayCount);
      const dayOptions = Array.from({ length: dayCount }, (_, d) =>
        `<option value="${d + 1}" ${place.day === d + 1 ? 'selected' : ''}>${d + 1}일차</option>`).join('');

      return `
        <li class="list-group-item plan-item" draggable="true" data-index="${i}">
          <span class="plan-handle" aria-hidden="true">⋮⋮</span>
          <span class="plan-pin plan-pin-sm">${i + 1}</span>
          <div class="flex-grow-1 min-w-0">
            <div class="small fw-semibold text-truncate" title="${escapeHtml(place.title)}">${escapeHtml(place.title)}</div>
            <select class="form-select form-select-sm mt-1 w-auto" data-action="day" aria-label="${escapeHtml(place.title)} 방문 일차">
              ${dayOptions}
            </select>
          </div>
          <div class="btn-group-vertical btn-group-sm">
            <button type="button" class="btn btn-outline-secondary py-0" data-action="up" aria-label="${escapeHtml(place.title)} 위로" ${i === 0 ? 'disabled' : ''}>▲</button>
            <button type="button" class="btn btn-outline-secondary py-0" data-action="down" aria-label="${escapeHtml(place.title)} 아래로" ${i === planPlaces.length - 1 ? 'disabled' : ''}>▼</button>
          </div>
          <button type="button" class="btn btn-sm btn-outline-danger" data-action="remove" aria-label="${escapeHtml(place.title)} 삭제">✕</button>
        </li>`;
    })
    .join('');
}

function renderRouteSummary() {
  const summary = document.getElementById('route-summary');
  summary.hidden = planPlaces.length < 2;
  if (summary.hidden) return;

  const total = getTotalDistance();
  summary.innerHTML = `
    <div><dt>총 거리 (직선)</dt><dd>${formatDistance(total)}</dd></div>
    <div><dt>도보</dt><dd>${formatDuration(total / WALK_METERS_PER_MIN)}</dd></div>
    <div><dt>자전거</dt><dd>${formatDuration(total / BIKE_METERS_PER_MIN)}</dd></div>`;
}

/* ---------- 지도 ---------- */

// 순서대로 번호 핀 + 경로 선(Polyline) + 구간 거리 표시
function drawRoute({ fit = true } = {}) {
  if (!map) return;
  routeObjects.forEach((obj) => obj.setMap(null));
  routeObjects = [];

  const path = planPlaces.map((p) => new kakao.maps.LatLng(p.lat, p.lng));
  if (path.length > 1) {
    routeObjects.push(new kakao.maps.Polyline({
      path,
      strokeWeight: 4,
      strokeColor: '#5b2bd8',
      strokeOpacity: 0.8,
    }));
  }

  planPlaces.forEach((place, i) => {
    routeObjects.push(new kakao.maps.CustomOverlay({
      position: path[i],
      content: `<div class="plan-pin" title="${escapeHtml(place.title)}">${i + 1}</div>`,
      zIndex: 3,
    }));
    if (i > 0) {
      // 구간 거리는 선분 가운데 살짝 위에 표시 (가까운 핀끼리도 겹치지 않도록)
      const prev = planPlaces[i - 1];
      routeObjects.push(new kakao.maps.CustomOverlay({
        position: new kakao.maps.LatLng((prev.lat + place.lat) / 2, (prev.lng + place.lng) / 2),
        content: `<div class="route-label">${formatDistance(getDistance(prev, place))}</div>`,
        yAnchor: 1.9,
        zIndex: 4,
      }));
    }
  });

  routeObjects.forEach((obj) => obj.setMap(map));

  if (fit) fitMapBounds(map, path);
}

function refresh({ fit = true } = {}) {
  renderPlanList();
  renderRouteSummary();
  drawRoute({ fit });
  persistDraft();
  scheduleWeather();
}

/* ---------- 일차별 날씨 / 일출·일몰 ---------- */

const MAX_WEATHER_DAYS = 10;
let weatherTimer = null;
let weatherToken = 0;

// 여행지·날짜를 연달아 바꿀 때 API 를 매번 부르지 않도록 잠깐 기다렸다가 갱신
function scheduleWeather() {
  clearTimeout(weatherTimer);
  weatherTimer = setTimeout(renderPlanWeather, 400);
}

// N일차의 기준 위치: 그날 첫 여행지 → 없으면 그 전날까지의 마지막 여행지 → 첫 여행지
function getDayPlace(day) {
  return planPlaces.find((p) => p.day === day)
    ?? planPlaces.filter((p) => p.day < day).at(-1)
    ?? planPlaces[0];
}

async function renderPlanWeather() {
  const list = document.getElementById('plan-weather-list');
  const start = document.getElementById('start-date').value;
  const isEmpty = planPlaces.length === 0 || !start;
  document.getElementById('plan-weather-empty').hidden = !isEmpty;
  if (isEmpty) {
    list.innerHTML = '';
    return;
  }

  const token = ++weatherToken;
  const [y, m, d] = start.split('-').map(Number);
  const days = Array.from({ length: Math.min(getDayCount(), MAX_WEATHER_DAYS) }, (_, i) => ({
    day: i + 1,
    date: toDateString(new Date(y, m - 1, d + i)),
    place: getDayPlace(i + 1),
  }));

  list.innerHTML = days
    .map(({ day, date, place }) => `
      <article class="plan-weather-card" data-day="${day}">
        <div class="d-flex justify-content-between gap-2">
          <strong>${day}일차</strong>
          <span class="text-secondary">${formatDayLabel(date)}</span>
        </div>
        <div class="small text-secondary text-truncate" title="${escapeHtml(place.title)}">${escapeHtml(place.title)}</div>
        <div class="plan-weather-body small text-secondary">불러오는 중...</div>
      </article>`)
    .join('');

  await Promise.all(days.map(async ({ day, date, place }) => {
    const [forecast, sun] = await Promise.allSettled([
      fetchForecast(place.lat, place.lng),
      fetchSunTimes(place.lat, place.lng, date),
    ]);
    if (token !== weatherToken) return; // 그사이 계획이 바뀜
    [forecast, sun].filter((r) => r.status === 'rejected').forEach((r) => console.error(r.reason));

    const weather = forecast.status === 'fulfilled' ? forecast.value.daily[date] : null;
    let weatherHtml = '<span class="text-secondary">날씨 정보 없음</span>';
    if (weather) weatherHtml = dailyWeatherHtml(weather);
    else if (forecast.status === 'fulfilled' && date > toDateString()) weatherHtml = '<span class="text-secondary">예보 전 (3일 이내만 제공)</span>';
    else if (forecast.status === 'fulfilled') weatherHtml = '<span class="text-secondary">지난 날짜</span>';

    const sunHtml = sun.status === 'fulfilled'
      ? `<span>🌅 ${sun.value.sunrise}</span><span>🌇 ${sun.value.sunset}</span>`
      : '<span class="text-secondary">일출·일몰 정보 없음</span>';

    const body = list.querySelector(`[data-day="${day}"] .plan-weather-body`);
    body.classList.remove('text-secondary');
    body.innerHTML = `<div class="plan-weather-row">${weatherHtml}</div><div class="plan-weather-row">${sunHtml}</div>`;
  }));
}

/* ---------- 드래그앤드롭 ---------- */

function bindPlanListEvents() {
  const list = document.getElementById('plan-list');

  list.addEventListener('click', (event) => {
    const button = event.target.closest('button[data-action]');
    if (!button) return;
    const index = Number(button.closest('.plan-item').dataset.index);
    if (button.dataset.action === 'up') movePlace(index, index - 1);
    if (button.dataset.action === 'down') movePlace(index, index + 1);
    if (button.dataset.action === 'remove') removePlace(index);
  });

  list.addEventListener('change', (event) => {
    if (event.target.dataset.action !== 'day') return;
    const index = Number(event.target.closest('.plan-item').dataset.index);
    planPlaces[index].day = Number(event.target.value);
    persistDraft();
    scheduleWeather();
  });

  list.addEventListener('dragstart', (event) => {
    const item = event.target.closest('.plan-item');
    if (!item) return;
    dragIndex = Number(item.dataset.index);
    item.classList.add('dragging');
    event.dataTransfer.effectAllowed = 'move';
    event.dataTransfer.setData('text/plain', String(dragIndex)); // Firefox 는 데이터가 있어야 드래그됨
  });

  list.addEventListener('dragover', (event) => {
    const item = event.target.closest('.plan-item');
    if (!item || dragIndex === null) return;
    event.preventDefault();
    list.querySelectorAll('.drag-over').forEach((el) => el !== item && el.classList.remove('drag-over'));
    item.classList.add('drag-over');
  });

  list.addEventListener('drop', (event) => {
    const item = event.target.closest('.plan-item');
    if (!item || dragIndex === null) return;
    event.preventDefault();
    movePlace(dragIndex, Number(item.dataset.index));
  });

  list.addEventListener('dragend', () => {
    dragIndex = null;
    list.querySelectorAll('.dragging, .drag-over').forEach((el) => el.classList.remove('dragging', 'drag-over'));
  });
}

/* ---------- 저장 / 불러오기 ---------- */

function getPlans() {
  return savedPlans;
}

// 서버에서 내 여행계획 목록 불러오기 (로그인하지 않았으면 빈 목록)
async function loadSavedPlans() {
  if (!isLoggedIn()) {
    savedPlans = [];
    return;
  }
  try {
    savedPlans = await apiFetch('/api/plans');
  } catch (e) {
    console.error(e);
    savedPlans = [];
  }
}

async function savePlan(event) {
  event.preventDefault();
  const form = event.target;
  const titleInput = document.getElementById('plan-title');
  const startInput = document.getElementById('start-date');
  const endInput = document.getElementById('end-date');
  const budgetInput = document.getElementById('budget');

  titleInput.value = titleInput.value.trim();
  endInput.setCustomValidity(
    startInput.value && endInput.value && endInput.value < startInput.value ? '도착일은 출발일 이후여야 합니다.' : ''
  );
  if (!form.reportValidity()) return;
  if (planPlaces.length === 0) {
    alert('여행지를 1곳 이상 추가해주세요.');
    document.getElementById('map-search-input').focus();
    return;
  }

  if (!isLoggedIn()) {
    alert('로그인하면 여행계획을 저장할 수 있어요. 작성 중인 내용은 그대로 남아 있어요.');
    openLoginModal();
    return;
  }

  const existing = getPlans().find((p) => p.id === editingPlanId);
  const plan = {
    id: existing?.id ?? null,
    title: titleInput.value,
    startDate: startInput.value,
    endDate: endInput.value,
    budget: Number(budgetInput.value) || 0,
    memo: document.getElementById('memo').value.trim(),
    places: planPlaces.map((p) => ({ ...p })),
  };

  const button = document.getElementById('btn-save-plan');
  button.disabled = true;
  try {
    const { plan: saved, created } = plan.id
      ? await apiFetch(`/api/plans/${plan.id}`, { method: 'PUT', body: plan })
      : await apiFetch('/api/plans', { method: 'POST', body: plan });
    savedPlans = [saved, ...savedPlans.filter((p) => p.id !== saved.id)];
    alert(created ? '여행계획을 저장했습니다.' : '여행계획을 수정했습니다.');
    setEditing(saved.id);
  } catch (e) {
    alert(e.message);
  } finally {
    button.disabled = false;
  }
}

function loadPlan(id) {
  const plan = getPlans().find((p) => p.id === id);
  if (!plan) return;

  applyDraft({ ...plan, budget: plan.budget || '' });
  setEditing(plan.id);
  refresh();
  syncPlanActions();
  showFormTab();
}

// 오른쪽 패널을 '일정 정보' 탭으로 (불러오기, 공유받은 계획)
function showFormTab() {
  bootstrap.Tab.getOrCreateInstance(document.getElementById('tab-form')).show();
}

async function deletePlan(id) {
  if (!confirm('이 여행계획을 삭제할까요?')) return;
  try {
    await apiFetch(`/api/plans/${id}`, { method: 'DELETE' });
  } catch (e) {
    alert(e.message);
    return;
  }
  savedPlans = savedPlans.filter((p) => p.id !== id);
  if (editingPlanId === id) resetPlan();
  renderSavedPlans();
}

// 초기화 버튼: 입력한 게 있으면 확인 후 비움 (저장된 계획은 지우지 않음)
function confirmResetPlan() {
  const hasInput = planPlaces.length > 0
    || ['plan-title', 'budget', 'memo'].some((id) => document.getElementById(id).value.trim() !== '');
  if (hasInput) {
    const message = editingPlanId
      ? '편집 중인 내용을 지우고 새 여행계획을 시작할까요?\n저장해 둔 여행계획은 그대로 남아 있어요.'
      : '작성 중인 여행지와 일정을 모두 지울까요?';
    if (!confirm(message)) return;
  }
  resetPlan();
}

function resetPlan() {
  document.getElementById('plan-form').reset();
  document.getElementById('start-date').value = toDateString();
  document.getElementById('end-date').value = toDateString();
  planPlaces = [];
  setEditing(null);
  refresh();
  syncPlanActions();
}

function setEditing(id) {
  editingPlanId = id;
  document.getElementById('share-banner').hidden = true;
  document.getElementById('btn-save-plan').textContent = id ? '수정 저장' : '일정 저장';
  renderSavedPlans();
  persistDraft();
  if (isChargerTabActive()) renderRouteChargers();
}

/* ---------- 작성 중인 내용 유지 ---------- */

function persistDraft() {
  savePlanDraft({
    editingPlanId,
    title: document.getElementById('plan-title').value,
    startDate: document.getElementById('start-date').value,
    endDate: document.getElementById('end-date').value,
    budget: document.getElementById('budget').value,
    memo: document.getElementById('memo').value,
    places: planPlaces,
  });
}

// 저장된 계획 / 작성 중인 내용 / 공유받은 계획을 화면에 채움
function applyDraft(draft) {
  document.getElementById('plan-title').value = draft.title ?? '';
  document.getElementById('start-date').value = draft.startDate || toDateString();
  document.getElementById('end-date').value = draft.endDate || toDateString();
  document.getElementById('budget').value = draft.budget ?? '';
  document.getElementById('memo').value = draft.memo ?? '';
  planPlaces = draft.places.map((p) => ({ ...p }));
}

/* ---------- 공유 ---------- */

// 계획 → URL 에 넣을 문자열 (JSON → UTF-8 → base64url). 사진 주소는 길어서 제외
function encodePlan(plan) {
  const data = {
    t: plan.title,
    s: plan.startDate,
    e: plan.endDate,
    b: plan.budget,
    m: plan.memo,
    p: plan.places.map((p) => [p.contentId, p.title, p.addr, +p.lat.toFixed(6), +p.lng.toFixed(6), p.day]),
  };
  let binary = '';
  new TextEncoder().encode(JSON.stringify(data)).forEach((byte) => { binary += String.fromCharCode(byte); });
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

// 공유 링크는 누구나 만들 수 있으므로 값의 형식과 길이를 모두 검사. 잘못된 링크면 null
function decodePlan(code) {
  try {
    const binary = atob(code.replace(/-/g, '+').replace(/_/g, '/'));
    const data = JSON.parse(new TextDecoder().decode(Uint8Array.from(binary, (ch) => ch.charCodeAt(0))));
    const text = (value, max) => String(value ?? '').trim().slice(0, max);
    const date = (value) => (/^\d{4}-\d{2}-\d{2}$/.test(value) ? value : '');

    const places = (Array.isArray(data.p) ? data.p : [])
      .slice(0, MAX_SHARED_PLACES)
      .map(([contentId, title, addr, lat, lng, day]) => ({
        contentId: text(contentId, 20),
        title: text(title, 100),
        addr: text(addr, 200),
        image: '',
        lat: Number(lat),
        lng: Number(lng),
        day: Math.min(Math.max(parseInt(day, 10) || 1, 1), MAX_DAYS),
      }))
      .filter((p) => p.contentId && p.title && hasPosition(p));
    if (places.length === 0) return null;

    return {
      title: text(data.t, 50),
      startDate: date(data.s),
      endDate: date(data.e),
      budget: Number(data.b) > 0 ? Math.floor(Number(data.b)) : '',
      memo: text(data.m, 1000),
      places,
    };
  } catch {
    return null;
  }
}

async function sharePlan(id, button) {
  const plan = getPlans().find((p) => p.id === id);
  if (!plan) return;

  const url = `${location.origin}${pageUrl('/plan')}?share=${encodePlan(plan)}`;
  try {
    await navigator.clipboard.writeText(url);
    button.textContent = '링크 복사됨';
    setTimeout(() => { button.textContent = '공유'; }, 2000);
  } catch {
    prompt('아래 링크를 복사해 공유하세요.', url); // 클립보드 권한이 없을 때
  }
}

// plan.html?share=... 로 들어오면 공유받은 계획을 새 계획으로 불러옴
function applySharedPlan() {
  const code = new URLSearchParams(location.search).get('share');
  if (!code) return;
  history.replaceState(null, '', location.pathname); // 새로고침해도 다시 불러오지 않도록

  const shared = decodePlan(code);
  if (!shared) {
    alert('공유 링크가 올바르지 않습니다.');
    return;
  }
  if (planPlaces.length > 0 && !confirm('작성 중인 여행계획이 있습니다. 공유받은 여행계획으로 바꿀까요?')) return;

  applyDraft(shared);
  setEditing(null);
  document.getElementById('share-banner').hidden = false;
  showFormTab();
}

// 다른 화면(여행지 월드컵 코스 저장)에서 plan?saved={id} 로 들어오면 저장 목록 탭을 열고 그 계획을 강조합니다.
let highlightPlanId = null;

function applySavedFocus() {
  const id = Number(new URLSearchParams(location.search).get('saved'));
  if (!id) return;
  history.replaceState(null, '', location.pathname); // 새로고침해도 다시 강조하지 않도록
  if (!getPlans().some((p) => p.id === id)) return;
  highlightPlanId = id;
  renderSavedPlans();
  bootstrap.Tab.getOrCreateInstance(document.getElementById('tab-saved')).show();
  document.getElementById('saved-plans-banner').hidden = false;
  requestAnimationFrame(() => document.querySelector(`#saved-plans [data-plan-id="${id}"]`)?.scrollIntoView({ block: 'nearest' }));
}

function renderSavedPlans() {
  const container = document.getElementById('saved-plans');
  const plans = [...getPlans()].sort((a, b) => b.updatedAt.localeCompare(a.updatedAt));
  document.getElementById('saved-count').textContent = plans.length;

  if (!isLoggedIn()) {
    container.innerHTML = `
      <p class="text-secondary border rounded p-3 text-center mb-0">
        로그인하면 여행계획을 저장하고 불러올 수 있어요.<br />
        <button type="button" class="btn btn-sm btn-primary mt-2" data-bs-toggle="modal" data-bs-target="#loginModal">로그인</button>
      </p>`;
    return;
  }
  if (plans.length === 0) {
    container.innerHTML = '<p class="text-secondary border rounded p-3 text-center mb-0">저장한 여행계획이 없습니다.</p>';
    return;
  }

  container.innerHTML = plans
    .map((plan) => {
      const nights = Math.round((new Date(plan.endDate) - new Date(plan.startDate)) / 86400000);
      const period = nights === 0 ? '당일치기' : `${nights}박 ${nights + 1}일`;
      const route = plan.places.length > 2
        ? `${plan.places[0].title} → … → ${plan.places.at(-1).title}`
        : plan.places.map((p) => p.title).join(' → ');

      return `
        <article class="card ${plan.id === editingPlanId ? 'border-primary' : ''}${plan.id === highlightPlanId ? ' saved-plan-new' : ''}" data-plan-id="${plan.id}">
          ${plan.id === highlightPlanId ? '<span class="saved-plan-new-badge">✨ 방금 저장한 코스</span>' : ''}
          <div class="card-body">
            <div class="d-flex justify-content-between gap-2">
              <h4 class="h6 card-title fw-bold mb-1">${escapeHtml(plan.title)}</h4>
              ${plan.id === editingPlanId ? '<span class="badge text-bg-primary align-self-start">편집 중</span>' : ''}
            </div>
            <p class="small text-secondary mb-1">${plan.startDate} ~ ${plan.endDate} (${period}) · 경비 ${plan.budget.toLocaleString()}원</p>
            <p class="small mb-2 text-truncate">${escapeHtml(route)} · ${plan.places.length}곳 · ${formatDistance(plan.totalDistance)}</p>
            <div class="d-flex gap-2 justify-content-end">
              <button type="button" class="btn btn-sm btn-outline-primary" data-action="load" data-id="${plan.id}">불러오기</button>
              <button type="button" class="btn btn-sm btn-outline-success" data-action="share" data-id="${plan.id}">공유</button>
              <button type="button" class="btn btn-sm btn-outline-danger" data-action="delete" data-id="${plan.id}">삭제</button>
            </div>
          </div>
        </article>`;
    })
    .join('');
}

/* ---------- 여행지 주변 전기차 충전소 (F114 - 관광경로상의 충전소) ---------- */

let routeChargerToken = 0;

function isChargerTabActive() {
  return document.getElementById('tab-chargers')?.classList.contains('active') ?? false;
}

function routeChargerMessage(text) {
  return `<p class="small text-secondary border rounded p-3 text-center mb-0">${text}</p>`;
}

// 저장된(편집 중인) 계획의 여행지마다 주변 충전소 - 서버가 DB 에서 공간 조회 (/api/plans/{id}/chargers)
async function renderRouteChargers() {
  const container = document.getElementById('route-charger-list');
  const token = ++routeChargerToken;
  if (!isLoggedIn()) {
    container.innerHTML = routeChargerMessage('로그인하고 여행계획을 저장하면 여행지 주변 충전소를 찾아 드려요.');
    return;
  }
  const plan = getPlans().find((p) => p.id === editingPlanId);
  if (!plan) {
    container.innerHTML = routeChargerMessage('일정을 저장하거나 저장 목록에서 불러오면<br />여행지 주변 충전소를 찾아 드려요.');
    return;
  }

  container.innerHTML = routeChargerMessage('충전소를 찾는 중...');
  let chargers;
  try {
    chargers = await apiFetch(`/api/plans/${plan.id}/chargers`);
  } catch (e) {
    if (token === routeChargerToken) container.innerHTML = routeChargerMessage(escapeHtml(e.message));
    return;
  }
  if (token !== routeChargerToken) return; // 그사이 다른 계획을 불러옴

  const bySeq = new Map();
  chargers.forEach((c) => bySeq.set(c.seq, [...(bySeq.get(c.seq) ?? []), c]));
  container.innerHTML = plan.places.map((place, index) => {
    const list = bySeq.get(index + 1) ?? [];
    const items = list.length === 0
      ? '<p class="small text-secondary mb-0 mt-1">2km 안에 충전소가 없어요.</p>'
      : list.map((c) => `
          <button type="button" class="route-charger-item" data-lat="${c.lat}" data-lng="${c.lng}" title="지도에서 보기">
            <span class="text-truncate">
              <strong>${escapeHtml(c.statNm)}</strong><br />
              <span class="text-secondary">${formatDistance(c.distance)}${c.maxOutput ? ` · 최대 ${c.maxOutput}kW` : ''} · ${escapeHtml(c.busiNm)}</span>
            </span>
            <span class="badge route-charger-badge ${c.available > 0 ? 'text-bg-success' : 'text-bg-secondary'}">충전 가능 ${c.available}/${c.total}</span>
          </button>`).join('');
    return `
      <article class="route-charger-place">
        <div class="d-flex gap-2 align-items-center small fw-bold">
          <span class="plan-pin plan-pin-sm" aria-hidden="true">${index + 1}</span>
          <span class="text-truncate">${escapeHtml(place.title)}</span>
        </div>
        ${items}
      </article>`;
  }).join('');
}

/* ---------- 지도 설명 · 주변 관광지 ---------- */

function renderPlanLegend() {
  renderMapLegend([
    { icon: '<span class="plan-pin plan-pin-sm" aria-hidden="true">1</span>', label: '내 여행지 (방문 순서)' },
    { icon: '<span class="legend-route" aria-hidden="true"></span><span class="route-label">1.2km</span>', label: '이동 경로 · 구간 거리(직선)' },
    { icon: legendTypeIcons(), label: '검색 결과 (유형별 아이콘)', key: 'search' },
    { icon: legendSmallPins(), label: '주변 관광지', key: 'nearby' },
    chargerLegendItem(),
  ], {
    // 경로를 볼 때 방해되지 않도록 처음에는 꺼둠
    toggles: [
      { label: '주변 관광지', pressed: false, onChange: setNearbyVisible },
      { label: '전기차 충전소', pressed: false, onChange: setChargerVisible }, // 여행 경로 주변 충전소 (F114)
    ],
  });
  setLegendItemVisible('search', false);
  setLegendItemVisible('nearby', false);
  setLegendItemVisible('charger', false);
}

function setChargerVisible(visible) {
  setLegendItemVisible('charger', visible);
  chargerLayer?.setVisible(visible);
}

function setNearbyVisible(visible) {
  if (!nearbyLayer) return;
  setLegendItemVisible('nearby', visible);
  searchHere.setEnabled(visible);
  nearbyLayer.setVisible(visible); // 처음 켤 때 불러옴 (너무 축소돼 있으면 확대했을 때)
}

// '이 지도에서 다시 찾기'
function loadNearby() {
  nearbyLayer.load().catch((e) => console.error(e));
}

/* ---------- 초기화 ---------- */

document.addEventListener('DOMContentLoaded', async () => {
  renderPlanLegend();
  await loadSavedPlans();
  // 작성 중이던 내용 복원 (수정 중이던 계획이 그새 삭제됐으면 새 계획으로)
  const draft = getPlanDraft();
  applyDraft(draft);
  setEditing(getPlans().some((p) => p.id === draft.editingPlanId) ? draft.editingPlanId : null);
  applySharedPlan();

  ['start-date', 'end-date'].forEach((id) => document.getElementById(id).addEventListener('change', () => {
    renderPlanList();
    scheduleWeather();
  }));
  const form = document.getElementById('plan-form');
  form.addEventListener('submit', savePlan);
  ['input', 'change'].forEach((type) => form.addEventListener(type, persistDraft));
  document.querySelectorAll('[data-action="reset-plan"]').forEach((button) => button.addEventListener('click', confirmResetPlan));
  document.getElementById('saved-plans').addEventListener('click', (event) => {
    const button = event.target.closest('button[data-action]');
    if (!button) return;
    const id = Number(button.dataset.id);
    if (button.dataset.action === 'load') loadPlan(id);
    if (button.dataset.action === 'delete') deletePlan(id);
    if (button.dataset.action === 'share') sharePlan(id, button);
  });
  bindPlanListEvents();
  document.getElementById('tab-chargers').addEventListener('shown.bs.tab', renderRouteChargers);
  document.getElementById('route-charger-list').addEventListener('click', (event) => {
    const item = event.target.closest('.route-charger-item');
    if (!item || !map) return;
    map.setLevel(4);
    map.setCenter(new kakao.maps.LatLng(Number(item.dataset.lat), Number(item.dataset.lng)));
  });
  refresh();
  applySavedFocus();

  initMapAppLayout(() => map);
  const mapContainer = document.getElementById('map');
  try {
    await loadKakaoMap();
    map = createMap(mapContainer, { ...DEFAULT_CENTER, level: 12 });
    attractionSearch = createAttractionSearch({
      map,
      itemAction: searchAddButton,
      isHidden: (attraction) => isAdded(attraction.contentId), // 이미 담은 곳은 번호 핀이 있음
      onSelect: (attraction, index, { large }) => openCard(attraction, { large }),
      onClear: () => drawRoute(),
    });
    // 검색했을 때만 '검색 결과' 설명을 보여줌
    document.getElementById('map-search-form').addEventListener('submit', () => setLegendItemVisible('search', true));
    document.getElementById('map-search-clear').addEventListener('click', () => setLegendItemVisible('search', false));
    searchHere = createSearchHere({ map, onSearch: loadNearby });
    searchHere.setEnabled(false);
    nearbyLayer = createNearbyLayer({ map, onSelect: (attraction) => openCard(attraction), onStatus: nearbyStatusHandler(searchHere) });
    chargerLayer = createChargerLayer({ map, onStatus: chargerStatusHandler() });
    drawRoute();
  } catch (e) {
    console.error(e);
    showMapError(mapContainer, e.message);
  }
});
