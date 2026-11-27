/**
 * 지도 페이지 공통 UI (지역별 관광지 · 나의 여행계획 · 핫플 자랑하기)
 * 담당: 현서님 (지도)
 *
 * 세 페이지가 같은 모양·동작을 쓰도록 공통 부분을 모았습니다. 페이지마다 다른 것은 버튼(액션)뿐입니다.
 * - 관광지 카드: 지도 위 정보창 (사진·유형·주소·소개 한 문단 + 상세보기 + 페이지별 버튼)
 * - 상세보기 모달: 사진 슬라이드, 정보, 날씨·일출일몰, 문단으로 나눈 소개
 * - 지도 위 관광지 검색창 (TourAPI 키워드 검색)
 * - 주변 관광지 표시 (지도 중심 반경 안 관광지)
 * - '이 지도에서 다시 찾기' 버튼, 지도 설명(범례)
 *
 * 필요한 스크립트: tourapi.js, weather.js, lightbox.js (이 파일보다 먼저)
 * 페이지 HTML 에는 #map-search-* (검색창), #btn-search-here, #map-legend 가 있어야 합니다.
 */

/* ---------- 공통 계산 ---------- */

function formatMeters(meters) {
  return meters < 1000 ? `${Math.round(meters)}m` : `${(meters / 1000).toFixed(1)}km`;
}

// 두 LatLng 사이 거리 (m)
function distanceBetween(a, b) {
  const toRad = (deg) => (deg * Math.PI) / 180;
  const dLat = toRad(b.getLat() - a.getLat());
  const dLng = toRad(b.getLng() - a.getLng());
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(toRad(a.getLat())) * Math.cos(toRad(b.getLat())) * Math.sin(dLng / 2) ** 2;
  return 2 * 6371000 * Math.asin(Math.sqrt(h));
}

// 지금 보이는 지도 영역 (중심 + 화면 모서리까지 반경)
function currentMapArea(map) {
  const center = map.getCenter();
  return { lat: center.getLat(), lng: center.getLng(), radius: distanceBetween(center, map.getBounds().getNorthEast()) };
}

// 지도 위쪽 가운데 검색창이 가리는 높이 (지도를 맞출 때 위쪽 여백으로)
// 결과 목록은 잠깐 펼쳐졌다 접히는 것이라 빼고, 검색 입력줄만 계산 (목록까지 넣으면 지도가 너무 축소됨)
function mapTopPadding() {
  const form = document.querySelector('.app-map .map-search-form');
  const mapEl = document.getElementById('map');
  if (!form || isStackedLayout()) return 40;
  return Math.round(form.getBoundingClientRect().bottom - mapEl.getBoundingClientRect().top) + 30;
}

// 위치를 보여주기: 너무 멀리 있으면 확대하고, 위쪽 카드가 잘리지 않게 지도 가운데보다 조금 아래에 둠
function focusOnMap(map, position, { maxLevel = 4 } = {}) {
  markProgrammaticMove();
  if (map.getLevel() > maxLevel) map.setLevel(maxLevel);
  const offsetY = Math.min(150, map.getNode().offsetHeight * 0.18);
  const projection = map.getProjection();
  const point = projection.pointFromCoords(position);
  map.panTo(projection.coordsFromPoint(new kakao.maps.Point(point.x, point.y - offsetY)));
  if (isStackedLayout()) map.getNode().scrollIntoView({ behavior: 'smooth', block: 'center' });
}

/* ---------- 소개 글 문단 나누기 ---------- */

// 소개 글을 읽기 좋게 문단으로 나눔
// - 원문 줄바꿈으로 나누고, 한 문단이 너무 길면 문장 2~3개(약 170자)씩 끊음
// - '◎', '※', '*' 로 시작하는 줄은 참고 정보 상자로
function toOverviewBlocks(text) {
  const MAX_PARAGRAPH = 170;
  return String(text ?? '')
    .split(/\n+/)
    .map((line) => line.trim())
    .filter(Boolean)
    .flatMap((block) => {
      if (/^[◎※*]/.test(block)) return [{ note: true, text: block.replace(/^[◎※*]\s*/, '') }];
      const sentences = block.split(/(?<=[.!?])\s+/);
      const paragraphs = [];
      let current = '';
      sentences.forEach((sentence) => {
        if (current && current.length + sentence.length > MAX_PARAGRAPH) {
          paragraphs.push(current);
          current = '';
        }
        current = current ? `${current} ${sentence}` : sentence;
      });
      if (current) paragraphs.push(current);
      return paragraphs.map((paragraph) => ({ note: false, text: paragraph }));
    });
}

// 카드에 넣을 첫 문단
function overviewLead(text) {
  return toOverviewBlocks(text).find((block) => !block.note)?.text ?? '';
}

function renderOverview(container, text) {
  const blocks = toOverviewBlocks(text);
  if (blocks.length === 0) {
    container.innerHTML = '<p class="text-secondary mb-0">등록된 소개 글이 없습니다.</p>';
    return;
  }
  let isFirstParagraph = true;
  blocks.forEach(({ note, text: blockText }) => {
    const element = document.createElement('p');
    element.textContent = blockText; // 원문은 텍스트로만 넣음
    if (note) element.className = 'detail-note';
    else if (isFirstParagraph) element.className = 'detail-lead';
    if (!note) isFirstParagraph = false;
    container.appendChild(element);
  });
}

/* ---------- 페이지별 버튼 (카드·상세보기 공용) ---------- */
// action = { label, doneLabel, isDone: () => boolean, onClick: () => void, className }

function applyActionState(button, action) {
  const done = action.isDone?.() ?? false;
  button.disabled = done;
  button.textContent = done ? (action.doneLabel ?? action.label) : action.label;
}

/* ---------- 관광지 카드 (지도 위 정보창) ---------- */

const placeCardState = { overlay: null, element: null, attraction: null, actions: [], images: [] };

// large: 선택된 큰 핀 위에 띄울 때 (핀 높이만큼 더 띄움)
function openPlaceCard(map, attraction, { actions = [], large = false } = {}) {
  closePlaceCard();

  const card = document.createElement('div');
  card.className = `map-info place-card${large ? ' is-large' : ''}`;
  card.innerHTML = `
    <div class="map-info-header">
      <strong title="${escapeHtml(attraction.title)}">${escapeHtml(attraction.title)}</strong>
      <button type="button" class="btn-close btn-sm" data-card="close" aria-label="정보창 닫기"></button>
    </div>
    <div class="map-info-body">
      ${attraction.image
        ? `<button type="button" class="zoomable map-info-img" data-card="zoom" aria-label="${escapeHtml(attraction.title)} 사진 크게 보기">
             <img src="${escapeHtml(attraction.image)}" alt="${escapeHtml(attraction.title)}" />
           </button>`
        : '<div class="map-info-noimg">사진 없음</div>'}
      <div class="min-w-0">
        <div class="mb-1">${typeBadgeHtml(attraction.contentTypeId)}</div>
        <p class="place-card-addr">${escapeHtml(attraction.addr || '주소 정보 없음')}</p>
        ${attraction.tel ? `<p class="place-card-tel">${escapeHtml(attraction.tel)}</p>` : ''}
      </div>
    </div>
    <div class="place-card-lead" aria-live="polite">
      <span class="skeleton skeleton-line"></span>
      <span class="skeleton skeleton-line" style="width: 70%"></span>
    </div>
    <div class="map-info-actions">
      <button type="button" class="btn btn-sm btn-outline-secondary" data-card="detail">상세보기</button>
      ${actions.map((action, i) => `<button type="button" class="btn btn-sm ${action.className ?? 'btn-primary'}" data-card-action="${i}"></button>`).join('')}
    </div>`;

  Object.assign(placeCardState, { element: card, attraction, actions, images: attraction.image ? [{ src: attraction.image, caption: attraction.title }] : [] });
  syncPlaceCardActions();

  card.addEventListener('click', (event) => {
    const target = event.target.closest('[data-card], [data-card-action]');
    if (!target) return;
    if (target.dataset.card === 'close') closePlaceCard();
    if (target.dataset.card === 'zoom') openLightbox(placeCardState.images, 0);
    if (target.dataset.card === 'detail') openAttractionDetail(attraction, { action: actions[0] });
    if (target.dataset.cardAction !== undefined) {
      actions[Number(target.dataset.cardAction)].onClick();
      syncPlaceCardActions();
      syncDetailAction();
    }
  });
  // 카드 안에서 스크롤/드래그할 때 지도가 같이 움직이지 않도록
  ['wheel', 'mousedown', 'touchstart'].forEach((type) => card.addEventListener(type, (event) => event.stopPropagation()));

  // 소개 글이 나중에 들어와 카드가 커지는데, 카카오 오버레이는 처음 높이로 위치를 잡아 아래로 늘어나며 핀을 가림.
  // 높이 0 인 기준점에 카드를 아래 기준으로 붙여서 항상 위로만 커지게 함
  const anchor = document.createElement('div');
  anchor.className = 'map-info-anchor';
  anchor.appendChild(card);
  placeCardState.overlay = new kakao.maps.CustomOverlay({
    content: anchor,
    position: new kakao.maps.LatLng(attraction.lat, attraction.lng),
    zIndex: 10,
    clickable: true,
  });
  placeCardState.overlay.setMap(map);

  // 소개 첫 문단 (상세 정보는 캐시되므로 상세보기를 열 때 다시 부르지 않음)
  const lead = card.querySelector('.place-card-lead');
  fetchAttractionDetail(attraction.contentId)
    .then((detail) => {
      if (placeCardState.element !== card) return; // 그사이 다른 곳을 열었음
      placeCardState.images = detail.images.map((src, i) => ({ src, caption: `${detail.title} (${i + 1}/${detail.images.length})` }));
      const text = overviewLead(detail.overview);
      if (!text) {
        lead.remove();
        return;
      }
      lead.innerHTML = '<p></p>';
      lead.firstChild.textContent = text;
    })
    .catch((e) => {
      console.error(e);
      if (placeCardState.element === card) lead.remove();
    });
}

function closePlaceCard() {
  placeCardState.overlay?.setMap(null);
  Object.assign(placeCardState, { overlay: null, element: null, attraction: null, actions: [] });
}

// 카드 버튼을 지금 상태에 맞춤 (예: 여행계획에 이미 담김)
function syncPlaceCardActions() {
  placeCardState.element?.querySelectorAll('[data-card-action]').forEach((button) => {
    applyActionState(button, placeCardState.actions[Number(button.dataset.cardAction)]);
  });
}

/* ---------- 상세보기 모달 ---------- */

// 상세 정보 행 아이콘 (Bootstrap Icons 1.11.3, MIT License)
const DETAIL_ICONS = {
  addr: '<path d="M8 16s6-5.686 6-10A6 6 0 0 0 2 6c0 4.314 6 10 6 10m0-7a3 3 0 1 1 0-6 3 3 0 0 1 0 6"/>',
  zipcode: '<path d="M4 4a3 3 0 0 0-3 3v6h6V7a3 3 0 0 0-3-3m0-1h8a4 4 0 0 1 4 4v6a1 1 0 0 1-1 1H1a1 1 0 0 1-1-1V7a4 4 0 0 1 4-4m2.646 1A4 4 0 0 1 8 7v6h7V7a3 3 0 0 0-3-3z"/> <path d="M11.793 8.5H9v-1h5a.5.5 0 0 1 .5.5v1a.5.5 0 0 1-.5.5h-1a.5.5 0 0 1-.354-.146zM5 7c0 .552-.448 0-1 0s-1 .552-1 0a1 1 0 0 1 2 0"/>',
  tel: '<path fill-rule="evenodd" d="M1.885.511a1.745 1.745 0 0 1 2.61.163L6.29 2.98c.329.423.445.974.315 1.494l-.547 2.19a.68.68 0 0 0 .178.643l2.457 2.457a.68.68 0 0 0 .644.178l2.189-.547a1.75 1.75 0 0 1 1.494.315l2.306 1.794c.829.645.905 1.87.163 2.611l-1.034 1.034c-.74.74-1.846 1.065-2.877.702a18.6 18.6 0 0 1-7.01-4.42 18.6 18.6 0 0 1-4.42-7.009c-.362-1.03-.037-2.137.703-2.877z"/>',
  homepage: '<path d="M0 8a8 8 0 1 1 16 0A8 8 0 0 1 0 8m7.5-6.923c-.67.204-1.335.82-1.887 1.855q-.215.403-.395.872c.705.157 1.472.257 2.282.287zM4.249 3.539q.214-.577.481-1.078a7 7 0 0 1 .597-.933A7 7 0 0 0 3.051 3.05q.544.277 1.198.49zM3.509 7.5c.036-1.07.188-2.087.436-3.008a9 9 0 0 1-1.565-.667A6.96 6.96 0 0 0 1.018 7.5zm1.4-2.741a12.3 12.3 0 0 0-.4 2.741H7.5V5.091c-.91-.03-1.783-.145-2.591-.332M8.5 5.09V7.5h2.99a12.3 12.3 0 0 0-.399-2.741c-.808.187-1.681.301-2.591.332zM4.51 8.5c.035.987.176 1.914.399 2.741A13.6 13.6 0 0 1 7.5 10.91V8.5zm3.99 0v2.409c.91.03 1.783.145 2.591.332.223-.827.364-1.754.4-2.741zm-3.282 3.696q.18.469.395.872c.552 1.035 1.218 1.65 1.887 1.855V11.91c-.81.03-1.577.13-2.282.287zm.11 2.276a7 7 0 0 1-.598-.933 9 9 0 0 1-.481-1.079 8.4 8.4 0 0 0-1.198.49 7 7 0 0 0 2.276 1.522zm-1.383-2.964A13.4 13.4 0 0 1 3.508 8.5h-2.49a6.96 6.96 0 0 0 1.362 3.675c.47-.258.995-.482 1.565-.667m6.728 2.964a7 7 0 0 0 2.275-1.521 8.4 8.4 0 0 0-1.197-.49 9 9 0 0 1-.481 1.078 7 7 0 0 1-.597.933M8.5 11.909v3.014c.67-.204 1.335-.82 1.887-1.855q.216-.403.395-.872A12.6 12.6 0 0 0 8.5 11.91zm3.555-.401c.57.185 1.095.409 1.565.667A6.96 6.96 0 0 0 14.982 8.5h-2.49a13.4 13.4 0 0 1-.437 3.008M14.982 7.5a6.96 6.96 0 0 0-1.362-3.675c-.47.258-.995.482-1.565.667.248.92.4 1.938.437 3.008zM11.27 2.461q.266.502.482 1.078a8.4 8.4 0 0 0 1.196-.49 7 7 0 0 0-2.275-1.52c.218.283.418.597.597.932m-.488 1.343a8 8 0 0 0-.395-.872C9.835 1.897 9.17 1.282 8.5 1.077V4.09c.81-.03 1.577-.13 2.282-.287z"/>',
  photos: '<path d="M4.502 9a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3"/> <path d="M14.002 13a2 2 0 0 1-2 2h-10a2 2 0 0 1-2-2V5A2 2 0 0 1 2 3a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v8a2 2 0 0 1-1.998 2M14 2H4a1 1 0 0 0-1 1h9.002a2 2 0 0 1 2 2v7A1 1 0 0 0 15 11V3a1 1 0 0 0-1-1M2.002 4a1 1 0 0 0-1 1v8l2.646-2.354a.5.5 0 0 1 .63-.062l2.66 1.773 3.71-3.71a.5.5 0 0 1 .577-.094l1.777 1.947V5a1 1 0 0 0-1-1z"/>',
};

function detailIcon(name) {
  return `<svg class="detail-fact-icon" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">${DETAIL_ICONS[name]}</svg>`;
}

const detailState = { attraction: null, images: [], action: null };

// 모달은 처음 열 때 한 번만 만들어 body 에 붙임 (세 페이지 공용)
function ensureDetailModal() {
  if (document.getElementById('detailModal')) return;
  document.body.insertAdjacentHTML('beforeend', `
    <div class="modal fade detail-modal" id="detailModal" tabindex="-1" aria-labelledby="detailModalLabel" aria-hidden="true">
      <div class="modal-dialog modal-lg modal-dialog-centered modal-dialog-scrollable">
        <div class="modal-content">
          <!-- 제목은 사진 위에 크게 표시하고, 머리말은 닫기 버튼만 사진 위에 띄움 -->
          <div class="modal-header detail-header">
            <h1 class="visually-hidden" id="detailModalLabel"></h1>
            <button type="button" class="btn-close detail-close" data-bs-dismiss="modal" aria-label="닫기"></button>
          </div>
          <div class="modal-body p-0" id="detail-body"></div>
          <div class="modal-footer">
            <small class="text-secondary me-auto">출처: 한국관광공사 TourAPI · 기상청 · 한국천문연구원</small>
            <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">닫기</button>
            <button type="button" class="btn btn-primary" id="detail-action-btn" hidden></button>
          </div>
        </div>
      </div>
    </div>`);

  document.getElementById('detail-body').addEventListener('click', (event) => {
    const zoom = event.target.closest('[data-zoom]');
    if (zoom) openLightbox(detailState.images, Number(zoom.dataset.zoom));
    if (event.target.closest('[data-zoom-current]')) {
      const active = document.querySelector('#detail-carousel .carousel-item.active [data-zoom]');
      openLightbox(detailState.images, Number(active?.dataset.zoom ?? 0));
    }
    const toggle = event.target.closest('[data-action="toggle-overview"]');
    if (toggle) {
      const expanded = document.querySelector('.detail-overview').classList.toggle('is-expanded');
      toggle.textContent = expanded ? '접기' : '전체 소개 보기';
      toggle.setAttribute('aria-expanded', String(expanded));
    }
    if (event.target.closest('[data-action="ai-guide"]')) requestAiGuide();
    const suggestion = event.target.closest('[data-ai-suggest]');
    if (suggestion && !suggestion.disabled) {
      const input = document.getElementById('detail-ai-question');
      if (input) input.value = suggestion.dataset.aiSuggest;
      requestAiGuide();
    }
  });
  document.getElementById('detail-action-btn').addEventListener('click', () => {
    detailState.action?.onClick();
    syncDetailAction();
    syncPlaceCardActions();
  });
}

function syncDetailAction() {
  const button = document.getElementById('detail-action-btn');
  if (!button) return;
  button.hidden = !detailState.action;
  if (detailState.action) applyActionState(button, detailState.action);
}

// 불러오는 동안 보여줄 뼈대 (반짝이는 회색 블록)
function detailSkeletonHtml() {
  return `
    <div class="detail-skeleton" role="status" aria-label="상세 정보를 불러오는 중">
      <div class="skeleton skeleton-hero"></div>
      <div class="detail-content">
        <div class="skeleton skeleton-line" style="width: 45%"></div>
        <div class="skeleton skeleton-line" style="width: 70%"></div>
        <div class="skeleton skeleton-block"></div>
        <div class="skeleton skeleton-line"></div>
        <div class="skeleton skeleton-line" style="width: 85%"></div>
      </div>
    </div>`;
}

async function openAttractionDetail(attraction, { action = null } = {}) {
  ensureDetailModal();
  Object.assign(detailState, { attraction, action, images: [] });
  document.getElementById('detailModalLabel').textContent = attraction.title;
  syncDetailAction();

  const body = document.getElementById('detail-body');
  body.innerHTML = detailSkeletonHtml();
  body.scrollTop = 0;
  bootstrap.Modal.getOrCreateInstance(document.getElementById('detailModal')).show();

  try {
    const detail = await fetchAttractionDetail(attraction.contentId);
    if (detailState.attraction !== attraction) return; // 그사이 다른 관광지를 열었음
    renderDetail(detail);
  } catch (e) {
    console.error(e);
    if (detailState.attraction === attraction) {
      body.innerHTML = `<p class="text-danger text-center py-5 px-4 mb-0">${escapeHtml(e.message)}</p>`;
    }
  }
}

function renderDetail(detail) {
  const { images, title } = detail;
  detailState.images = images.map((src, i) => ({ src, caption: `${title} (${i + 1}/${images.length})` }));

  // 사진: 위쪽을 꽉 채우는 슬라이드, 이름·유형은 사진 위에
  const slides = images.length === 0
    ? '<div class="detail-hero-empty" aria-hidden="true"></div>'
    : `
      <div id="detail-carousel" class="carousel slide carousel-fade h-100">
        <div class="carousel-inner h-100">
          ${images.map((src, i) => `
            <div class="carousel-item h-100 ${i === 0 ? 'active' : ''}">
              <button type="button" class="zoomable detail-slide" data-zoom="${i}" aria-label="${escapeHtml(title)} 사진 ${i + 1} 크게 보기">
                <img src="${escapeHtml(src)}" alt="${escapeHtml(title)} 사진 ${i + 1}" ${i > 0 ? 'loading="lazy"' : ''} />
              </button>
            </div>`).join('')}
        </div>
        ${images.length > 1 ? `
          <button class="carousel-control-prev detail-nav" type="button" data-bs-target="#detail-carousel" data-bs-slide="prev">
            <span class="carousel-control-prev-icon" aria-hidden="true"></span><span class="visually-hidden">이전 사진</span>
          </button>
          <button class="carousel-control-next detail-nav" type="button" data-bs-target="#detail-carousel" data-bs-slide="next">
            <span class="carousel-control-next-icon" aria-hidden="true"></span><span class="visually-hidden">다음 사진</span>
          </button>` : ''}
      </div>`;

  const facts = [
    ['addr', '주소', escapeHtml(detail.addr || '정보 없음')],
    detail.zipcode && ['zipcode', '우편번호', escapeHtml(detail.zipcode)],
    detail.tel && ['tel', '전화', escapeHtml(detail.tel)],
    detail.homepage && ['homepage', '홈페이지',
      // 주소가 길어서 도메인만 보여주고, 누르면 전체 주소로 이동
      `<a href="${escapeHtml(detail.homepage)}" target="_blank" rel="noopener noreferrer" title="${escapeHtml(detail.homepage)}">${escapeHtml(new URL(detail.homepage).hostname)} ↗</a>`],
  ].filter(Boolean);

  const body = document.getElementById('detail-body');
  body.innerHTML = `
    <div class="detail-hero">
      ${slides}
      ${images.length > 0 ? `
        <button type="button" class="detail-photo-btn" data-zoom-current>
          ${detailIcon('photos')}<span id="detail-photo-count">1 / ${images.length}</span>
        </button>` : ''}
      <div class="detail-hero-text">
        ${typeBadgeHtml(detail.contentTypeId)}
        <h2 class="detail-title">${escapeHtml(title)}</h2>
      </div>
    </div>

    <div class="detail-content">
      <ul class="detail-facts list-unstyled">
        ${facts.map(([icon, label, value]) => `
          <li>
            <span class="detail-fact-badge">${detailIcon(icon)}</span>
            <span class="min-w-0"><span class="detail-fact-label">${label}</span><span class="detail-fact-value">${value}</span></span>
          </li>`).join('')}
      </ul>

      <section class="detail-section detail-ai" aria-labelledby="detail-ai-title">
        <div class="detail-ai-head">
          <span class="detail-ai-icon" aria-hidden="true">${AI_ICONS.spark}</span>
          <div class="min-w-0">
            <h3 id="detail-ai-title" class="detail-ai-title">AI 여행 안내</h3>
            <p class="detail-ai-desc">궁금한 점을 적으면 필요한 정보만 조회해 답해드려요. 비워 두면 방문 참고점을 알려드려요.</p>
          </div>
        </div>
        <div class="detail-ai-ask">
          <label for="detail-ai-question" class="visually-hidden">AI에게 물어볼 내용</label>
          <input id="detail-ai-question" type="text" class="detail-ai-input" maxlength="500" autocomplete="off"
            placeholder="예: 지금 가면 춥지 않을까요?">
          <button type="button" class="detail-ai-send" data-action="ai-guide"><span class="detail-ai-send-label">물어보기</span>${AI_ICONS.send}</button>
        </div>
        <div class="detail-ai-suggest" role="group" aria-label="추천 질문">
          ${AI_SUGGESTIONS.map((q) => `<button type="button" class="detail-ai-chip" data-ai-suggest="${escapeHtml(q)}">${escapeHtml(q)}</button>`).join('')}
        </div>
        <div id="detail-ai-result" class="detail-ai-result" role="status" aria-live="polite" hidden></div>
      </section>

      <section class="detail-section" aria-labelledby="detail-overview-title">
        <h3 id="detail-overview-title" class="detail-section-title">소개</h3>
        <div class="detail-overview"></div>
        <button type="button" class="detail-more" data-action="toggle-overview" aria-expanded="false" hidden>전체 소개 보기</button>
      </section>

      <section class="detail-section" aria-labelledby="detail-weather-title">
        <h3 id="detail-weather-title" class="detail-section-title">날씨 · 일출/일몰</h3>
        <div id="detail-weather" class="detail-weather">
          <div class="skeleton skeleton-block mb-0"></div>
        </div>
      </section>
    </div>`;

  const overview = body.querySelector('.detail-overview');
  renderOverview(overview, detail.overview);
  // 긴 소개 글은 앞부분만 보이고 '전체 소개 보기'로 펼침.
  // 높이는 모달이 화면에 보인 뒤에 재야 함 (캐시된 상세는 모달이 열리기 전에 그려져 높이가 0으로 나옴)
  const measureOverview = () => {
    if (!overview.isConnected) return; // 그사이 다른 관광지를 열었음
    const toggle = body.querySelector('[data-action="toggle-overview"]');
    if (overview.scrollHeight > overview.clientHeight + 4) toggle.hidden = false;
    else overview.classList.add('is-expanded'); // 짧으면 흐림 처리 없이
  };
  const modalEl = document.getElementById('detailModal');
  if (!modalEl.classList.contains('show')) modalEl.addEventListener('shown.bs.modal', measureOverview, { once: true });
  else requestAnimationFrame(measureOverview);

  body.querySelector('#detail-ai-question')?.addEventListener('keydown', (event) => {
    if (event.key !== 'Enter' || event.isComposing) return; // 한글 조합 중 Enter는 무시
    event.preventDefault();
    requestAiGuide();
  });

  body.querySelector('#detail-carousel')?.addEventListener('slid.bs.carousel', (event) => {
    document.getElementById('detail-photo-count').textContent = `${event.to + 1} / ${images.length}`;
  });
  renderDetailWeather(detail);
}

const AI_SUGGESTIONS = ['지금 가면 춥지 않을까요?', '어떤 곳인가요?', '주변에 뭐가 있어요?'];
const AI_ICONS = {
  spark: '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M12 2.5l1.9 5.6 5.6 1.9-5.6 1.9L12 17.5l-1.9-5.6L4.5 10l5.6-1.9L12 2.5zM18.5 14.5l.9 2.6 2.6.9-2.6.9-.9 2.6-.9-2.6-2.6-.9 2.6-.9.9-2.6z"/></svg>',
  send: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12h14M13 6l6 6-6 6"/></svg>',
  ATTRACTION: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 21s-7-6.2-7-11.5A7 7 0 0 1 19 9.5C19 14.8 12 21 12 21z"/><circle cx="12" cy="9.5" r="2.5"/></svg>',
  WEATHER: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3v1.5M5.6 5.6l1 1M3 12h1.5M17.4 6.6l1-1"/><path d="M8.5 13a3.5 3.5 0 1 1 6.8-1.2"/><path d="M8 20h9a3 3 0 0 0 0-6 4.5 4.5 0 0 0-8.6 1.2A2.4 2.4 0 0 0 8 20z"/></svg>',
};

/** 서버가 붙인 마지막 '출처:' 줄을 본문과 분리합니다. */
function splitAiSource(answer) {
  const match = /\n*출처:\s*([^\n]+)\s*$/.exec(answer || '');
  return match ? [answer.slice(0, match.index).trim(), match[1].trim()] : [(answer || '').trim(), ''];
}

/** 답변 자리(스트리밍 중 글자가 채워짐) + 조회한 날씨 수치 + 실행한 조회 단계. 출처는 답변이 끝나면 채웁니다. */
function aiResultHtml({ plan, resource }) {
  const weather = resource?.weather;
  const facts = weather
    ? [weather.temp != null && `${weather.temp}°C`, weather.humidity != null && `습도 ${weather.humidity}%`, weather.wind != null && `바람 ${weather.wind}m/s`].filter(Boolean)
    : [];
  const steps = (plan?.steps || []).map((s, i) => `${i ? '<span class="detail-ai-arrow" aria-hidden="true">→</span>' : ''}<span class="detail-ai-step">${AI_ICONS[s.name] || ''}${escapeHtml(s.label)}</span>`).join('');
  return `
    <div class="detail-ai-answer is-streaming"><p></p></div>
    ${facts.length ? `<div class="detail-ai-facts" aria-label="조회한 현재 날씨">${facts.map((f) => `<span>${escapeHtml(f)}</span>`).join('')}</div>` : ''}
    <div class="detail-ai-meta${steps ? '' : ' is-empty'}">
      ${steps ? `<div class="detail-ai-plan"><span class="detail-ai-meta-label">실행한 조회</span>${steps}${plan.fallback ? '<span class="detail-ai-note">기본 계획으로 조회</span>' : ''}</div>` : ''}
      <p class="detail-ai-source" hidden></p>
    </div>`;
}

/** 서버가 출처까지 정리한 최종 답변으로 바꿉니다. */
function finishAiResult(result, answer) {
  const [body, source] = splitAiSource(answer);
  const box = result.querySelector('.detail-ai-answer');
  box.classList.remove('is-streaming');
  box.classList.add('is-done');
  box.innerHTML = body.split(/\n{2,}/).map((p) => `<p>${escapeHtml(p)}</p>`).join('');
  const sourceLine = result.querySelector('.detail-ai-source');
  if (source && sourceLine) {
    sourceLine.textContent = `출처 · ${source}`;
    sourceLine.hidden = false;
    sourceLine.parentElement.classList.remove('is-empty');
  }
}

/**
 * Planner 방식 스트리밍(SSE)을 읽습니다. plan → delta… → done 순서로 오며, 실패하면 error가 옵니다.
 * 스트리밍을 쓸 수 없는 환경이면 { unsupported: true } 오류를 던져 일반 요청으로 대신하게 합니다.
 */
async function streamAiGuide(body, { onPlan, onDelta }) {
  let response;
  try {
    response = await fetch(pageUrl('/api/ai/trips/planned/stream'), {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Accept: 'text/event-stream' },
      body: JSON.stringify(body),
    });
  } catch {
    throw new Error('서버에 연결하지 못했습니다. 잠시 후 다시 시도해주세요.');
  }
  if (!response.ok || !response.body || typeof TextDecoder === 'undefined') throw Object.assign(new Error('stream unsupported'), { unsupported: true });

  const reader = response.body.getReader();
  const decoder = new TextDecoder();
  let buffer = '';
  for (;;) {
    const { value, done } = await reader.read();
    if (done) break;
    buffer += decoder.decode(value, { stream: true });
    let boundary;
    while ((boundary = buffer.search(/\r?\n\r?\n/)) >= 0) {
      const frame = buffer.slice(0, boundary);
      buffer = buffer.slice(boundary).replace(/^\r?\n\r?\n/, '');
      let event = 'message';
      const data = [];
      frame.split(/\r?\n/).forEach((line) => {
        if (line.startsWith('event:')) event = line.slice(6).trim();
        else if (line.startsWith('data:')) data.push(line.slice(5).replace(/^ /, ''));
      });
      if (!data.length) continue;
      const payload = JSON.parse(data.join('\n'));
      if (event === 'plan') onPlan(payload);
      else if (event === 'delta') onDelta(payload.text);
      else if (event === 'done') return payload;
      else if (event === 'error') throw new Error(payload.message || 'AI 안내를 받지 못했습니다.');
    }
  }
  throw new Error('AI 응답이 중간에 끊겼어요. 다시 시도해주세요.');
}

async function requestAiGuide() {
  const target = detailState.attraction;
  const section = document.querySelector('.detail-ai');
  const button = document.querySelector('[data-action="ai-guide"]');
  const result = document.getElementById('detail-ai-result');
  const question = document.getElementById('detail-ai-question')?.value.trim() ?? '';
  if (!target || !section || !button || !result || section.classList.contains('is-loading')) return;
  const label = button.querySelector('.detail-ai-send-label');
  const chips = section.querySelectorAll('[data-ai-suggest]');
  section.classList.add('is-loading');
  button.disabled = true;
  chips.forEach((chip) => { chip.disabled = true; });
  if (label) label.textContent = '작성 중';
  result.hidden = false;
  result.setAttribute('aria-busy', 'true');
  result.innerHTML = `
    <div class="detail-ai-thinking"><span class="detail-ai-dots" aria-hidden="true"><i></i><i></i><i></i></span>필요한 정보를 고르고 조회하는 중이에요</div>
    <div class="detail-ai-skeleton" aria-hidden="true"><span></span><span></span><span></span></div>`;
  const stale = () => !result.isConnected || detailState.attraction !== target;
  const body = { contentId: target.contentId, question };
  try {
    // Planner 방식 (F1206): 서버가 계획한 조회만 실행하고 그 결과로 답합니다.
    // 조회가 끝나면 날씨 수치와 실행한 조회를 먼저 보여 주고, 답변은 생성되는 대로 이어서 보여 줍니다.
    let final;
    try {
      final = await streamAiGuide(body, {
        onPlan: (prepared) => { if (!stale()) result.innerHTML = aiResultHtml(prepared); },
        onDelta: (text) => {
          const paragraph = stale() ? null : result.querySelector('.detail-ai-answer.is-streaming p');
          if (paragraph) paragraph.textContent += text;
        },
      });
    } catch (e) {
      if (!e.unsupported) throw e;
      final = await apiFetch('/api/ai/trips/planned', { method: 'POST', body });
      if (!stale()) result.innerHTML = aiResultHtml(final);
    }
    if (stale()) return;
    if (!result.querySelector('.detail-ai-answer')) result.innerHTML = aiResultHtml(final);
    finishAiResult(result, final.answer);
    if (label) label.textContent = '다시 묻기';
  } catch (e) {
    if (!result.isConnected || detailState.attraction !== target) return;
    result.innerHTML = `<p class="detail-ai-error">${escapeHtml(e.message)}</p>`;
    if (label) label.textContent = '다시 시도';
  } finally {
    if (result.isConnected && detailState.attraction === target) {
      section.classList.remove('is-loading');
      result.setAttribute('aria-busy', 'false');
      button.disabled = false;
      chips.forEach((chip) => { chip.disabled = false; });
    }
  }
}

// 상세보기 날씨: 현재 날씨 + 일출·일몰 + 3일 예보 (하나가 실패해도 나머지는 표시)
async function renderDetailWeather(detail) {
  const target = detailState.attraction;
  const { lat, lng } = detail;
  const [now, forecast, sun] = await Promise.allSettled([
    fetchCurrentWeather(lat, lng),
    fetchForecast(lat, lng),
    fetchSunTimes(lat, lng, toDateString()),
  ]);
  const container = document.getElementById('detail-weather');
  if (detailState.attraction !== target || !container) return; // 그사이 다른 관광지를 열었음

  [now, forecast, sun].filter((r) => r.status === 'rejected').forEach((r) => console.error(r.reason));

  let nowHtml = '<p class="text-secondary mb-0">현재 날씨를 불러오지 못했습니다.</p>';
  if (now.status === 'fulfilled' && now.value.temp !== null) {
    const { temp, humidity, wind } = now.value;
    const [label, icon] = describeWeather(now.value);
    nowHtml = `
      <span class="weather-now-icon" aria-hidden="true">${icon}</span>
      <div>
        <div class="weather-now-temp">${formatTemp(temp)}<span>${label}</span></div>
        <div class="weather-now-meta">습도 ${humidity ?? '-'}% · 바람 ${wind ?? '-'}m/s · 지금</div>
      </div>`;
  }

  const sunHtml = sun.status === 'fulfilled'
    ? `<span class="sun-pill"><span aria-hidden="true">🌅</span>일출 <strong>${sun.value.sunrise}</strong></span>
       <span class="sun-pill"><span aria-hidden="true">🌇</span>일몰 <strong>${sun.value.sunset}</strong></span>
       <span class="weather-now-meta">${escapeHtml(sun.value.location)} 기준</span>`
    : '<span class="weather-now-meta">일출·일몰 정보 없음</span>';

  const days = forecast.status === 'fulfilled' ? Object.entries(forecast.value.daily).slice(0, 4) : [];
  const daysHtml = days.length === 0
    ? '<p class="small text-secondary mb-0">예보를 불러오지 못했습니다.</p>'
    : `<ul class="weather-days list-unstyled mb-0">
        ${days.map(([date, day]) => {
          const [label, icon] = describeWeather(day);
          return `
            <li>
              <span class="weather-day-name">${formatRelativeDay(date)}</span>
              <span class="weather-day-icon" aria-hidden="true">${icon}</span>
              <span class="visually-hidden">${label}</span>
              <span class="weather-day-temp"><span class="text-primary">${formatTemp(day.min)}</span> / <span class="text-danger">${formatTemp(day.max)}</span></span>
              <span class="weather-day-pop">💧 ${day.pop}%</span>
            </li>`;
        }).join('')}
      </ul>`;

  container.innerHTML = `
    <div class="weather-now">
      <div class="d-flex align-items-center gap-3">${nowHtml}</div>
      <div class="weather-sun">${sunHtml}</div>
    </div>
    ${daysHtml}`;
}

/* ---------- 지도 위 관광지 검색창 (TourAPI 키워드 검색) ---------- */
// 검색창은 지도 위, 결과는 왼쪽 패널(#search-panel)에 보여줘서 지도를 가리지 않음. 결과는 지도에도 유형별 핀으로.
// 결과를 보는 동안 패널의 원래 내용(관광지 목록 / 여행지 목록 / 핫플 등록)은 잠깐 숨기고,
// '← 돌아가기'로 원래 내용으로 돌아가도 결과 핀은 남음. 지도 위 '검색 결과 N건 보기'로 다시 열 수 있음.
// itemAction: 목록 항목 오른쪽 버튼 { render(attraction, index) → html, onClick(attraction, index) }
// isHidden: 핀을 숨길 결과 (예: 여행계획에 이미 담아서 번호 핀이 있는 곳)

const searchPanelState = { active: false, open: false, count: 0 };

// active: 검색 결과(또는 검색 중)가 있는지, open: 패널에 결과를 펼쳐 보여줄지
function updateSearchPanel() {
  const { active, open, count } = searchPanelState;
  const panel = document.getElementById('search-panel');
  const showing = active && open;
  panel.hidden = !showing;
  panel.closest('.app-panel').classList.toggle('is-searching', showing);
  const toggle = document.getElementById('map-search-toggle');
  toggle.hidden = !(active && !open);
  toggle.textContent = `검색 결과 ${count}건 보기`;
}

function setSearchActive(active, count = 0) {
  Object.assign(searchPanelState, { active, count, open: active });
  updateSearchPanel();
}

function setMapSearchListOpen(open) {
  searchPanelState.open = open;
  updateSearchPanel();
  if (open && isStackedLayout()) document.getElementById('search-panel').scrollIntoView({ behavior: 'smooth', block: 'start' });
}

// 돌아가기 / 다시 보기 버튼 (세 페이지 공통, 페이지 로드 시 한 번)
document.addEventListener('DOMContentLoaded', () => {
  document.getElementById('map-search-back')?.addEventListener('click', () => setMapSearchListOpen(false));
  document.getElementById('map-search-toggle')?.addEventListener('click', () => setMapSearchListOpen(true));
});

function createAttractionSearch({ map, onSelect, onClear, itemAction = null, isHidden = () => false }) {
  const form = document.getElementById('map-search-form');
  const input = document.getElementById('map-search-input');
  const list = document.getElementById('map-search-list');
  let results = null; // null: 검색 전
  let markers = [];
  let selected = null;
  let token = 0;

  function renderMarkers() {
    markers.forEach((marker) => marker?.setMap(null));
    markers = (results ?? []).map((attraction, i) => {
      if (isHidden(attraction)) return null;
      const marker = new kakao.maps.Marker({
        map,
        position: new kakao.maps.LatLng(attraction.lat, attraction.lng),
        title: attraction.title,
        image: getMarkerImage(attraction.contentTypeId, { large: i === selected }),
        zIndex: i === selected ? 8 : 6,
      });
      kakao.maps.event.addListener(marker, 'click', () => select(i));
      return marker;
    });
  }

  function render() {
    renderMarkers();
    if (results === null) {
      list.innerHTML = '';
      return;
    }
    document.getElementById('map-search-count').textContent = `검색 결과 ${results.length}건`;
    searchPanelState.count = results.length;
    updateSearchPanel();
    list.innerHTML = results.length === 0
      ? '<li class="list-group-item small text-secondary">검색 결과가 없습니다.</li>'
      : results.map((a, i) => `
        <li class="list-group-item search-item ${i === selected ? 'is-selected' : ''}" data-index="${i}">
          <button type="button" class="search-item-main" data-search-select="${i}" title="지도에서 보기">
            ${typeIconHtml(a.contentTypeId, { size: 28 })}
            <span class="min-w-0">
              <span class="search-item-title">${escapeHtml(a.title)}</span>
              <span class="search-item-sub">${CONTENT_TYPES[a.contentTypeId] ?? '기타'} · ${escapeHtml(a.addr || '주소 정보 없음')}</span>
            </span>
          </button>
          ${itemAction ? itemAction.render(a, i) : ''}
        </li>`).join('');
  }

  async function search(keyword) {
    const current = ++token;
    results = null;
    selected = null;
    render();
    document.getElementById('map-search-count').textContent = '검색 중...';
    list.innerHTML = '<li class="list-group-item small text-secondary">검색 중...</li>';
    setSearchActive(true);
    try {
      const found = await searchAttractions(keyword);
      if (current !== token) return;
      results = found;
    } catch (e) {
      console.error(e);
      if (current === token) list.innerHTML = `<li class="list-group-item small text-danger">${escapeHtml(e.message)}</li>`;
      return;
    }
    closePlaceCard();
    render();
    if (results.length > 0) {
      const padding = mapTopPadding();
      fitMapBounds(map, results.map((a) => new kakao.maps.LatLng(a.lat, a.lng)), { padding: [padding, 60, 50, 50] });
    }
    if (results.length === 1) select(0);
  }

  function select(index) {
    if (!results?.[index]) return;
    selected = index;
    list.querySelectorAll('.search-item').forEach((li) => li.classList.toggle('is-selected', Number(li.dataset.index) === index));
    markers.forEach((marker, i) => {
      marker?.setImage(getMarkerImage(results[i].contentTypeId, { large: i === index }));
      marker?.setZIndex(i === index ? 8 : 6);
    });
    list.querySelector('.search-item.is-selected')?.scrollIntoView({ block: 'nearest' });
    onSelect(results[index], index, { large: Boolean(markers[index]) });
  }

  function clear() {
    token++;
    results = null;
    selected = null;
    input.value = '';
    render();
    setSearchActive(false);
    closePlaceCard();
    onClear?.();
  }

  form.addEventListener('submit', (event) => {
    event.preventDefault();
    const keyword = input.value.trim();
    if (keyword) search(keyword);
  });
  list.addEventListener('click', (event) => {
    const selectButton = event.target.closest('[data-search-select]');
    if (selectButton) select(Number(selectButton.dataset.searchSelect));
    const actionButton = event.target.closest('[data-search-action]');
    if (actionButton) {
      const index = Number(actionButton.dataset.searchAction);
      itemAction.onClick(results[index], index);
    }
  });
  document.getElementById('map-search-clear').addEventListener('click', clear);
  // 검색창의 ✕ 로 지우면 검색 결과도 지움
  input.addEventListener('search', () => {
    if (!input.value && results !== null) clear();
  });

  return {
    refresh: render,
    clear,
    get isActive() {
      return results !== null;
    },
  };
}

/* ---------- '이 지도에서 다시 찾기' 버튼 ---------- */
// 마지막으로 찾은 영역에서 지도가 많이 움직였거나, 사용자가 확대·축소했을 때 버튼을 보여줌.
// (카드를 열 때처럼 코드로 옮기거나 확대한 것은 그 축척을 새 기준으로 삼고 버튼을 띄우지 않음)

function createSearchHere({ map, onSearch }) {
  const button = document.getElementById('btn-search-here');
  let searched = null;
  let enabled = true;

  const update = () => {
    if (!enabled || !searched) {
      button.hidden = true;
      return;
    }
    if (isProgrammaticMove()) searched.level = map.getLevel();
    const moved = distanceBetween(map.getCenter(), searched.center) > searched.radius * 0.35;
    button.hidden = !(moved || map.getLevel() !== searched.level);
  };

  kakao.maps.event.addListener(map, 'idle', update);
  button.addEventListener('click', () => {
    button.hidden = true;
    onSearch();
  });

  return {
    // 지금 보이는 영역을 '찾은 영역'으로 기록 (지도 이동이 끝난 뒤)
    markSearched() {
      const record = () => {
        const area = currentMapArea(map);
        searched = { center: map.getCenter(), radius: area.radius, level: map.getLevel() };
        update();
      };
      requestAnimationFrame(() => setTimeout(record, 350));
    },
    setEnabled(value) {
      enabled = value;
      update();
    },
  };
}

/* ---------- 주변 관광지 표시 (여행계획 · 핫플) ---------- */
// 지도 중심 반경 안 관광지를 작은 유형별 핀으로 보여줌. 가까운 핀은 숫자로 묶음.
// 지도가 너무 넓게 보이면(시·도 단위보다 축소) 반경 20km 만으로는 엉뚱한 곳만 보이므로 조회하지 않고,
// 확대하면 그때 자동으로 불러옴. onStatus('far' | 'loaded') 로 페이지에 알림.

const NEARBY_MAX_LEVEL = 8;

function createNearbyLayer({ map, onSelect, onStatus = () => {}, maxItems = TOUR_API_PAGE_SIZE }) {
  const clusterer = new kakao.maps.MarkerClusterer({
    averageCenter: true,
    minLevel: 6,
    styles: CLUSTER_STYLES,
    calculator: [10, 30],
  });
  let markers = [];
  let items = [];
  let visible = false;
  let loaded = false;
  let token = 0;

  function draw() {
    clusterer.clear();
    if (visible) clusterer.addMarkers(markers);
  }

  const layer = {
    async load() {
      if (map.getLevel() > NEARBY_MAX_LEVEL) {
        onStatus('far');
        return false;
      }
      const current = ++token;
      const result = await fetchNearbyAttractions(currentMapArea(map), maxItems);
      if (current !== token) return;
      items = result.items;
      markers = items.map((attraction) => {
        const marker = new kakao.maps.Marker({
          position: new kakao.maps.LatLng(attraction.lat, attraction.lng),
          title: attraction.title,
          image: getMarkerImage(attraction.contentTypeId, { small: true }),
          zIndex: 1,
        });
        kakao.maps.event.addListener(marker, 'click', () => onSelect(attraction));
        return marker;
      });
      loaded = true;
      draw();
      onStatus('loaded');
      return true;
    },
    setVisible(value) {
      visible = value;
      clusterer.setMap(value ? map : null);
      draw();
      if (value && !loaded) layer.load().catch((e) => console.error(e));
    },
    get visible() {
      return visible;
    },
    get count() {
      return items.length;
    },
  };

  // 켜져 있는데 아직 못 불러왔으면(너무 축소돼 있었으면) 확대했을 때 불러옴
  kakao.maps.event.addListener(map, 'idle', () => {
    if (visible && !loaded && map.getLevel() <= NEARBY_MAX_LEVEL) layer.load().catch((e) => console.error(e));
  });
  return layer;
}

/* ---------- 지도 설명 (범례) ---------- */
// items: [{ icon: html, label, key? }] - key 가 있으면 data-legend 로 붙여 페이지에서 숨기거나 보일 수 있음
// toggles: [{ label, pressed, onChange(pressed) }] - 범례 맨 앞에 켜기/끄기 버튼들 (toggle: 하나만 있을 때)

function renderMapLegend(items, { toggle, toggles = toggle ? [toggle] : [] } = {}) {
  const legend = document.getElementById('map-legend');
  legend.innerHTML = `
    ${toggles.map((t, i) => `
      <li class="legend-toggle-item">
        <button type="button" class="legend-toggle" data-toggle-index="${i}" aria-pressed="${t.pressed}">
          <span class="legend-switch" aria-hidden="true"></span>${t.label}
        </button>
      </li>`).join('')}
    ${items.map(({ icon, label, key }) => `<li ${key ? `data-legend="${key}"` : ''}>${icon}<span>${label}</span></li>`).join('')}`;

  legend.querySelectorAll('.legend-toggle').forEach((button) => button.addEventListener('click', () => {
    const pressed = button.getAttribute('aria-pressed') !== 'true';
    button.setAttribute('aria-pressed', String(pressed));
    toggles[Number(button.dataset.toggleIndex)].onChange(pressed);
  }));
}

function setLegendItemVisible(key, visible) {
  document.querySelectorAll(`#map-legend [data-legend="${key}"]`).forEach((item) => { item.hidden = !visible; });
}

function setLegendItemLabel(key, label) {
  const span = document.querySelector(`#map-legend [data-legend="${key}"] > span:last-child`);
  if (span) span.textContent = label;
}

// 주변 관광지 표시 상태를 범례 문구로 알림 (여행계획 · 핫플 공통)
function nearbyStatusHandler(searchHere) {
  return (status) => {
    if (status === 'far') setLegendItemLabel('nearby', '주변 관광지 (지도를 확대하면 보여요)');
    if (status === 'loaded') {
      setLegendItemLabel('nearby', '주변 관광지');
      searchHere.markSearched();
    }
  };
}

// 범례에 쓰는 작은 그림
function legendTypeIcons(ids = ['12', '14', '39']) {
  return `<span class="legend-icons" aria-hidden="true">${ids.map((id) => typeIconHtml(id, { size: 16, title: false })).join('')}</span>`;
}

function legendSmallPins() {
  return `<span class="legend-icons legend-small" aria-hidden="true">${['12', '39'].map((id) => typeIconHtml(id, { size: 12, title: false })).join('')}</span>`;
}

function legendClusterIcon() {
  return '<span class="legend-cluster" aria-hidden="true">12</span>';
}

function legendBigPinIcon() {
  return `<span class="legend-big-pin" aria-hidden="true">${typeIconHtml('12', { size: 22, title: false })}</span>`;
}
