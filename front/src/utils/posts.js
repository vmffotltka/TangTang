/** 공지(S12) · 자유게시판(S13) · QnA(S15) 공용 설정 */
export const KINDS = {
  notice: { title: '공지사항', screen: 'S12', api: '/notices', path: '/notices', idKey: 'id', writeAdminOnly: true, desc: '재판소 운영 소식과 이용 안내' },
  board: { title: '자유게시판', screen: 'S13', api: '/boards', path: '/boards', idKey: 'id', searchable: true, comments: true, desc: '판결 후기, 억울한 사연, 무엇이든' },
  qna: { title: 'QnA', screen: 'S15', api: '/qna', path: '/qna', idKey: 'qnaId', desc: '이용 중 궁금한 점을 물어보세요. 관리자가 답변합니다.' },
}
