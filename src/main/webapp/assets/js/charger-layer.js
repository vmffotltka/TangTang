/**
 * 전기차 충전소 지도 표시 공통 (F114)
 * - 충전소 페이지(charger.js)와 지역별 관광지·여행계획 지도의 '전기차 충전소' 스위치에서 함께 씁니다.
 * - 핀: 지금 충전할 수 있는 충전기가 있으면 초록, 없으면 회색 / 가까운 핀은 초록 숫자 원으로 묶음
 * tourapi.js(pinSvg, pinMarkerImage, CLUSTER_STYLES), area.js(getGugunList) 다음에 로드합니다.
 */

// 번개 아이콘 (Bootstrap Icons lightning-charge-fill, MIT License)
const CHARGE_ICON = '<path d="M11.251.068a.5.5 0 0 1 .227.58L9.677 6.5H13a.5.5 0 0 1 .364.843l-8 8.5a.5.5 0 0 1-.842-.49L6.323 9.5H3a.5.5 0 0 1-.364-.843l8-8.5a.5.5 0 0 1 .615-.09z"/>';
const CHARGER_AVAILABLE_COLOR = '#2e7d32';
const CHARGER_BUSY_COLOR = '#78909c';

// 관광지 묶음(청록)과 구별되게 초록 계열
const CHARGER_CLUSTER_STYLES = CLUSTER_STYLES.map((style, i) => ({
  ...style,
  background: ['rgba(46, 125, 50, 0.88)', 'rgba(27, 94, 32, 0.9)', 'rgba(20, 70, 25, 0.92)'][i],
  boxShadow: '0 0 0 6px rgba(46, 125, 50, 0.18), 0 6px 14px rgba(15, 23, 42, 0.3)',
}));

// 이 축척보다 넓게 보면 충전소가 너무 많아 스위치로는 불러오지 않음 (구군 몇 개 정도까지)
const CHARGER_LAYER_MAX_LEVEL = 7;

const chargerMarkerImages = {};

function chargerMarkerImage(available, { small = false } = {}) {
  const key = `${available ? 'on' : 'off'}.${small ? 's' : 'n'}`;
  const [width, height] = small ? [25, 33] : [33, 44];
  chargerMarkerImages[key] ??= pinMarkerImage(pinSvg(available ? CHARGER_AVAILABLE_COLOR : CHARGER_BUSY_COLOR, CHARGE_ICON, { width, height }), width, height);
  return chargerMarkerImages[key];
}

// 색 원 안에 번개 (목록, 범례)
function chargerIconHtml(available, size = 22) {
  return `<span class="type-icon" style="--type-color:${available ? CHARGER_AVAILABLE_COLOR : CHARGER_BUSY_COLOR};--type-size:${size}px" aria-hidden="true">
    <svg viewBox="0 0 16 16" fill="#fff">${CHARGE_ICON}</svg></span>`;
}

function createChargerClusterer(map) {
  return new kakao.maps.MarkerClusterer({
    map,
    averageCenter: true,
    minLevel: 5,
    styles: CHARGER_CLUSTER_STYLES,
    calculator: [10, 30],
  });
}

function createChargerMarkers(stations, onClick, { small = false } = {}) {
  return stations.map((station) => {
    const marker = new kakao.maps.Marker({
      position: new kakao.maps.LatLng(station.lat, station.lng),
      title: station.statNm,
      image: chargerMarkerImage(station.available > 0, { small }),
      zIndex: 1,
    });
    kakao.maps.event.addListener(marker, 'click', () => onClick(station));
    return marker;
  });
}

/* ---------- 충전소 카드 (핀을 누르면 열림) ---------- */

// 충전기 상태 → 카드에서 묶어 보여줄 그룹 (막대·목록 색)
const CHARGER_STAT_GROUPS = {
  2: 'available', // 충전대기
  3: 'charging', // 충전중
  1: 'down', // 통신이상
  4: 'down', // 운영중지
  5: 'down', // 점검중
};
const CHARGER_GROUP_ORDER = ['available', 'charging', 'down', 'unknown'];
const CHARGER_GROUP_LABELS = { available: '충전대기', charging: '충전중', down: '점검·중지', unknown: '확인 안 됨' };

// 완속: AC완속(02), DC콤보 완속(08) / 나머지는 급속
const SLOW_CHARGER_TYPES = ['02', '08'];

// 카드 안 작은 아이콘 (16x16, 선 아이콘)
const CHARGER_CARD_ICONS = {
  addr: '<path d="M8 1.5a4.75 4.75 0 0 0-4.75 4.75c0 3.4 4.75 8.25 4.75 8.25s4.75-4.85 4.75-8.25A4.75 4.75 0 0 0 8 1.5z" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round"/><circle cx="8" cy="6.25" r="1.75" fill="currentColor"/>',
  time: '<circle cx="8" cy="8" r="6.25" fill="none" stroke="currentColor" stroke-width="1.4"/><path d="M8 4.75V8l2.25 1.5" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>',
  parking: '<rect x="2.25" y="2.25" width="11.5" height="11.5" rx="3" fill="none" stroke="currentColor" stroke-width="1.4"/><path d="M6.5 11.25v-6.5h2.25a1.9 1.9 0 0 1 0 3.8H6.5" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>',
  call: '<path d="M5.6 2.25 3.9 2 2.4 3.5c.2 5.4 4.7 9.9 10.1 10.1l1.5-1.5-.25-1.7-2.6-1-1.3 1.3a7.2 7.2 0 0 1-3.45-3.45l1.3-1.3z" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round"/>',
  warn: '<path d="M8 2.25 1.75 13.25h12.5z" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round"/><path d="M8 6.5v3" stroke="currentColor" stroke-width="1.4" stroke-linecap="round"/><circle cx="8" cy="11.4" r=".8" fill="currentColor"/>',
  route: '<path d="M8 1.75 14.25 8 8 14.25 1.75 8z" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round"/><path d="M6.25 10V8.4c0-.5.4-.9.9-.9h2.6M8.6 6l1.6 1.5-1.6 1.5" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>',
};

function chargerCardIcon(name) {
  return `<svg class="charger-card-ico" viewBox="0 0 16 16" aria-hidden="true">${CHARGER_CARD_ICONS[name]}</svg>`;
}

function chargerGroup(stat) {
  return CHARGER_STAT_GROUPS[stat] ?? 'unknown';
}

// '2026-10-30 10:33' → '7분 전' (1시간 넘으면 시각 그대로)
function formatUpdatedAgo(text) {
  if (!text) return '';
  const minutes = Math.round((Date.now() - new Date(text.replace(' ', 'T')).getTime()) / 60000);
  if (Number.isNaN(minutes) || minutes < 0 || minutes >= 60) return text.slice(5).replace('-', '/');
  return minutes === 0 ? '방금' : `${minutes}분 전`;
}

function chargerCardHtml(station) {
  const counts = Object.fromEntries(CHARGER_GROUP_ORDER.map((g) => [g, 0]));
  station.chargers.forEach((c) => { counts[chargerGroup(c.stat)] += 1; });
  const fast = station.chargers.filter((c) => !SLOW_CHARGER_TYPES.includes(c.type)).length;
  const slow = station.total - fast;
  const latest = station.chargers.map((c) => c.statUpdDt).filter(Boolean).sort().at(-1) ?? '';
  const tel = (station.busiCall || '').replace(/[^\d+]/g, '');

  // 충전 가능한 것부터, 같은 상태끼리는 충전기 번호 순
  const chargers = [...station.chargers].sort((a, b) =>
    CHARGER_GROUP_ORDER.indexOf(chargerGroup(a.stat)) - CHARGER_GROUP_ORDER.indexOf(chargerGroup(b.stat))
    || a.chgerId.localeCompare(b.chgerId));

  const bar = CHARGER_GROUP_ORDER
    .filter((g) => counts[g] > 0)
    .map((g) => `<span class="charger-bar-seg is-${g}" style="flex:${counts[g]}" title="${CHARGER_GROUP_LABELS[g]} ${counts[g]}대"></span>`)
    .join('');
  const legend = CHARGER_GROUP_ORDER
    .filter((g) => counts[g] > 0)
    .map((g) => `<span class="charger-legend is-${g}"><i aria-hidden="true"></i>${CHARGER_GROUP_LABELS[g]} ${counts[g]}</span>`)
    .join('');

  const infoRows = [
    ['addr', `${escapeHtml(station.addr || '주소 정보 없음')}${station.location ? `<span class="charger-card-muted"> · ${escapeHtml(station.location)}</span>` : ''}`],
    ['time', escapeHtml(station.useTime || '이용시간 정보 없음')],
    ['parking', station.parkingFree ? '<span class="charger-chip is-free">주차 무료</span>' : '<span class="charger-chip">주차 유료 · 정보 없음</span>'],
    ['call', `${escapeHtml(station.busiNm || '운영기관 정보 없음')}${tel ? ` · <a href="tel:${escapeHtml(tel)}">${escapeHtml(station.busiCall)}</a>` : ''}`],
  ];
  if (station.limitDetail) infoRows.push(['warn', `<span class="charger-card-warn">${escapeHtml(station.limitDetail)}</span>`]);

  return `
    <header class="charger-card-head">
      <span class="charger-card-badge" aria-hidden="true"><svg viewBox="0 0 16 16" fill="currentColor">${CHARGE_ICON}</svg></span>
      <div class="charger-card-title">
        <strong title="${escapeHtml(station.statNm)}">${escapeHtml(station.statNm)}</strong>
        <span>${[fast && `급속 ${fast}`, slow && `완속 ${slow}`].filter(Boolean).join(' · ')} · 총 ${station.total}대</span>
      </div>
      <button type="button" class="btn-close btn-close-white" aria-label="충전소 정보 닫기"></button>
    </header>

    <section class="charger-card-status" aria-label="충전기 상태">
      <div class="charger-card-now">
        <span class="charger-card-now-label">${station.available > 0 ? '지금 충전 가능' : '지금은 모두 사용 중'}</span>
        <span class="charger-card-now-count"><b>${station.available}</b> / ${station.total}대</span>
      </div>
      <div class="charger-bar" role="img" aria-label="${CHARGER_GROUP_ORDER.filter((g) => counts[g]).map((g) => `${CHARGER_GROUP_LABELS[g]} ${counts[g]}대`).join(', ')}">${bar}</div>
      <div class="charger-legends">${legend}</div>
    </section>

    <dl class="charger-card-info">
      ${infoRows.map(([icon, html]) => `<div>${chargerCardIcon(icon)}<dd>${html}</dd></div>`).join('')}
    </dl>

    <div class="charger-card-list-head">충전기 ${station.total}대</div>
    <ul class="charger-card-list">
      ${chargers.map((c) => `
        <li class="charger-row is-${chargerGroup(c.stat)}">
          <span class="charger-row-no">${escapeHtml(c.chgerId)}</span>
          <span class="charger-row-main">
            <b>${escapeHtml(c.typeName)}</b>
            <span>${SLOW_CHARGER_TYPES.includes(c.type) ? '완속' : '급속'}${c.output ? ` · ${escapeHtml(c.output)}kW` : ''}</span>
          </span>
          <span class="charger-row-stat">${escapeHtml(c.statName)}</span>
        </li>`).join('')}
    </ul>

    <footer class="charger-card-foot">
      <span class="charger-card-muted">${latest ? `${formatUpdatedAgo(latest)} 갱신 · ` : ''}한국환경공단</span>
      <a class="btn btn-sm btn-primary charger-card-route" target="_blank" rel="noopener"
        href="https://map.kakao.com/link/to/${encodeURIComponent(station.statNm)},${station.lat},${station.lng}">
        ${chargerCardIcon('route')}길찾기
      </a>
    </footer>`;
}

let chargerInfoOverlay = null;

// 지도가 다 움직인 뒤(idle) 한 번 실행. 움직임이 없어서 idle 이 안 오면 잠시 뒤 실행
function whenMapIdle(map, callback) {
  let done = false;
  const run = () => {
    if (done) return;
    done = true;
    kakao.maps.event.removeListener(map, 'idle', run);
    callback();
  };
  kakao.maps.event.addListener(map, 'idle', run);
  setTimeout(run, 700);
}

// 목록에서 고른 충전소: 묶음이 풀리는 축척까지 확대한 뒤 카드 열기
// (확대가 끝나기 전에 열면 바뀌기 전 축척으로 위치를 계산해 카드가 화면 밖으로 밀림)
function focusChargerStation(map, station, { maxLevel = 3, small = false } = {}) {
  markProgrammaticMove();
  if (map.getLevel() > maxLevel) map.setLevel(maxLevel);
  map.setCenter(new kakao.maps.LatLng(station.lat, station.lng));
  // 방금 일으킨 이동의 idle 을 기다림 (같은 순간 이미 쌓여 있던 idle 은 건너뜀)
  setTimeout(() => whenMapIdle(map, () => openChargerInfo(map, station, { small })), 0);
}

// small: 관광지·여행계획 지도의 작은 충전소 핀 위에 열 때
function openChargerInfo(map, station, { small = false } = {}) {
  closeChargerInfo();

  const card = document.createElement('article');
  card.className = `map-info charger-card ${station.available > 0 ? 'is-available' : 'is-busy'} ${small ? 'is-small' : ''}`;
  card.setAttribute('aria-label', `${station.statNm} 충전소 정보`);
  card.innerHTML = chargerCardHtml(station);
  card.querySelector('.btn-close').addEventListener('click', closeChargerInfo);
  // 카드 안 스크롤·클릭이 지도로 전달되지 않게
  ['mousedown', 'touchstart', 'wheel'].forEach((type) => card.addEventListener(type, (event) => event.stopPropagation(), { passive: true }));

  // 높이 0 기준점: 카드가 핀 위쪽으로만 커지고 핀을 가리지 않음 (map.css .map-info-anchor)
  const anchor = document.createElement('div');
  anchor.className = 'map-info-anchor';
  anchor.append(card);

  const position = new kakao.maps.LatLng(station.lat, station.lng);
  chargerInfoOverlay = new kakao.maps.CustomOverlay({ content: anchor, position, yAnchor: 0, zIndex: 10, clickable: true });
  chargerInfoOverlay.setMap(map);

  // 그려진 카드가 지도 밖으로 나가면 나간 만큼만 지도를 옮김. 확대 직후엔 위치가 아직 바뀌는 중일 수 있어 멈춘 뒤 한 번 더
  const overlay = chargerInfoOverlay;
  requestAnimationFrame(() => requestAnimationFrame(() => fitChargerCard(map, card)));
  whenMapIdle(map, () => {
    if (chargerInfoOverlay === overlay) fitChargerCard(map, card);
  });
}

// 카드가 지도 영역 안에 들어오게 지도를 픽셀 단위로 옮김 (map.panBy(dx, dy): 지도 내용이 -dx, -dy 만큼 움직임)
function fitChargerCard(map, card) {
  const MARGIN = 14;
  const m = map.getNode().getBoundingClientRect();
  const c = card.getBoundingClientRect();
  if (c.height === 0) return;

  let dy = c.top < m.top + MARGIN ? c.top - (m.top + MARGIN) : 0;
  // 핀(카드 아래)이 지도 아래로 빠지지 않을 만큼만 내림 - 지도가 카드보다 작으면 카드 위쪽이 잘리는 쪽을 택함
  const pinBottom = c.bottom + (parseFloat(getComputedStyle(card).marginBottom) || 50);
  dy = Math.max(dy, pinBottom - (m.bottom - 8));
  let dx = 0;
  if (c.left < m.left + MARGIN) dx = c.left - (m.left + MARGIN);
  else if (c.right > m.right - MARGIN) dx = c.right - (m.right - MARGIN);

  if (Math.abs(dx) >= 1 || Math.abs(dy) >= 1) {
    markProgrammaticMove();
    map.panBy(Math.round(dx), Math.round(dy));
  }
}

function closeChargerInfo() {
  chargerInfoOverlay?.setMap(null);
  chargerInfoOverlay = null;
}

/* ---------- 좌표 → 구군 ---------- */

// 카카오 법정동 코드(10자리) 앞 5자리 = 시도 2 + 구군 3 → 서버 구군 목록과 맞춤 (코드가 다르면 이름으로)
// 행정구역 개편 전 코드(예: 전남 46)로 오면 지금 코드(전남광주 12)로 바꿔서 이름으로 구군을 찾음
async function resolveGugun(region) {
  const rawSido = region.code.slice(0, 2);
  const sidoCode = LEGACY_SIDO_CODES[rawSido] ?? rawSido;
  if (!(await getSidoList()).some((s) => s.code === sidoCode)) return null;
  const guguns = await getGugunList(sidoCode);
  // 예전 코드면 구군 코드도 바뀌었으므로(광주 동구 29110 → 12210) 이름으로만 찾음
  const byCode = rawSido === sidoCode ? guguns.find((g) => g.code === region.code.slice(2, 5)) : null;
  const gugun = byCode ?? guguns.find((g) => region.region_2depth_name.endsWith(g.name));
  return gugun ? { sidoCode, gugunCode: gugun.code, label: `${region.region_1depth_name} ${gugun.name}` } : null;
}

function regionAt(geocoder, latLng) {
  return new Promise((resolve) => {
    geocoder.coord2RegionCode(latLng.getLng(), latLng.getLat(), (regions, status) => {
      resolve(status === kakao.maps.services.Status.OK ? regions.find((r) => r.region_type === 'B') ?? null : null);
    });
  });
}

// 지도 중심의 구군
async function gugunAtCenter(map, geocoder) {
  const region = await regionAt(geocoder, map.getCenter());
  return region ? resolveGugun(region) : null;
}

// 지금 보이는 지도에 걸친 구군들 (중심 + 네 모서리 안쪽)
async function gugunsInView(map, geocoder) {
  const bounds = map.getBounds();
  const sw = bounds.getSouthWest();
  const ne = bounds.getNorthEast();
  const at = (fx, fy) => new kakao.maps.LatLng(sw.getLat() + (ne.getLat() - sw.getLat()) * fy, sw.getLng() + (ne.getLng() - sw.getLng()) * fx);
  const points = [map.getCenter(), at(0.15, 0.15), at(0.85, 0.15), at(0.15, 0.85), at(0.85, 0.85)];
  const regions = await Promise.all(points.map((p) => regionAt(geocoder, p)));
  const unique = new Map();
  for (const region of regions) {
    if (region && !unique.has(region.code.slice(0, 5))) unique.set(region.code.slice(0, 5), region);
  }
  const guguns = await Promise.all([...unique.values()].map((r) => resolveGugun(r).catch(() => null)));
  return guguns.filter(Boolean);
}

/* ---------- 관광지·여행계획 지도의 '전기차 충전소' 스위치 ---------- */
// 켜면 지금 보이는 지도에 걸친 구군의 충전소를 불러와 작은 핀으로 표시하고, 지도를 옮기면 새 구군만 더 불러옴.
// onStatus('far' | 'loading' | 'loaded' | 'error', 충전소 수)

function createChargerLayer({ map, onStatus = () => {} }) {
  const geocoder = new kakao.maps.services.Geocoder();
  const clusterer = createChargerClusterer(null);
  const cache = new Map(); // '시도.구군' → 충전소 목록
  let visible = false;
  let token = 0;
  let shown = { key: '', count: 0 }; // 지금 그려 둔 구군들 - 같으면 다시 그리지 않음

  async function refresh() {
    if (!visible) return;
    if (map.getLevel() > CHARGER_LAYER_MAX_LEVEL) {
      clusterer.clear();
      shown = { key: '', count: 0 };
      onStatus('far', 0);
      return;
    }
    const current = ++token;
    try {
      const guguns = await gugunsInView(map, geocoder);
      const key = guguns.map((g) => `${g.sidoCode}.${g.gugunCode}`).sort().join(',');
      if (current !== token) return;
      if (key === shown.key) {
        onStatus('loaded', shown.count);
        return;
      }
      onStatus('loading', 0);
      const lists = await Promise.all(guguns.map(async ({ sidoCode, gugunCode }) => {
        const key = `${sidoCode}.${gugunCode}`;
        if (!cache.has(key)) cache.set(key, apiFetch('/api/chargers', { params: { sido: sidoCode, gugun: gugunCode } }).catch((e) => {
          cache.delete(key);
          throw e;
        }));
        return cache.get(key);
      }));
      if (current !== token || !visible) return;
      const stations = lists.flat();
      clusterer.clear();
      clusterer.addMarkers(createChargerMarkers(stations, (station) => openChargerInfo(map, station, { small: true }), { small: true }));
      shown = { key, count: stations.length };
      onStatus('loaded', stations.length);
    } catch (e) {
      console.error(e);
      if (current === token) onStatus('error', 0, e.message);
    }
  }

  kakao.maps.event.addListener(map, 'idle', () => {
    if (visible) refresh();
  });

  return {
    setVisible(value) {
      visible = value;
      clusterer.setMap(value ? map : null);
      if (value) refresh();
      else closeChargerInfo();
    },
  };
}

// 범례 항목 + 상태 문구 (map-ui.js 의 renderMapLegend / setLegendItemLabel 과 함께)
function chargerLegendItem() {
  return { icon: `<span class="legend-icons" aria-hidden="true">${chargerIconHtml(true, 16)}${chargerIconHtml(false, 16)}</span>`, label: '전기차 충전소 (초록: 지금 충전 가능)', key: 'charger' };
}

function chargerStatusHandler() {
  return (status, count, message) => {
    const labels = {
      far: '전기차 충전소 (지도를 확대하면 보여요)',
      loading: '전기차 충전소 불러오는 중...',
      loaded: `전기차 충전소 ${count}곳 (초록: 지금 충전 가능)`,
      error: `전기차 충전소를 불러오지 못했어요${message ? ` - ${message}` : ''}`,
    };
    setLegendItemLabel('charger', labels[status]);
  };
}
