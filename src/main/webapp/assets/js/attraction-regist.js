/**
 * 관광지 등록 (관리자) - 지도를 클릭해 위치를 지정하면 주소를 채웁니다.
 * 등록한 관광지는 지역별 관광지 조회·검색·여행계획에서 TourAPI 관광지와 함께 보입니다.
 */

let map = null;
let marker = null;
let geocoder = null;

function setPosition(lat, lng) {
  const form = document.getElementById('regist-form');
  form.elements.lat.value = lat.toFixed(10);
  form.elements.lng.value = lng.toFixed(10);
  const positionText = document.getElementById('position-text');
  positionText.textContent = `위도 ${lat.toFixed(5)}, 경도 ${lng.toFixed(5)}`;
  positionText.classList.add('is-set');

  const position = new kakao.maps.LatLng(lat, lng);
  marker ??= new kakao.maps.Marker({ map });
  marker.setPosition(position);
  marker.setMap(map);

  geocoder.coord2Address(lng, lat, (result, status) => {
    if (status !== kakao.maps.services.Status.OK || !result[0]) return;
    const addr = result[0].road_address?.address_name || result[0].address?.address_name || '';
    if (addr) form.elements.addr.value = addr;
  });
}

document.addEventListener('DOMContentLoaded', async () => {
  const form = document.getElementById('regist-form');
  bindRegionSelects(form.elements.sido, form.elements.gugun);

  form.addEventListener('submit', (event) => {
    if (!form.elements.lat.value) {
      event.preventDefault();
      alert('지도를 클릭해 관광지 위치를 지정하세요.');
    }
  });
  document.querySelectorAll('.delete-attraction-form').forEach((el) => el.addEventListener('submit', (event) => {
    if (!confirm('이 관광지를 삭제할까요? 여행계획에 담긴 곳은 그대로 남습니다.')) event.preventDefault();
  }));

  const mapContainer = document.getElementById('map');
  try {
    await loadKakaoMap();
    map = createMap(mapContainer, { ...DEFAULT_CENTER, level: 6 });
    geocoder = new kakao.maps.services.Geocoder();
    kakao.maps.event.addListener(map, 'click', (mouseEvent) => setPosition(mouseEvent.latLng.getLat(), mouseEvent.latLng.getLng()));

    // 주소로 위치 찾기
    document.getElementById('btn-find-address').addEventListener('click', () => {
      const query = form.elements.addr.value.trim();
      if (!query) return;
      geocoder.addressSearch(query, (result, status) => {
        if (status !== kakao.maps.services.Status.OK || !result[0]) {
          alert('주소를 찾지 못했습니다. 지도를 클릭해 위치를 지정하세요.');
          return;
        }
        const lat = Number(result[0].y);
        const lng = Number(result[0].x);
        map.setCenter(new kakao.maps.LatLng(lat, lng));
        map.setLevel(4);
        setPosition(lat, lng);
      });
    });
  } catch (e) {
    console.error(e);
    showMapError(mapContainer, e.message);
  }
});
