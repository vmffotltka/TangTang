import { fileURLToPath, URL } from 'node:url'
import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

// 백엔드(Spring) 서버의 컨텍스트 경로 (백엔드 저장소 application.properties 의 server.servlet.context-path)
const SERVER_CONTEXT = '/enjoytrip'
// 백엔드 주소 (8080 이 아니면 실행할 때 지정: BACKEND_URL=http://localhost:8081 pnpm dev)
const BACKEND_URL = process.env.BACKEND_URL || 'http://localhost:8080'

export default defineConfig({
  plugins: [vue()],
  // API 와 같은 /enjoytrip/ 경로 아래에서 화면을 제공 (http://localhost:5173/enjoytrip/)
  base: `${SERVER_CONTEXT}/`,
  resolve: {
    alias: { '@': fileURLToPath(new URL('./src', import.meta.url)) },
  },
  server: {
    port: 5173,
    // 개발 중에는 API 를 백엔드(Spring)로 넘김 → 같은 출처라 Refresh Token 쿠키가 그대로 오감
    proxy: {
      [`${SERVER_CONTEXT}/api`]: { target: BACKEND_URL, changeOrigin: true },
      // 핫플 사진 (업로드 폴더를 Spring 이 보여 줌)
      [`${SERVER_CONTEXT}/hotplace/image`]: { target: BACKEND_URL, changeOrigin: true },
    },
  },
  // 빌드 결과는 dist/ (pnpm preview 도 위 proxy 설정을 그대로 씀)
})
