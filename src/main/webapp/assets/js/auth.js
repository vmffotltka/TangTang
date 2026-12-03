/**
 * 아직 JSP 인 화면(여행계획, 핫플, 충전소, 뉴스, 월드컵, 관광지 등록)용 공통 함수
 *
 * 로그인 · 회원가입 · 비밀번호 찾기는 Vue 화면(frontend/)으로 옮겼습니다. (JWT 인증)
 * 여기서 로그인이 필요하면 Vue 홈으로 보내 로그인 모달을 띄우고, 로그인한 뒤 이 화면으로 돌아옵니다.
 */

// 시도 select 를 채우고, 시도가 바뀌면 구군을 불러옵니다. (구군은 서버가 TourAPI 에서 받아 DB 에 저장)
async function bindRegionSelects(sidoSelect, gugunSelect, initial = {}) {
  fillSelect(sidoSelect, await getSidoList(), '시도 선택');

  const loadGugun = async () => {
    fillSelect(gugunSelect, [], '구군 선택');
    gugunSelect.disabled = !sidoSelect.value;
    if (!sidoSelect.value) return;
    try {
      fillSelect(gugunSelect, await getGugunList(sidoSelect.value), '구군 선택');
    } catch (err) {
      console.warn(err);
      fillSelect(gugunSelect, [], '구군 정보를 불러오지 못했습니다');
      gugunSelect.disabled = true;
    }
  };
  sidoSelect.addEventListener('change', loadGugun);

  sidoSelect.value = initial.sido ?? '';
  await loadGugun();
  gugunSelect.value = initial.gugun ?? '';
}

// Vue 로그인 모달로 이동 (로그인하면 지금 화면으로 돌아옴)
function openLoginModal() {
  const back = location.pathname.slice(APP_ROOT.length) + location.search;
  location.href = pageUrl(`/?auth=login&redirect=${encodeURIComponent(back)}`);
}
