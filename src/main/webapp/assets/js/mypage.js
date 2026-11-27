/**
 * 마이페이지 - 회원정보 조회 / 수정 / 탈퇴 (F107)
 *
 * 회원정보는 서버(JSP)가 폼에 채워 둡니다. 여기서는
 * - 시도/구군 select 를 저장된 값으로 채우고
 * - 제출 전에 화면에서 한 번 검사합니다. (서버가 다시 검사하고, 오류는 JSP 가 입력칸 아래에 표시)
 * 폼 읽기·검사·시도/구군 select 는 auth.js 의 함수를 재사용합니다.
 */

document.addEventListener('DOMContentLoaded', () => {
  const form = document.getElementById('mypage-form');
  const { sido, gugun } = form.elements;
  bindRegionSelects(sido, gugun, { sido: sido.dataset.initial, gugun: gugun.dataset.initial });

  form.addEventListener('submit', (event) => {
    if (!applyFieldErrors(form, validateUserForm(readUserForm(form), { isNew: false }))) event.preventDefault();
  });

  document.getElementById('withdraw-form').addEventListener('submit', (event) => {
    if (!confirm('정말 탈퇴하시겠습니까? 탈퇴하면 작성한 글·여행계획·핫플도 함께 삭제됩니다.')) event.preventDefault();
  });
});
