import { createApp } from 'vue'
import { createPinia } from 'pinia'

// Bootstrap (드롭다운 · 모달 · 탭 등은 data-bs-* 속성으로 동작) + 기존 EnjoyTrip 테마
import 'bootstrap/dist/css/bootstrap.min.css'
import 'bootstrap'
import '@/assets/css/tokens.css'
import '@/assets/css/style.css'
import '@/assets/css/map.css' // 지도 화면 (기존 JSP 와 같은 순서: map → theme → refine)
import '@/assets/css/theme.css'
import '@/assets/css/refine.css'
import '@/assets/css/app.css'

import App from './App.vue'
import router from './router'
import { useAuthStore } from './stores/auth'
import { useThemeStore } from './stores/theme'

const app = createApp(App)
app.use(createPinia())
useThemeStore()

// 새로고침해도 로그인이 유지되도록, 화면을 그리기 전에 Refresh Token 쿠키로 Access Token 을 받아 둠
useAuthStore()
  .restore()
  .finally(() => {
    app.use(router)
    app.mount('#app')
  })
