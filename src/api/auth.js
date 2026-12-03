import http from './http'

export const login = (id, password) => http.post('/api/auth/login', { id, password }).then((r) => r.data)
export const refresh = () => http.post('/api/auth/refresh', null, { progress: false }).then((r) => r.data)
export const logout = () => http.post('/api/auth/logout').then((r) => r.data)
export const resetPassword = (id, email) => http.post('/api/auth/password-reset', { id, email }).then((r) => r.data)
