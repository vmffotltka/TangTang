/**
 * 핫플 자랑하기 (F105)
 * 담당: 현서님
 *
 * 사진 + 이름 + 다녀온 날짜 + 장소유형 + 상세설명 + 위치를 서버에 저장합니다. (HotplaceController, 로그인 필요)
 * 사진은 multipart 로 올려 서버 폴더에, 나머지는 DB 에 저장됩니다.
 * - 위치: 사진 EXIF GPS → 없으면 지도 클릭, 장소 검색(카카오 장소 검색), 주변 관광지 카드의 '핫플 위치로 지정'
 * (관광지 카드·상세보기·주변 관광지·지도 설명은 map-ui.js 공통 모듈. 장소 검색은 관광지 외 가게도 찾도록 카카오 검색 사용)
 * - 사진은 최대 1280px JPEG 로 줄여서 올립니다. (업로드 시간·서버 저장 공간 절약)
 */

const PHOTO_MAX_SIZE = 1280;
let hotplaces = []; // 서버에 저장된 핫플 (최근 등록 순)

let map = null;
let nearbyLayer = null;
let searchHere = null;
let geocoder = null;
let placesService = null;
let selectedMarker = null;
let infoOverlay = null;
let savedOverlays = [];
let selected = null; // { lat, lng, roadAddr, jibunAddr }
let photoData = null;

/* ---------- 사진 ---------- */

// 사진을 최대 PHOTO_MAX_SIZE 로 줄여 JPEG base64 로 변환
function resizeImage(file) {
  return new Promise((resolve, reject) => {
    const url = URL.createObjectURL(file);
    const img = new Image();
    img.onload = () => {
      const scale = Math.min(1, PHOTO_MAX_SIZE / Math.max(img.width, img.height));
      const canvas = document.createElement('canvas');
      canvas.width = Math.round(img.width * scale);
      canvas.height = Math.round(img.height * scale);
      canvas.getContext('2d').drawImage(img, 0, 0, canvas.width, canvas.height);
      URL.revokeObjectURL(url);
      resolve(canvas.toDataURL('image/jpeg', 0.8));
    };
    img.onerror = () => {
      URL.revokeObjectURL(url);
      reject(new Error('이미지를 읽을 수 없습니다. JPG 또는 PNG 파일을 올려주세요.'));
    };
    img.src = url;
  });
}

// JPEG EXIF 에서 촬영 위치(GPS)와 촬영 날짜 읽기 → { lat, lng, date } (없는 값은 생략)
async function readExif(file) {
  try {
    const view = new DataView(await file.slice(0, 256 * 1024).arrayBuffer());
    if (view.getUint16(0) !== 0xffd8) return {}; // JPEG 아님

    let offset = 2;
    while (offset + 10 < view.byteLength) {
      const marker = view.getUint16(offset);
      if ((marker & 0xff00) !== 0xff00) break;
      if (marker === 0xffe1 && view.getUint32(offset + 4) === 0x45786966) {
        return parseTiff(view, offset + 10); // "Exif\0\0" 다음이 TIFF 헤더
      }
      offset += 2 + view.getUint16(offset + 2);
    }
  } catch (e) {
    console.warn('EXIF 를 읽지 못했습니다.', e);
  }
  return {};
}

function parseTiff(view, start) {
  const little = view.getUint16(start) === 0x4949;
  const u16 = (o) => view.getUint16(start + o, little);
  const u32 = (o) => view.getUint32(start + o, little);

  const readIfd = (ifdOffset) => {
    const entries = {};
    for (let i = 0; i < u16(ifdOffset); i++) {
      const e = ifdOffset + 2 + i * 12;
      entries[u16(e)] = { count: u32(e + 4), valueOffset: e + 8 };
    }
    return entries;
  };
  const ascii = ({ count, valueOffset }) => {
    const offset = count > 4 ? u32(valueOffset) : valueOffset;
    let text = '';
    for (let i = 0; i < count - 1; i++) text += String.fromCharCode(view.getUint8(start + offset + i));
    return text;
  };
  const rationals = ({ count, valueOffset }) => {
    const offset = u32(valueOffset);
    return Array.from({ length: count }, (_, i) => u32(offset + i * 8) / u32(offset + i * 8 + 4));
  };

  const result = {};
  const ifd0 = readIfd(u32(4));

  if (ifd0[0x8769]) {
    const exif = readIfd(u32(ifd0[0x8769].valueOffset));
    const taken = exif[0x9003] && ascii(exif[0x9003]); // "2022:04:30 19:38:45"
    if (/^\d{4}:\d{2}:\d{2}/.test(taken)) result.date = taken.slice(0, 10).replaceAll(':', '-');
  }

  if (ifd0[0x8825]) {
    const gps = readIfd(u32(ifd0[0x8825].valueOffset));
    if (gps[2] && gps[4]) {
      const toDegree = ([d, m, s]) => d + m / 60 + s / 3600;
      let lat = toDegree(rationals(gps[2]));
      let lng = toDegree(rationals(gps[4]));
      if (gps[1] && ascii(gps[1]) === 'S') lat = -lat;
      if (gps[3] && ascii(gps[3]) === 'W') lng = -lng;
      if (Number.isFinite(lat) && Number.isFinite(lng) && (lat !== 0 || lng !== 0)) {
        result.lat = lat;
        result.lng = lng;
      }
    }
  }
  return result;
}

async function handlePhotoChange(event) {
  const file = event.target.files[0];
  const preview = document.getElementById('photo-preview');
  photoData = null;
  preview.hidden = true;
  if (!file) return;

  if (!file.type.startsWith('image/')) {
    alert('이미지 파일만 올릴 수 있습니다.');
    event.target.value = '';
    return;
  }

  try {
    photoData = await resizeImage(file);
  } catch (e) {
    alert(e.message);
    event.target.value = '';
    return;
  }
  preview.src = photoData;
  preview.hidden = false;

  const exif = await readExif(file);
  const dateInput = document.getElementById('hp-date');
  if (exif.date && !dateInput.value && exif.date <= dateInput.max) dateInput.value = exif.date;

  if (exif.lat && map) {
    selectPosition(exif.lat, exif.lng);
    markProgrammaticMove();
    map.setLevel(4);
  } else if (!selected) {
    setLocationText('사진에 위치 정보가 없어요. 지도를 클릭하거나 장소를 검색해 위치를 지정해주세요.');
  }
}

/* ---------- 위치 ---------- */
// 지도에는 네 종류의 표시가 있습니다.
// - 빨간 별 핀: 내가 고른 핫플 위치 (지도 클릭 / 사진 GPS / 검색 결과·주변 관광지 선택)
// - 번호 핀: 장소 검색 결과 (목록 번호와 같음)
// - 작은 유형별 핀: 주변 관광지
// - 동그란 사진: 이미 등록된 핫플

let pickedMarkerImage = null;

// 별 아이콘 (Bootstrap Icons star-fill, MIT License)
const STAR_ICON = '<path d="M3.612 15.443c-.386.198-.824-.149-.746-.592l.83-4.73L.173 6.765c-.329-.314-.158-.888.283-.95l4.898-.696L7.538.792c.197-.39.73-.39.927 0l2.184 4.327 4.898.696c.441.062.612.636.282.95l-3.522 3.356.83 4.73c.078.443-.36.79-.746.592L8 13.187l-4.389 2.256z"/>';

function getPickedMarkerImage() {
  pickedMarkerImage ??= pinMarkerImage(pinSvg('#e53935', STAR_ICON, { width: 40, height: 53 }), 40, 53);
  return pickedMarkerImage;
}

function setLocationText(text, isSet = false) {
  const location = document.getElementById('hp-location');
  location.textContent = text;
  location.classList.toggle('is-set', isSet); // 위치를 정했으면 강조 (refine.css)
}

// 지도 클릭 / 사진 GPS / 장소 검색으로 위치 선택 → 마커 + 주소 조회
function selectPosition(lat, lng) {
  const position = new kakao.maps.LatLng(lat, lng);
  selected = { lat, lng, roadAddr: '', jibunAddr: '' };
  setChosenPlace(null); // 검색 결과에서 고른 경우 choosePlace 가 다시 표시함
  closePlaceCard();

  if (!selectedMarker) {
    selectedMarker = new kakao.maps.Marker({ map, image: getPickedMarkerImage(), title: '내 핫플 위치', zIndex: 20 });
  }
  selectedMarker.setPosition(position);
  selectedMarker.setMap(map);
  map.panTo(position);
  setLocationText('주소를 확인하는 중...');

  const isCurrent = () => selected?.lat === lat && selected?.lng === lng; // 그사이 다른 위치를 선택했는지
  const { Status } = kakao.maps.services;

  const done = () => {
    setLocationText(selected.roadAddr || selected.jibunAddr || `위도 ${lat.toFixed(5)}, 경도 ${lng.toFixed(5)}`, true);
    openInfo({
      lat,
      lng,
      title: document.getElementById('hp-name').value.trim() || '선택한 위치',
      image: photoData,
      roadAddr: selected.roadAddr,
      jibunAddr: selected.jibunAddr,
      raised: true, // 빨간 별 핀이 일반 핀보다 커서 정보창을 조금 더 띄움
    });
  };

  geocoder.coord2Address(lng, lat, (result, status) => {
    if (!isCurrent()) return;
    if (status === Status.OK && result[0]) {
      selected.roadAddr = result[0].road_address?.address_name ?? '';
      selected.jibunAddr = result[0].address?.address_name ?? '';
      return done();
    }
    // 백사장, 산, 공원 안처럼 번지가 없는 곳은 법정동 이름까지만 표시
    geocoder.coord2RegionCode(lng, lat, (regions, regionStatus) => {
      if (!isCurrent()) return;
      const region = regionStatus === Status.OK && regions.find((r) => r.region_type === 'B');
      if (region) selected.jibunAddr = region.address_name;
      done();
    });
  });
}

/* ---------- 장소 검색 (카카오 장소 검색: 한 번에 15건, 최대 3페이지 45건) ---------- */

let placeResults = [];
let placePagination = null;
let placeOverlays = []; // 검색 결과 번호 핀 (placeResults 와 같은 순서)
let chosenPlaceIndex = null; // 검색 결과 중 핫플 위치로 고른 곳

function searchPlace(event) {
  event.preventDefault();
  const keyword = document.getElementById('map-search-input').value.trim();
  if (!keyword || !placesService) return;

  clearPlaceResults();
  document.getElementById('map-search-count').textContent = '검색 중...';
  document.getElementById('map-search-list').innerHTML = '<li class="list-group-item small text-secondary">검색 중...</li>';
  setSearchActive(true); // 결과는 왼쪽 패널에 (핫플 등록 폼 대신 잠깐)
  placesService.keywordSearch(keyword, handlePlaceResults);
}

// 첫 검색과 '결과 더 보기'(pagination.nextPage) 모두 여기로 옴
function handlePlaceResults(data, status, pagination) {
  const { Status } = kakao.maps.services;
  if (status !== Status.OK) {
    if (placeResults.length === 0) {
      const message = status === Status.ZERO_RESULT ? '검색 결과가 없습니다.' : '장소를 검색하지 못했습니다. 잠시 후 다시 시도해주세요.';
      document.getElementById('map-search-list').innerHTML = `<li class="list-group-item small text-secondary">${message}</li>`;
    }
    return;
  }
  const firstNewIndex = placeResults.length;
  placeResults.push(...data);
  placePagination = pagination;
  renderPlaceResults();
  renderPlaceMarkers();
  // 더 불러온 경우 새로 붙은 첫 항목이 보이게
  if (firstNewIndex > 0) document.querySelector(`#map-search-list [data-index="${firstNewIndex}"]`)?.scrollIntoView({ block: 'nearest' });
}

function renderPlaceResults() {
  document.getElementById('map-search-count').textContent = `검색 결과 ${placeResults.length}건${placePagination?.hasNextPage ? ' +' : ''}`;
  searchPanelState.count = placeResults.length;
  updateSearchPanel();

  const items = placeResults.map((place, i) => {
    const category = place.category_name?.split('>').at(-1).trim() ?? '';
    return `
      <li class="list-group-item list-group-item-action small place-item ${i === chosenPlaceIndex ? 'is-selected' : ''}" role="button" tabindex="0" data-index="${i}">
        <span class="place-num place-num-sm" aria-hidden="true">${i + 1}</span>
        <span class="min-w-0 flex-grow-1">
          <span class="d-flex justify-content-between gap-2">
            <strong class="text-truncate">${escapeHtml(place.place_name)}</strong>
            ${category ? `<span class="text-secondary flex-shrink-0">${escapeHtml(category)}</span>` : ''}
          </span>
          <span class="text-secondary d-block text-truncate">${escapeHtml(place.road_address_name || place.address_name)}</span>
        </span>
      </li>`;
  });
  if (placePagination?.hasNextPage) {
    items.push(`
      <li class="list-group-item text-center p-1">
        <button type="button" class="btn btn-link btn-sm" data-action="more">결과 더 보기</button>
      </li>`);
  }
  document.getElementById('map-search-list').innerHTML = items.join('');
}

// 검색 결과를 번호 핀으로 지도에 표시하고, 모두 보이도록 지도를 맞춤
function renderPlaceMarkers() {
  placeOverlays.forEach((overlay) => overlay.setMap(null));
  placeOverlays = [];
  if (!map) return;

  placeOverlays = placeResults.map((place, i) => {
    const pin = document.createElement('button');
    pin.type = 'button';
    pin.className = `place-num place-pin ${i === chosenPlaceIndex ? 'is-chosen' : ''}`;
    pin.textContent = i + 1;
    pin.title = place.place_name;
    pin.setAttribute('aria-label', `${i + 1}번 ${place.place_name}을(를) 핫플 위치로 선택`);
    pin.addEventListener('click', () => choosePlace(i));
    pin.addEventListener('mouseenter', () => highlightPlace(i, true));
    pin.addEventListener('mouseleave', () => highlightPlace(i, false));

    const overlay = new kakao.maps.CustomOverlay({
      content: pin,
      position: new kakao.maps.LatLng(Number(place.y), Number(place.x)),
      yAnchor: 1,
      zIndex: 3,
      clickable: true,
    });
    overlay.setMap(map);
    return overlay;
  });
  // 지도 위쪽 가운데 검색창·결과 목록이 가리는 높이만큼 위를 비우고 맞춤
  fitMapBounds(map, placeOverlays.map((overlay) => overlay.getPosition()), { padding: [mapTopPadding(), 60, 40, 40] });
}

// 목록 ↔ 지도 핀 서로 강조 (마우스를 올렸을 때)
function highlightPlace(index, on) {
  placeOverlays[index]?.getContent().classList.toggle('is-hover', on);
  placeOverlays[index]?.setZIndex(on ? 15 : 3);
  document.querySelector(`#map-search-list [data-index="${index}"]`)?.classList.toggle('is-hover', on);
}

// 검색 결과 중 고른 곳 표시 (null 이면 해제)
function setChosenPlace(index) {
  chosenPlaceIndex = index;
  placeOverlays.forEach((overlay, i) => overlay.getContent().classList.toggle('is-chosen', i === index));
  document.querySelectorAll('#map-search-list [data-index]').forEach((li) => {
    li.classList.toggle('is-selected', Number(li.dataset.index) === index);
  });
}

// 검색 결과를 핫플 위치로 선택 (검색 결과는 그대로 두어 다른 곳으로 바꿀 수 있음)
function choosePlace(index) {
  const place = placeResults[index];
  if (!place) return;
  const nameInput = document.getElementById('hp-name');
  if (!nameInput.value.trim()) nameInput.value = place.place_name;
  markProgrammaticMove();
  map.setLevel(Math.min(map.getLevel(), 4));
  selectPosition(Number(place.y), Number(place.x));
  setChosenPlace(index);
  setMapSearchListOpen(false); // 위치를 골랐으니 패널을 핫플 등록 폼으로 되돌림 (번호 핀은 그대로)
}

function clearPlaceResults() {
  placeResults = [];
  placePagination = null;
  chosenPlaceIndex = null;
  placeOverlays.forEach((overlay) => overlay.setMap(null));
  placeOverlays = [];
  document.getElementById('map-search-list').innerHTML = '';
  setSearchActive(false);
}

function handlePlaceResultSelect(event) {
  if (event.type === 'keydown' && event.key !== 'Enter') return;

  const more = event.target.closest('[data-action="more"]');
  if (more) {
    more.disabled = true;
    more.textContent = '불러오는 중...';
    placePagination?.nextPage();
    return;
  }

  const item = event.target.closest('[data-index]');
  if (item) choosePlace(Number(item.dataset.index));
}

/* ---------- 주변 관광지 → 핫플 위치로 지정 ---------- */

// TourAPI 콘텐츠 유형 → 핫플 장소 유형
const HOTPLACE_TYPE_OF_CONTENT = { 12: '관광지', 14: '문화시설', 15: '행사/공연/축제', 28: '레포츠', 32: '숙박', 38: '쇼핑', 39: '음식점' };

function isPicked(attraction) {
  return selected?.lat === attraction.lat && selected?.lng === attraction.lng;
}

function pickAttraction(attraction) {
  const nameInput = document.getElementById('hp-name');
  const typeSelect = document.getElementById('hp-type');
  if (!nameInput.value.trim()) nameInput.value = attraction.title;
  if (!typeSelect.value) typeSelect.value = HOTPLACE_TYPE_OF_CONTENT[attraction.contentTypeId] ?? '기타';
  bootstrap.Modal.getInstance(document.getElementById('detailModal'))?.hide();
  bootstrap.Tab.getOrCreateInstance(document.getElementById('tab-form')).show();
  selectPosition(attraction.lat, attraction.lng);
}

function openNearbyCard(attraction) {
  closeInfo();
  openPlaceCard(map, attraction, {
    actions: [{
      label: '★ 핫플 위치로 지정',
      doneLabel: '✓ 핫플 위치로 지정됨',
      isDone: () => isPicked(attraction),
      onClick: () => pickAttraction(attraction),
    }],
  });
  focusOnMap(map, new kakao.maps.LatLng(attraction.lat, attraction.lng));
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

/* ---------- 지도 정보창 ---------- */

function openInfo({ lat, lng, title, image, roadAddr, jibunAddr, extra = '', raised = false }) {
  closeInfo();
  closePlaceCard();

  const content = document.createElement('div');
  content.className = `map-info ${raised ? 'is-raised' : ''}`;
  content.innerHTML = `
    <div class="map-info-header">
      <strong title="${escapeHtml(title)}">${escapeHtml(title)}</strong>
      <button type="button" class="btn-close btn-sm" aria-label="정보창 닫기"></button>
    </div>
    <div class="map-info-body">
      ${image ? `<img src="${image}" alt="${escapeHtml(title)}" />` : '<div class="map-info-noimg">사진 없음</div>'}
      <div class="min-w-0">
        ${roadAddr ? `<p class="mb-1"><span class="text-secondary">도로명</span> ${escapeHtml(roadAddr)}</p>` : ''}
        ${jibunAddr ? `<p class="mb-1"><span class="text-secondary">지번</span> ${escapeHtml(jibunAddr)}</p>` : ''}
        ${!roadAddr && !jibunAddr ? '<p class="mb-1 text-secondary">주소 정보 없음</p>' : ''}
        ${extra}
      </div>
    </div>`;
  content.querySelector('.btn-close').addEventListener('click', closeInfo);

  infoOverlay = new kakao.maps.CustomOverlay({
    content,
    position: new kakao.maps.LatLng(lat, lng),
    yAnchor: 1,
    zIndex: 10,
    clickable: true, // 오버레이 클릭 시 지도 클릭 이벤트 막기
  });
  infoOverlay.setMap(map);
}

function closeInfo() {
  if (infoOverlay) infoOverlay.setMap(null);
  infoOverlay = null;
}

/* ---------- 저장 / 목록 ---------- */

function getHotplaces() {
  return hotplaces;
}

async function loadHotplaces() {
  try {
    hotplaces = await apiFetch('/api/hotplaces');
  } catch (e) {
    console.error(e);
    hotplaces = [];
  }
}

async function saveHotplace(event) {
  event.preventDefault();
  const form = event.target;
  if (!isLoggedIn()) {
    alert('로그인하면 핫플을 등록할 수 있어요.');
    openLoginModal();
    return;
  }
  ['hp-name', 'hp-desc'].forEach((id) => {
    const input = document.getElementById(id);
    input.value = input.value.trim();
  });
  if (!form.reportValidity()) return;
  if (!photoData) {
    alert('사진을 다시 선택해주세요.');
    return;
  }
  if (!selected) {
    alert('지도를 클릭하거나 장소를 검색해 위치를 지정해주세요.');
    document.getElementById('map-search-input').focus();
    return;
  }

  const body = new FormData();
  body.append('photo', await (await fetch(photoData)).blob(), 'photo.jpg'); // 줄인 사진 (data URL → 파일)
  body.append('name', document.getElementById('hp-name').value);
  body.append('visitDate', document.getElementById('hp-date').value);
  body.append('type', document.getElementById('hp-type').value);
  body.append('desc', document.getElementById('hp-desc').value);
  body.append('lat', selected.lat);
  body.append('lng', selected.lng);
  body.append('roadAddr', selected.roadAddr);
  body.append('jibunAddr', selected.jibunAddr);

  const submitBtn = form.querySelector('[type="submit"]');
  submitBtn.disabled = true;
  let hotplace;
  try {
    hotplace = await apiFetch('/api/hotplaces', { method: 'POST', body });
  } catch (e) {
    alert(e.message);
    return;
  } finally {
    submitBtn.disabled = false;
  }
  hotplaces = [hotplace, ...hotplaces];

  alert('핫플을 등록했습니다.');
  form.reset();
  renderHotplaces();
  bootstrap.Tab.getOrCreateInstance(document.getElementById('tab-list')).show(); // 등록된 목록에서 바로 확인
  focusHotplace(hotplace.id);
}

function handleReset() {
  photoData = null;
  selected = null;
  document.getElementById('photo-preview').hidden = true;
  setLocationText('지도를 클릭하거나 장소를 검색해 위치를 지정해주세요.');
  if (selectedMarker) selectedMarker.setMap(null);
  setChosenPlace(null);
  closeInfo();
}

async function deleteHotplace(id) {
  if (!confirm('이 핫플을 삭제할까요?')) return;
  try {
    await apiFetch(`/api/hotplaces/${id}`, { method: 'DELETE' });
  } catch (e) {
    alert(e.message);
    return;
  }
  hotplaces = hotplaces.filter((h) => h.id !== id);
  closeInfo();
  renderHotplaces();
}

function focusHotplace(id) {
  const hotplace = getHotplaces().find((h) => h.id === id);
  if (!hotplace || !map) return;

  map.panTo(new kakao.maps.LatLng(hotplace.lat, hotplace.lng));
  openInfo({
    lat: hotplace.lat,
    lng: hotplace.lng,
    title: hotplace.name,
    image: hotplace.image,
    roadAddr: hotplace.roadAddr,
    jibunAddr: hotplace.jibunAddr,
    extra: `<p class="mb-0 text-secondary">${escapeHtml(hotplace.type)} · ${hotplace.visitDate}</p>`,
  });
}

// 저장된 핫플을 지도(사진 썸네일)와 왼쪽 패널 목록에 표시
function renderHotplaces() {
  const hotplaces = [...getHotplaces()].sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  const currentUser = getLoginUser();

  if (map) {
    savedOverlays.forEach((overlay) => overlay.setMap(null));
    savedOverlays = hotplaces.map((hotplace) => {
      const thumb = document.createElement('button');
      thumb.type = 'button';
      thumb.className = 'hotplace-thumb';
      thumb.setAttribute('aria-label', `${hotplace.name} 정보 보기`);
      thumb.innerHTML = `<img src="${hotplace.image}" alt="" />`;
      thumb.addEventListener('click', () => focusHotplace(hotplace.id));

      const overlay = new kakao.maps.CustomOverlay({
        content: thumb,
        position: new kakao.maps.LatLng(hotplace.lat, hotplace.lng),
        zIndex: 2,
        clickable: true,
      });
      overlay.setMap(map);
      return overlay;
    });
  }

  document.getElementById('hotplace-count').textContent = hotplaces.length;
  const list = document.getElementById('hotplace-list');
  if (hotplaces.length === 0) {
    list.innerHTML = '<div class="et-empty m-3"><span class="et-empty-icon" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M4 8h3l2-3h6l2 3h3v11H4V8z"/><circle cx="12" cy="13" r="3.5"/></svg></span><strong>아직 등록된 핫플이 없어요</strong>첫 번째 핫플을 자랑해 보세요!</div>';
    return;
  }

  list.innerHTML = hotplaces
    .map((h) => `
      <article class="hotplace-item">
        <button type="button" class="hotplace-item-img p-0 border-0 bg-transparent" data-action="focus" data-id="${h.id}" aria-label="${escapeHtml(h.name)} 지도에서 보기">
          <img src="${h.image}" alt="" />
        </button>
        <div class="min-w-0 flex-grow-1 d-flex flex-column">
          <div class="d-flex justify-content-between align-items-start gap-2">
            <h4 class="h6 fw-bold mb-0 text-truncate">${escapeHtml(h.name)}</h4>
            <span class="badge text-bg-light border flex-shrink-0">${escapeHtml(h.type)}</span>
          </div>
          <p class="small text-secondary mb-1 text-truncate">${h.visitDate} · ${escapeHtml(h.writerName)} · ${escapeHtml(h.roadAddr || h.jibunAddr || '주소 정보 없음')}</p>
          <p class="small mb-1 hotplace-desc">${escapeHtml(h.desc)}</p>
          <div class="d-flex gap-2 justify-content-end mt-auto">
            <button type="button" class="btn btn-sm btn-outline-primary py-0" data-action="focus" data-id="${h.id}">지도에서 보기</button>
            ${currentUser && (h.writer === currentUser.id || currentUser.role === 'admin')
              ?`<button type="button" class="btn btn-sm btn-outline-danger py-0" data-action="delete" data-id="${h.id}">삭제</button>`
              : ''}
          </div>
        </div>
      </article>`)
    .join('');
}

/* ---------- 초기화 ---------- */

document.addEventListener('DOMContentLoaded', async () => {
  // 장소 유형 select 는 서버(JSP)가 HotplaceService.TYPES 로 채움
  document.getElementById('hp-date').max = toDateString();
  const hotplacesLoaded = loadHotplaces();

  const form = document.getElementById('hotplace-form');
  form.addEventListener('submit', saveHotplace);
  form.addEventListener('reset', handleReset);
  document.getElementById('photo').addEventListener('change', handlePhotoChange);
  document.getElementById('map-search-form').addEventListener('submit', searchPlace);
  document.getElementById('map-search-clear').addEventListener('click', () => {
    document.getElementById('map-search-input').value = '';
    clearPlaceResults();
  });
  const placeList = document.getElementById('map-search-list');
  ['click', 'keydown'].forEach((type) => placeList.addEventListener(type, handlePlaceResultSelect));
  placeList.addEventListener('mouseover', (event) => {
    const item = event.target.closest('[data-index]');
    if (item && !item.contains(event.relatedTarget)) highlightPlace(Number(item.dataset.index), true);
  });
  placeList.addEventListener('mouseout', (event) => {
    const item = event.target.closest('[data-index]');
    if (item && !item.contains(event.relatedTarget)) highlightPlace(Number(item.dataset.index), false);
  });
  document.getElementById('hotplace-list').addEventListener('click', (event) => {
    const button = event.target.closest('button[data-action]');
    if (!button) return;
    const id = Number(button.dataset.id);
    if (button.dataset.action === 'focus') {
      focusHotplace(id);
      if (isStackedLayout()) document.getElementById('map').scrollIntoView({ behavior: 'smooth', block: 'center' });
    }
    if (button.dataset.action === 'delete') deleteHotplace(id);
  });

  renderMapLegend([
    { icon: `<svg width="17" height="23" viewBox="0 0 36 48" aria-hidden="true">
        <path fill="#e53935" stroke="#fff" stroke-width="2" d="M18 2.5C9.9 2.5 3.5 8.9 3.5 16.9c0 10.4 12.6 24.8 13.4 25.7a1.5 1.5 0 0 0 2.2 0c.8-.9 13.4-15.3 13.4-25.7C32.5 8.9 26.1 2.5 18 2.5z"/>
        <g transform="translate(11 9.6) scale(0.875)" fill="#fff">${STAR_ICON}</g></svg>`, label: '내 핫플 위치 (지도 클릭)' },
    { icon: '<span class="place-num place-num-sm" aria-hidden="true">1</span>', label: '검색 결과' },
    { icon: legendSmallPins(), label: '주변 관광지', key: 'nearby' },
    { icon: '<span class="legend-thumb" aria-hidden="true"></span>', label: '등록된 핫플' },
  ], {
    toggle: { label: '주변 관광지', pressed: true, onChange: setNearbyVisible },
  });

  initMapAppLayout(() => map);
  const mapContainer = document.getElementById('map');
  try {
    await loadKakaoMap();
    map = createMap(mapContainer, { ...DEFAULT_CENTER, level: 5 }); // 지역별 관광지와 같은 축척 (주변 관광지 핀이 묶이지 않고 보임)
    geocoder = new kakao.maps.services.Geocoder();
    placesService = new kakao.maps.services.Places();
    // 첫 화면: 지도 주변 관광지 (작은 핀). 눌러서 바로 핫플 위치로 고를 수 있음
    searchHere = createSearchHere({ map, onSearch: loadNearby });
    nearbyLayer = createNearbyLayer({ map, onSelect: openNearbyCard, onStatus: nearbyStatusHandler(searchHere) });
    setNearbyVisible(true);
    kakao.maps.event.addListener(map, 'click', (mouseEvent) => {
      const latLng = mouseEvent.latLng;
      selectPosition(latLng.getLat(), latLng.getLng());
    });
  } catch (e) {
    console.error(e);
    showMapError(mapContainer, e.message);
  }
  await hotplacesLoaded;
  renderHotplaces();
});
