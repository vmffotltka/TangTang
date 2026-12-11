import axios from "axios";

// Vercel에서는 공개 HTTPS API 주소를 지정하고, 로컬에서는 Vite의 /api 프록시를 씁니다.
export const API_BASE_URL = (
  import.meta.env.VITE_API_BASE_URL || "/api"
).replace(/\/+$/, "");

/** 모든 API 호출 - 토큰을 붙이고, 서버 오류 메시지를 err.message 로 꺼내 줍니다. */
const http = axios.create({ baseURL: API_BASE_URL, timeout: 60000 });

export const TOKEN_KEY = "court.token";

http.interceptors.request.use((config) => {
  const token = localStorage.getItem(TOKEN_KEY);
  if (token) config.headers.Authorization = `Bearer ${token}`;
  return config;
});

http.interceptors.response.use(
  (res) => res.data,
  (error) => {
    const status = error.response?.status;
    const message =
      error.response?.data?.message ||
      (status
        ? `요청을 처리하지 못했습니다 (${status})`
        : "서버에 연결할 수 없습니다.");
    if (status === 401 && !error.config?.skipAuthReset) {
      localStorage.removeItem(TOKEN_KEY);
      window.dispatchEvent(new Event("court:unauthorized"));
    }
    return Promise.reject(Object.assign(new Error(message), { status }));
  },
);

export default http;
