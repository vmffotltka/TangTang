/**
 * 전기차 충전소 (F114)
 *
 * 시도·구군을 고르면 서버(ChargerController)가 한국환경공단 충전소 정보를 받아
 * 충전소 단위로 묶어 줍니다. 지도에는 지금 충전할 수 있는 곳(초록)과 없는 곳(회색)을 다르게 표시하고,
 * 가까운 충전소는 숫자 원으로 묶습니다. (핀·정보창·묶음은 charger-layer.js 공통)
 * 처음 들어오면 지도 중심 구군의 충전소를 보여주고, 지도 중심이 다른 구군으로 옮겨 가면 '이 지도에서 다시 찾기'를 띄웁니다.
 */

let map = null;
let geocoder = null;
let clusterer = null;
let stations = [];
let onlyAvailable = false;
let searchedRegion = ''; // 마지막으로 조회한 '시도.구군'

function visibleStations() {
  return onlyAvailable ? stations.filter((s) => s.available > 0) : stations;
}

function setSummary(message, isError = false) {
  const summary = document.getElementById('charger-summary');
  summary.textContent = message;
  summary.classList.toggle('text-danger', isError);
  summary.classList.toggle('text-secondary', !isError);
}

/* ---------- 목록 · 지도 ---------- */

function renderList(list) {
  document.getElementById('charger-count').textContent = list.length;
  const container = document.getElementById('charger-list');
  if (list.length === 0) {
    container.innerHTML = '<p class="small text-secondary text-center p-4 mb-0">표시할 충전소가 없어요.</p>';
    return;
  }
  container.innerHTML = list
    .map((s, i) => `
      <button type="button" class="list-group-item list-group-item-action result-item" data-index="${i}">
        ${chargerIconHtml(s.available > 0, 28)}
        <span class="flex-grow-1 min-w-0">
          <span class="d-block fw-semibold text-truncate">${escapeHtml(s.statNm)}</span>
          <span class="d-block small text-secondary text-truncate">${escapeHtml(s.addr)}</span>
        </span>
        <span class="small flex-shrink-0 text-end">
          <span class="d-block fw-semibold ${s.available > 0 ? 'text-success' : 'text-secondary'}">${s.available}/${s.total}</span>
          <span class="d-block text-secondary">충전 가능</span>
        </span>
      </button>`)
    .join('');
  container.scrollTop = 0;
}

function renderMarkers(list, { fit = true } = {}) {
  closeChargerInfo();
  if (!map) return;
  const markers = createChargerMarkers(list, (station) => openChargerInfo(map, station));
  clusterer.clear();
  clusterer.addMarkers(markers);
  if (fit) fitMapBounds(map, markers.map((m) => m.getPosition()), { padding: [60, 50, 50, 50] });
}

function render({ fit = true } = {}) {
  const list = visibleStations();
  renderList(list);
  renderMarkers(list, { fit });
}

/* ---------- 조회 ---------- */

// 시도·구군 select 에 고른 지역의 충전소 조회
async function searchSelectedRegion() {
  const sido = document.getElementById('charger-sido');
  const gugun = document.getElementById('charger-gugun');
  if (!sido.value || !gugun.value) {
    setSummary('시도와 구군을 선택해주세요. (충전소가 많아 구군 단위로 조회해요)', true);
    return;
  }

  const button = document.getElementById('btn-charger-search');
  const label = `${sido.selectedOptions[0].text} ${gugun.selectedOptions[0].text}`;
  button.disabled = true;
  document.getElementById('btn-search-here').hidden = true;
  setSummary(`${label} 충전소 정보를 불러오는 중...`);
  try {
    stations = await apiFetch('/api/chargers', { params: { sido: sido.value, gugun: gugun.value } });
    searchedRegion = `${sido.value}.${gugun.value}`;
    const chargerCount = stations.reduce((sum, s) => sum + s.total, 0);
    const availableCount = stations.reduce((sum, s) => sum + s.available, 0);
    setSummary(`${label} 충전소 ${stations.length}곳 · 충전기 ${chargerCount}대 중 ${availableCount}대 충전 가능 (한국환경공단 실시간 정보)`);
    render();
  } catch (e) {
    console.error(e);
    setSummary(e.message, true);
  } finally {
    button.disabled = false;
  }
}

// 지도 중심 구군으로 select 를 맞추고 조회 (첫 화면, '이 지도에서 다시 찾기')
async function searchMapCenter() {
  const found = await gugunAtCenter(map, geocoder).catch(() => null);
  if (!found) {
    setSummary('이 위치의 지역을 찾지 못했어요. 시도와 구군을 골라 조회하세요.', true);
    return;
  }
  const sido = document.getElementById('charger-sido');
  const gugun = document.getElementById('charger-gugun');
  sido.value = found.sidoCode;
  fillSelect(gugun, await getGugunList(found.sidoCode), '구군 선택');
  gugun.disabled = false;
  gugun.value = found.gugunCode;
  searchSelectedRegion();
}

// 사용자가 지도를 옮기거나 확대·축소해서 중심이 다른 구군이 되면 버튼 표시
// (구군 단위로 모두 받아 오므로 같은 구군 안에서는 다시 찾을 필요 없음)
async function updateSearchHere() {
  if (!searchedRegion || isProgrammaticMove()) return;
  const found = await gugunAtCenter(map, geocoder).catch(() => null);
  document.getElementById('btn-search-here').hidden = !found || `${found.sidoCode}.${found.gugunCode}` === searchedRegion;
}

document.addEventListener('DOMContentLoaded', async () => {
  const sido = document.getElementById('charger-sido');
  const gugun = document.getElementById('charger-gugun');
  await bindRegionSelects(sido, gugun);
  document.getElementById('charger-form').addEventListener('submit', (event) => {
    event.preventDefault();
    searchSelectedRegion();
  });
  document.getElementById('btn-search-here').addEventListener('click', searchMapCenter);
  document.getElementById('only-available').addEventListener('change', (event) => {
    onlyAvailable = event.target.checked;
    render({ fit: false });
  });
  document.getElementById('charger-list').addEventListener('click', (event) => {
    const item = event.target.closest('[data-index]');
    if (!item || !map) return;
    focusChargerStation(map, visibleStations()[Number(item.dataset.index)]);
  });

  initMapAppLayout(() => map);
  const mapContainer = document.getElementById('map');
  try {
    await loadKakaoMap();
    map = createMap(mapContainer, { ...DEFAULT_CENTER, level: 7 });
    geocoder = new kakao.maps.services.Geocoder();
    clusterer = createChargerClusterer(map);
    kakao.maps.event.addListener(map, 'idle', updateSearchHere);
    searchMapCenter(); // 첫 화면: 지도 중심(서울시청 → 서울 중구) 충전소
  } catch (e) {
    console.error(e);
    showMapError(mapContainer, e.message);
    setSummary('지도를 불러오지 못했어요. 시도와 구군을 골라 조회하면 목록으로 볼 수 있어요.', true);
  }
});
