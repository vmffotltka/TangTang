<script setup>
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useUiStore } from '@/stores/ui'
import ThemeToggle from '@/components/layout/ThemeToggle.vue'
import '@/assets/css/navigation.css'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const ui = useUiStore()
const header = ref(null)
const mobileToggle = ref(null)
const mobileOpen = ref(false)
const openMenu = ref(null)
let activeTrigger = null
let desktopQuery

const navigation = [
  { to: '/worldcup', title: '여행지 월드컵' },
  { to: '/doodle', title: '낙서 코스' },
  {
    id: 'explore', title: '여행지 찾기', items: [
      { to: '/attraction', title: '지역별 관광지', desc: '가고 싶은 곳을 지도에서 찾아보세요', icon: 'm9 4-6 2v14l6-2 6 2 6-2V4l-6 2-6-2Zm0 0v14m6-12v14' },
      { to: '/charger', title: '전기차 충전소', desc: '여행길에 가까운 충전소를 확인해요', icon: 'm13 2-9 12h7l-1 8 9-12h-7l1-8Z' },
      { to: '/news', title: '관광지 뉴스', desc: '여행지의 새로운 소식을 모았어요', icon: 'M4 5h13v14H6a2 2 0 0 1-2-2V5Zm13 4h3v8a2 2 0 0 1-2 2M8 9h5m-5 4h5m-5 3h3' },
    ],
  },
  { to: '/plan', title: '나의 여행계획' },
  {
    id: 'community', title: '커뮤니티', items: [
      { to: '/hotplace', title: '핫플 자랑하기', desc: '나만 아는 멋진 장소를 나눠요', icon: 'M4 8h3l2-3h6l2 3h3v11H4V8Zm11 5a3 3 0 1 1-6 0 3 3 0 0 1 6 0Z' },
      { to: '/board/board', title: '여행정보공유', desc: '직접 다녀온 여행 팁과 이야기', icon: 'M4 5h16v11H9l-5 4V5Zm4 4h8m-8 3h5' },
      { to: '/board/qna', title: 'QnA', desc: '궁금한 점을 편하게 물어보세요', icon: 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18ZM9.5 9a2.5 2.5 0 1 1 3.5 2.3c-.6.3-1 .9-1 1.6v.6M12 17h.01' },
      { to: '/board/notice', title: '공지사항', desc: 'EnjoyTrip 소식과 이용 안내', icon: 'M4 10v4h3l6 4V6L7 10H4Zm12-1a4 4 0 0 1 0 6m2.5-8.5a8 8 0 0 1 0 11' },
    ],
  },
]

const isActive = (to) => route.path === to || route.path.startsWith(`${to}/`)
const initial = computed(() => auth.user?.name?.charAt(0) || '나')

function closeMenus({ restoreFocus = false } = {}) {
  const trigger = openMenu.value ? activeTrigger : mobileToggle.value
  openMenu.value = null
  mobileOpen.value = false
  if (restoreFocus) trigger?.focus()
}

async function toggleDropdown(id, event, focusFirst = false) {
  const shouldOpen = openMenu.value !== id || focusFirst
  openMenu.value = shouldOpen ? id : null
  activeTrigger = event.currentTarget
  if (focusFirst && shouldOpen) {
    await nextTick()
    document.getElementById(`nav-${id}`)?.querySelector('a, button')?.focus()
  }
}

async function toggleMobile() {
  openMenu.value = null
  mobileOpen.value = !mobileOpen.value
  if (mobileOpen.value) {
    await nextTick()
    header.value?.querySelector('.header-navigation .header-nav-link')?.focus()
  }
}

function onEscape(event) {
  if (!openMenu.value && !mobileOpen.value) return
  event.preventDefault()
  event.stopPropagation()
  if (openMenu.value) {
    openMenu.value = null
    activeTrigger?.focus()
  } else {
    closeMenus({ restoreFocus: true })
  }
}

function onOutsidePointer(event) {
  if (!header.value?.contains(event.target)) closeMenus()
}

function onFocusOut(event) {
  const next = event.relatedTarget
  if (!next) return
  if (!header.value?.contains(next)) {
    closeMenus()
    return
  }
  const group = event.target.closest('.nav-disclosure')
  if (group && !group.contains(next)) openMenu.value = null
}

function moveInDropdown(event) {
  if (!['ArrowDown', 'ArrowUp', 'Home', 'End'].includes(event.key)) return
  const items = [...event.currentTarget.querySelectorAll('a, button')]
  const current = items.indexOf(document.activeElement)
  if (current < 0 || !items.length) return
  event.preventDefault()
  let next = event.key === 'ArrowDown' ? (current + 1) % items.length : (current - 1 + items.length) % items.length
  if (event.key === 'Home') next = 0
  if (event.key === 'End') next = items.length - 1
  items[next].focus()
}

function openAuth(mode) {
  closeMenus()
  ui.openAuth(mode)
}

async function logout() {
  closeMenus()
  await auth.logout()
  ui.notify('로그아웃했습니다.')
  if (route.meta.requiresAuth) router.push({ name: 'home' })
}

function onDesktopChange(event) {
  if (event.matches) closeMenus()
}

watch(() => route.fullPath, () => closeMenus())
watch(() => auth.isLoggedIn, () => closeMenus())
watch(mobileOpen, (open) => document.documentElement.classList.toggle('et-navigation-open', open))

onMounted(() => {
  document.addEventListener('pointerdown', onOutsidePointer)
  desktopQuery = window.matchMedia('(min-width: 1100px)')
  desktopQuery.addEventListener('change', onDesktopChange)
})
onBeforeUnmount(() => {
  document.removeEventListener('pointerdown', onOutsidePointer)
  desktopQuery?.removeEventListener('change', onDesktopChange)
  document.documentElement.classList.remove('et-navigation-open')
})
</script>

<template>
  <header id="header" ref="header" class="app-header" @keydown.esc="onEscape" @focusout="onFocusOut">
    <div class="header-inner">
      <RouterLink class="header-brand" to="/" aria-label="EnjoyTrip 홈" @click="closeMenus()">
        <span class="header-brand-mark" aria-hidden="true">
          <svg viewBox="0 0 24 24" fill="none"><path d="M19 10c0 5-7 10-7 10S5 15 5 10a7 7 0 1 1 14 0Z" /><circle cx="12" cy="10" r="2.5" /></svg>
        </span>
        <span>EnjoyTrip</span>
      </RouterLink>

      <nav id="mainNav" class="header-navigation" :class="{ 'is-open': mobileOpen }" aria-label="주요 메뉴">
        <p class="mobile-nav-heading">어떤 여행을 떠나볼까요?</p>
        <ul class="header-nav-list">
          <li v-for="item in navigation" :key="item.id || item.to" :class="{ 'nav-disclosure': item.items }">
            <template v-if="item.items">
              <button :id="`nav-trigger-${item.id}`" type="button" class="header-nav-link"
                :class="{ 'is-active': route.meta.nav === item.id, 'is-expanded': openMenu === item.id }"
                :aria-expanded="openMenu === item.id" :aria-controls="`nav-${item.id}`"
                @click="toggleDropdown(item.id, $event)" @keydown.down.prevent="toggleDropdown(item.id, $event, true)">
                {{ item.title }}
                <svg class="nav-chevron" viewBox="0 0 20 20" aria-hidden="true"><path d="m6 8 4 4 4-4" /></svg>
              </button>
              <div v-show="openMenu === item.id" :id="`nav-${item.id}`" class="nav-popover" :aria-labelledby="`nav-trigger-${item.id}`" @keydown="moveInDropdown">
                <ul class="nav-subitems">
                  <li v-for="link in item.items" :key="link.to">
                    <RouterLink class="nav-subitem" :class="{ 'is-active': isActive(link.to) }" :to="link.to" @click="closeMenus()">
                      <span class="nav-subitem-icon" aria-hidden="true"><svg viewBox="0 0 24 24"><path :d="link.icon" /></svg></span>
                      <span><strong>{{ link.title }}</strong><small>{{ link.desc }}</small></span>
                      <svg class="nav-subitem-arrow" viewBox="0 0 20 20" aria-hidden="true"><path d="m8 6 4 4-4 4" /></svg>
                    </RouterLink>
                  </li>
                </ul>
              </div>
            </template>
            <RouterLink v-else class="header-nav-link" :class="{ 'is-active': isActive(item.to) }" :to="item.to" @click="closeMenus()">{{ item.title }}</RouterLink>
          </li>
        </ul>
        <p class="mobile-nav-caption">가벼운 마음으로, 새로운 여행을.</p>
      </nav>

      <div class="header-actions">
        <ThemeToggle />
        <div v-if="auth.isLoggedIn" class="nav-disclosure header-account">
          <button id="nav-trigger-user" type="button" class="header-user" :aria-expanded="openMenu === 'user'" aria-controls="nav-user"
            @click="toggleDropdown('user', $event)" @keydown.down.prevent="toggleDropdown('user', $event, true)">
            <span class="header-avatar" aria-hidden="true">{{ initial }}</span>
            <span class="header-user-name">{{ auth.user.name }}님</span>
            <span class="visually-hidden">내 계정 메뉴</span>
            <svg class="nav-chevron" viewBox="0 0 20 20" aria-hidden="true"><path d="m6 8 4 4 4-4" /></svg>
          </button>
          <div v-show="openMenu === 'user'" id="nav-user" class="nav-popover nav-account-popover" aria-labelledby="nav-trigger-user" @keydown="moveInDropdown">
            <p class="nav-account-heading">{{ auth.user.name }}님, 반가워요</p>
            <RouterLink class="nav-account-link" to="/mypage" @click="closeMenus()">마이페이지</RouterLink>
            <RouterLink v-if="auth.isAdmin" class="nav-account-link" to="/attraction/regist" @click="closeMenus()">관광지 등록 <span>관리자</span></RouterLink>
            <hr />
            <button type="button" class="nav-account-link" @click="logout">로그아웃</button>
          </div>
        </div>
        <template v-else>
          <button type="button" class="header-signup" @click="openAuth('signup')">회원가입</button>
          <button type="button" class="header-login" @click="openAuth('login')">로그인</button>
        </template>
        <button ref="mobileToggle" type="button" class="header-menu-toggle" :aria-label="mobileOpen ? '메뉴 닫기' : '메뉴 열기'"
          :aria-expanded="mobileOpen" aria-controls="mainNav" @click="toggleMobile">
          <svg viewBox="0 0 24 24" aria-hidden="true"><path v-if="mobileOpen" d="m6 6 12 12M6 18 18 6" /><path v-else d="M4 7h16M4 12h16M4 17h16" /></svg>
        </button>
      </div>
    </div>
    <button v-if="mobileOpen" type="button" class="header-scrim" tabindex="-1" aria-hidden="true" @click="closeMenus({ restoreFocus: true })"></button>
  </header>
</template>
