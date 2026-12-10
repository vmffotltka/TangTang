<script setup>
import { onMounted, onBeforeUnmount, ref } from 'vue'
import { useRouter } from 'vue-router'
import AppHeader from '@/components/AppHeader.vue'
import { useAuthStore } from '@/stores/auth'

const auth = useAuthStore()
const router = useRouter()

// 토큰이 만료되면(401) 로그아웃 상태로 돌리고 로그인 화면으로
function onUnauthorized() {
  if (!auth.loggedIn) return
  auth.clear()
  router.push({ name: 'login', query: { redirect: router.currentRoute.value.fullPath } })
}

// 화면을 옮기는 동안 위쪽에 얇은 진행 막대를 보여 줍니다.
const progress = ref('idle') // idle | loading | done
let doneTimer = null
const offBefore = router.beforeEach(() => {
  clearTimeout(doneTimer)
  progress.value = 'loading'
})
const offAfter = router.afterEach(() => {
  progress.value = 'done'
  doneTimer = setTimeout(() => (progress.value = 'idle'), 400)
})

onMounted(() => window.addEventListener('court:unauthorized', onUnauthorized))
onBeforeUnmount(() => {
  window.removeEventListener('court:unauthorized', onUnauthorized)
  offBefore()
  offAfter()
})
</script>

<template>
  <div :class="['route-progress', progress]" aria-hidden="true" />
  <AppHeader />
  <main class="page">
    <RouterView v-slot="{ Component, route }">
      <Transition name="route" mode="out-in">
        <component :is="Component" :key="route.fullPath" />
      </Transition>
    </RouterView>
  </main>
  <footer class="site-footer">
    <div class="container footer">
      <dl class="f-meta">
        <div><dt>도메인</dt><dd>생활 · 커뮤니티</dd></div>
        <div><dt>팀</dt><dd>유현서 <span>팀장</span> · 김보빈 <span>팀원</span></dd></div>
        <div><dt>소속</dt><dd>SSAFY 16기 Java 전공 10반</dd></div>
        <div><dt>프로젝트</dt><dd>SSAFY 최종 관통 프로젝트</dd></div>
      </dl>
    </div>
    <p class="container f-note">판결은 재미를 위한 시뮬레이션이며 법적 효력이 없습니다.</p>
  </footer>
</template>

<style>
.route-progress { position: fixed; top: 0; left: 0; height: 3px; width: 0; z-index: 50; background: linear-gradient(90deg, var(--seal), #d0574f); box-shadow: 0 0 8px rgba(168, 50, 45, 0.5); opacity: 0; pointer-events: none; }
.route-progress.loading { opacity: 1; width: 75%; transition: width 2.4s cubic-bezier(0.1, 0.7, 0.2, 1); }
.route-progress.done { opacity: 0; width: 100%; transition: width 0.2s ease, opacity 0.3s ease 0.15s; }
.f-meta { display: flex; gap: 12px 40px; flex-wrap: wrap; margin: 0; }
.f-meta dt { font-size: 0.74rem; letter-spacing: 0.08em; color: var(--gold-2); font-weight: 700; margin-bottom: 2px; }
.f-meta dd { margin: 0; color: #f6efe4; font-weight: 600; }
.f-meta dd span { color: rgba(246, 239, 228, 0.5); font-weight: 500; font-size: 0.8rem; }
.site-footer .f-note { margin-top: 24px; padding-top: 16px; border-top: 1px solid rgba(246, 239, 228, 0.1); font-size: 0.8rem; color: rgba(246, 239, 228, 0.42); }
</style>
