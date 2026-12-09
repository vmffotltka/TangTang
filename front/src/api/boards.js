import http from './http'

/** type: board(여행정보공유) | notice(공지사항) | qna(QnA) */
export const listArticles = ({ type, key, word, page }) =>
  http.get('/api/boards', { params: { type, key, word, page } }).then((r) => r.data)
export const latestArticles = (type, count = 5) =>
  http.get('/api/boards/latest', { params: { type, count } }).then((r) => r.data)
export const getArticle = (no, { countHit = true } = {}) =>
  http.get(`/api/boards/${no}`, { params: { countHit } }).then((r) => r.data)
export const writeArticle = (article) => http.post('/api/boards', article).then((r) => r.data)
export const modifyArticle = (no, article) => http.put(`/api/boards/${no}`, article).then((r) => r.data)
export const deleteArticle = (no) => http.delete(`/api/boards/${no}`).then((r) => r.data)

export const writeComment = (no, content) => http.post(`/api/boards/${no}/comments`, { content }).then((r) => r.data)
export const deleteComment = (commentId) => http.delete(`/api/boards/comments/${commentId}`).then((r) => r.data)

export const saveAnswer = (no, content) => http.put(`/api/boards/${no}/answer`, { content }).then((r) => r.data)
export const deleteAnswer = (no) => http.delete(`/api/boards/${no}/answer`).then((r) => r.data)
