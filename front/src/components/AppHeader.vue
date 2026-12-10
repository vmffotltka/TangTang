<script setup>
import { ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'

const auth = useAuthStore()
const router = useRouter()
const route = useRoute()
const open = ref(false)
watch(() => route.fullPath, () => (open.value = false))

const links = [
  { to: '/cases', label: '사건 목록' },
  { to: '/precedents', label: '판례 · 판례집' },
  { to: '/rankings', label: '랭킹' },
  { to: '/boards', label: '자유게시판' },
  { to: '/notices', label: '공지' },
  { to: '/qna', label: 'QnA' },
]

async function logout() {
  await auth.logout()
  router.push('/')
}
</script>

<template>
  <header class="header">
    <div class="container bar">
      <RouterLink to="/" class="brand" aria-label="사소한 분쟁 재판소 홈">
        <span class="brand-seal" aria-hidden="true">판</span>
        <span class="name">사소한 분쟁 재판소</span>
      </RouterLink>
      <button class="btn ghost menu" :aria-expanded="open" aria-label="메뉴" @click="open = !open">☰</button>
      <nav :class="['nav', { open }]">
        <RouterLink v-for="l in links" :key="l.to" :to="l.to" class="nav-link">{{ l.label }}</RouterLink>
        <span class="spacer" />
        <RouterLink to="/cases/new" class="btn seal sm">사건 접수</RouterLink>
        <template v-if="auth.loggedIn">
          <RouterLink v-if="auth.isAdmin" to="/admin" class="nav-link">관리자</RouterLink>
          <RouterLink to="/me" class="nav-link me">{{ auth.member?.nickname }}</RouterLink>
          <button class="btn ghost sm" @click="logout">로그아웃</button>
        </template>
        <template v-else>
          <RouterLink :to="{ name: 'login', query: { redirect: route.fullPath } }" class="nav-link">로그인</RouterLink>
        </template>
      </nav>
    </div>
  </header>
</template>

<style scoped>
.header { position: sticky; top: 0; z-index: 20; background: rgba(251, 247, 240, 0.94); backdrop-filter: blur(6px); border-bottom: 1px solid var(--line); }
.bar { display: flex; align-items: center; gap: 18px; min-height: 64px; }
.brand { display: flex; align-items: center; gap: 10px; font-weight: 800; }
.brand-seal { width: 34px; height: 34px; border-radius: 50%; border: 2px solid var(--seal); color: var(--seal); display: grid; place-items: center; font-family: var(--serif); font-weight: 800; }
.name { font-family: var(--serif); font-size: 1.08rem; white-space: nowrap; }
.nav { display: flex; align-items: center; gap: 4px; flex: 1; }
.nav > * { flex: none; }
.nav > .spacer { flex: 1; }
.nav-link { padding: 8px 10px; border-radius: 8px; color: var(--ink-2); font-weight: 600; font-size: 0.93rem; white-space: nowrap; }
.nav-link:hover, .nav-link.router-link-active { color: var(--ink); background: var(--paper-2); }
.me { color: var(--brown); }
.menu { display: none; margin-left: auto; font-size: 1.3rem; }
@media (max-width: 960px) {
  .menu { display: inline-flex; }
  .nav { display: none; position: absolute; top: 64px; left: 0; right: 0; flex-direction: column; align-items: stretch; background: var(--paper); border-bottom: 1px solid var(--line); padding: 8px 16px 16px; }
  .nav.open { display: flex; }
  .nav .spacer { display: none; }
}
</style>
