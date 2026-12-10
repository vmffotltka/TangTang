<script setup>
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import GavelMark from '@/components/GavelMark.vue'

const auth = useAuthStore()
const router = useRouter()
const route = useRoute()
const open = ref(false)
const scrolled = ref(false)
watch(() => route.fullPath, () => (open.value = false))

// 자주 쓰는 메뉴만 위에 두고, 게시판류는 "커뮤니티" 하나로 묶습니다.
const links = [
  { to: '/cases', label: '사건' },
  { to: '/precedents', label: '판례' },
  { to: '/rankings', label: '랭킹' },
]
const community = [
  { to: '/notices', label: '공지사항', desc: '서비스 소식' },
  { to: '/boards', label: '자유게시판', desc: '사건 이야기' },
  { to: '/qna', label: 'QnA', desc: '묻고 답하기' },
]
const inCommunity = computed(() => community.some((l) => route.path.startsWith(l.to)))
const isActive = (to) => route.path === to || (to === '/cases' ? /^\/cases\/\d/.test(route.path) : route.path.startsWith(to + '/'))

function onScroll() {
  scrolled.value = window.scrollY > 8
}
onMounted(() => window.addEventListener('scroll', onScroll, { passive: true }))
onBeforeUnmount(() => window.removeEventListener('scroll', onScroll))

async function logout() {
  await auth.logout()
  router.push('/')
}
</script>

<template>
  <header :class="['header', { scrolled }]">
    <div class="container bar">
      <RouterLink to="/" class="brand gavel-host" aria-label="탕탕 홈">
        <span class="brand-mark"><GavelMark /></span>
        <span class="name">탕탕<small>사소한 분쟁 재판소</small></span>
      </RouterLink>

      <button :class="['btn ghost menu', { open }]" :aria-expanded="open" aria-label="메뉴" @click="open = !open">
        <span /><span /><span />
      </button>

      <nav :class="['nav', { open }]">
        <RouterLink v-for="l in links" :key="l.to" :to="l.to" :class="['nav-link', { active: isActive(l.to) }]">{{ l.label }}</RouterLink>
        <div class="dropdown">
          <button type="button" :class="['nav-link', 'drop-btn', { active: inCommunity }]" aria-haspopup="true">커뮤니티 <span class="caret">▾</span></button>
          <div class="drop-menu">
            <RouterLink v-for="l in community" :key="l.to" :to="l.to" class="drop-item">
              <b>{{ l.label }}</b><span>{{ l.desc }}</span>
            </RouterLink>
          </div>
        </div>
        <span class="spacer" />
        <template v-if="auth.loggedIn">
          <RouterLink v-if="auth.isAdmin" to="/admin" :class="['nav-link', { active: isActive('/admin') }]">관리자</RouterLink>
          <RouterLink to="/me" class="nav-link me"><span class="avatar">{{ auth.member?.nickname?.[0] }}</span>{{ auth.member?.nickname }}</RouterLink>
          <button class="btn ghost sm" @click="logout">로그아웃</button>
        </template>
        <RouterLink v-else :to="{ name: 'login', query: { redirect: route.fullPath } }" class="nav-link">로그인</RouterLink>
        <RouterLink to="/cases/new" class="btn seal sm cta">사건 접수</RouterLink>
      </nav>
    </div>
  </header>
</template>

<style scoped>
.header { position: sticky; top: 0; z-index: 20; background: rgba(251, 247, 240, 0.86); backdrop-filter: saturate(1.4) blur(10px); border-bottom: 1px solid transparent; transition: border-color var(--mid) ease, box-shadow var(--mid) ease; }
.header.scrolled { border-bottom-color: var(--line); box-shadow: 0 4px 20px rgba(43, 33, 26, 0.06); }
.bar { display: flex; align-items: center; gap: 22px; min-height: 66px; }
.brand { display: flex; align-items: center; gap: 10px; font-weight: 800; }
.brand-mark { width: 38px; height: 38px; flex: none; border-radius: 11px; background: var(--seal); color: var(--gold-2); padding: 6px; box-shadow: 0 3px 10px rgba(168, 50, 45, 0.28); --band: rgba(36, 27, 21, 0.35); }
.name { display: flex; flex-direction: column; font-family: var(--serif); font-size: 1.42rem; font-weight: 900; line-height: 1; letter-spacing: 0.02em; white-space: nowrap; }
.name small { font-family: var(--sans); font-size: 0.66rem; font-weight: 650; letter-spacing: 0.06em; color: var(--muted); margin-top: 4px; }
.nav { display: flex; align-items: center; gap: 2px; flex: 1; }
.nav > * { flex: none; }
.nav > .spacer { flex: 1; }
.nav-link { position: relative; display: inline-flex; align-items: center; gap: 6px; padding: 8px 12px; border: 0; background: none; cursor: pointer; border-radius: 8px; color: var(--ink-2); font-weight: 650; font-size: 0.95rem; white-space: nowrap; transition: color var(--fast) ease, background var(--fast) ease; }
.nav-link:hover { color: var(--ink); background: var(--paper-2); }
/* 지금 있는 메뉴 - 인주색 밑줄이 펼쳐집니다 */
.nav-link::after { content: ''; position: absolute; left: 12px; right: 12px; bottom: 2px; height: 2px; border-radius: 2px; background: var(--seal); transform: scaleX(0); transition: transform var(--mid) var(--ease); }
.nav-link.active { color: var(--ink); }
.nav-link.active::after { transform: scaleX(1); }
.cta { margin-left: 6px; }
.me { color: var(--brown); }
.avatar { width: 24px; height: 24px; border-radius: 50%; background: var(--brown); color: #fff; display: grid; place-items: center; font-size: 0.75rem; }

.dropdown { position: relative; }
.caret { font-size: 0.7rem; transition: transform var(--fast) ease; }
.dropdown:hover .caret, .dropdown:focus-within .caret { transform: rotate(180deg); }
.drop-menu { position: absolute; top: calc(100% + 6px); left: -8px; min-width: 200px; padding: 6px; background: #fff; border: 1px solid var(--line); border-radius: 12px; box-shadow: var(--shadow-lift);
  opacity: 0; visibility: hidden; transform: translateY(-6px); transition: opacity var(--fast) ease, transform var(--mid) var(--ease), visibility var(--fast); }
.dropdown::before { content: ''; position: absolute; left: 0; right: 0; top: 100%; height: 10px; }
.dropdown:hover .drop-menu, .dropdown:focus-within .drop-menu { opacity: 1; visibility: visible; transform: none; }
.drop-item { display: flex; flex-direction: column; padding: 9px 12px; border-radius: 8px; transition: background var(--fast) ease; }
.drop-item:hover, .drop-item.router-link-active { background: var(--paper-2); }
.drop-item b { font-size: 0.93rem; }
.drop-item span { font-size: 0.8rem; color: var(--muted); }

/* 햄버거 → X */
.menu { display: none; margin-left: auto; width: 42px; padding: 0; flex-direction: column; gap: 5px; }
.menu span { display: block; width: 20px; height: 2px; border-radius: 2px; background: var(--ink); transition: transform var(--mid) var(--ease), opacity var(--fast) ease; }
.menu.open span:nth-child(1) { transform: translateY(7px) rotate(45deg); }
.menu.open span:nth-child(2) { opacity: 0; }
.menu.open span:nth-child(3) { transform: translateY(-7px) rotate(-45deg); }

@media (max-width: 960px) {
  .menu { display: inline-flex; }
  .nav { position: absolute; top: 66px; left: 0; right: 0; flex-direction: column; align-items: stretch; gap: 2px; background: var(--paper); border-bottom: 1px solid var(--line); box-shadow: var(--shadow-lift); padding: 10px 16px 18px;
    opacity: 0; visibility: hidden; transform: translateY(-8px); transition: opacity var(--fast) ease, transform var(--mid) var(--ease), visibility var(--fast); }
  .nav.open { opacity: 1; visibility: visible; transform: none; }
  .nav .spacer { display: none; }
  .nav-link { padding: 11px 12px; }
  .nav-link::after { left: 0; right: auto; top: 10px; bottom: 10px; width: 3px; height: auto; transform: scaleY(0); }
  .nav-link.active::after { transform: scaleY(1); }
  .drop-btn { display: none; }
  .drop-menu { position: static; opacity: 1; visibility: visible; transform: none; box-shadow: none; border: 0; padding: 0; background: none; min-width: 0; }
  .drop-item { flex-direction: row; align-items: baseline; gap: 8px; padding: 11px 12px; }
  .cta { margin: 8px 0 0; min-height: 44px; }
}
</style>
