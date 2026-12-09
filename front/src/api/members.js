import http from './http'

export const join = (form) => http.post('/api/members', form).then((r) => r.data)
export const checkIdAvailable = (id) =>
  http.get(`/api/members/${encodeURIComponent(id)}/available`).then((r) => r.data.available)
export const getEmailDomains = () => http.get('/api/members/email-domains').then((r) => r.data)
export const getMe = () => http.get('/api/members/me').then((r) => r.data)
export const updateMe = (form) => http.put('/api/members/me', form).then((r) => r.data)
export const withdraw = () => http.delete('/api/members/me').then((r) => r.data)
