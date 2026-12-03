import http from './http'

/** 등록된 핫플 (최근 등록 순) */
export const fetchHotplaces = () => http.get('/api/hotplaces').then((r) => r.data)
/** 장소 유형 선택지 */
export const fetchHotplaceTypes = () => http.get('/api/hotplaces/types').then((r) => r.data)
/** 등록 (multipart: photo + 입력값) → 저장된 핫플 */
export const registHotplace = (formData) => http.post('/api/hotplaces', formData).then((r) => r.data)
export const deleteHotplace = (id) => http.delete(`/api/hotplaces/${id}`)
