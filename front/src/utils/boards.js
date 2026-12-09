// 게시판 종류별 이름 · 안내 문구
export const BOARDS = {
  board: { title: '여행정보공유', desc: '여행 팁과 후기를 자유롭게 나눠요.', writeLabel: '글쓰기' },
  notice: { title: '공지사항', desc: 'EnjoyTrip 소식과 안내를 전해 드려요.', writeLabel: '공지 쓰기' },
  qna: { title: 'QnA', desc: '서비스 이용 중 궁금한 점을 남기면 관리자가 답변해 드려요.', writeLabel: '질문하기' },
}

export const boardInfo = (type) => BOARDS[type] ?? BOARDS.board

// '2026-11-06T09:30:00' → '2026-11-06'
export const toDate = (dateTime) => (dateTime ?? '').slice(0, 10)
