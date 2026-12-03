import http from './http'

/** { regions, news, lastCollectedAt } */
export const fetchNews = (region) => http.get('/api/news', { params: { region } }).then((r) => r.data)
/** 뉴스 새로 수집 (관리자) → { message, found, inserted } */
export const collectNews = () => http.post('/api/news/collect', null, { timeout: 90000 }).then((r) => r.data)
