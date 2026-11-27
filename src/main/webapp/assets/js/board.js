/**
 * 여행정보공유 게시판 (F110) + 공지사항 (F109)
 *
 * 목록·상세·작성 화면은 서버(JSP)가 그립니다. 여기서는 확인 창과 입력 검사만 합니다.
 * (글쓰기 버튼의 로그인 확인은 auth.js 의 data-login-required)
 */

document.addEventListener('DOMContentLoaded', () => {
  document.getElementById('delete-form')?.addEventListener('submit', (event) => {
    if (!confirm('글을 삭제하시겠습니까?')) event.preventDefault();
  });

  document.querySelectorAll('.comment-delete-form').forEach((form) => form.addEventListener('submit', (event) => {
    if (!confirm('댓글을 삭제하시겠습니까?')) event.preventDefault();
  }));

  document.getElementById('comment-form')?.addEventListener('submit', (event) => {
    const content = event.target.elements.content;
    if (!content.value.trim()) {
      event.preventDefault();
      alert('댓글 내용을 입력하세요.');
      content.focus();
    }
  });

  document.getElementById('write-form')?.addEventListener('submit', (event) => {
    const subject = event.target.elements.subject;
    const content = event.target.elements.content;
    if (!subject.value.trim() || !content.value.trim()) {
      event.preventDefault();
      alert('제목과 내용을 입력하세요.');
      (subject.value.trim() ? content : subject).focus();
    }
  });
});
