import { fileURLToPath, URL } from 'node:url'
import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

// Spring 서버의 컨텍스트 경로 (application.properties 의 server.servlet.context-path)
const SERVER_CONTEXT = '/enjoytrip'

// 아직 JSP 인 화면과 그 정적 파일 (2단계에서 Vue 로 옮기면 지움)
const LEGACY_PAGES = `^${SERVER_CONTEXT}/(plan|worldcup|assets)(/|$|\\?)`

export default defineConfig({
  plugins: [vue()],
  // Spring 이 /enjoytrip/ 아래에서 제공하므로 개발 중에도 같은 경로를 씀 (http://localhost:5173/enjoytrip/)
  base: `${SERVER_CONTEXT}/`,
  resolve: {
    alias: { '@': fileURLToPath(new URL('./src', import.meta.url)) },
  },
  server: {
    port: 5173,
    // 개발 중에는 API 를 Spring(8080)으로 넘김 → 같은 출처라 Refresh Token 쿠키가 그대로 오감
    proxy: {
      [`${SERVER_CONTEXT}/api`]: { target: 'http://localhost:8080', changeOrigin: true },
      // 핫플 사진 (업로드 폴더를 Spring 이 보여 줌)
      [`${SERVER_CONTEXT}/hotplace/image`]: { target: 'http://localhost:8080', changeOrigin: true },
      [LEGACY_PAGES]: { target: 'http://localhost:8080', changeOrigin: true },
    },
  },
  build: {
    // mvnw package 에 함께 들어가도록 Spring 정적 리소스 폴더로 출력
    outDir: '../src/main/resources/static',
    emptyOutDir: true,
  },
})
