import { createRouter, createWebHistory } from 'vue-router'
import { Collapse, Dropdown } from 'bootstrap'
import { useAuthStore } from '@/stores/auth'
import { useUiStore } from '@/stores/ui'
import { doneProgress, startProgress } from '@/utils/progress'
import HomeView from '@/views/HomeView.vue'

// 게시판 종류 (URL 의 :type) - board: 여행정보공유, notice: 공지사항, qna: QnA
const BOARD_TYPE = ':type(board|notice|qna)'

const routes = [
  { path: '/', name: 'home', component: HomeView },

  // 여행지 찾기
  { path: '/attraction', name: 'attraction', component: () => import('@/views/attraction/AttractionView.vue'), meta: { title: '지역별 관광지', nav: 'explore', fullBleed: true } },

  // 커뮤니티 - 게시판 · 공지사항 · QnA
  { path: `/board/${BOARD_TYPE}`, name: 'board-list', component: () => import('@/views/board/BoardListView.vue'), meta: { nav: 'community' } },
  { path: `/board/${BOARD_TYPE}/write`, name: 'board-write', component: () => import('@/views/board/BoardFormView.vue'), meta: { nav: 'community', requiresAuth: true } },
  { path: `/board/${BOARD_TYPE}/:no(\\d+)`, name: 'board-detail', component: () => import('@/views/board/BoardDetailView.vue'), meta: { nav: 'community' } },
  { path: `/board/${BOARD_TYPE}/:no(\\d+)/edit`, name: 'board-edit', component: () => import('@/views/board/BoardFormView.vue'), meta: { nav: 'community', requiresAuth: true } },

  // 회원
  { path: '/mypage', name: 'mypage', component: () => import('@/views/member/MyPageView.vue'), meta: { title: '마이페이지', requiresAuth: true } },

  { path: '/attraction/regist', name: 'attraction-regist', component: () => import('@/views/admin/AttractionRegistView.vue'), meta: { title: '관광지 등록', requiresAuth: true, requiresAdmin: true } },
  { path: '/charger', name: 'charger', component: () => import('@/views/charger/ChargerView.vue'), meta: { title: '전기차 충전소', nav: 'explore', fullBleed: true } },
  { path: '/news', name: 'news', component: () => import('@/views/news/NewsView.vue'), meta: { title: '관광지 뉴스', nav: 'explore' } },
  { path: '/plan', name: 'plan', component: () => import('@/views/plan/PlanView.vue'), meta: { title: '나의 여행계획', nav: 'plan', fullBleed: true } },
  { path: '/hotplace', name: 'hotplace', component: () => import('@/views/hotplace/HotplaceView.vue'), meta: { title: '핫플 자랑하기', nav: 'community', fullBleed: true } },

  // 낙서로 코스 만들기 - 지도에 그린 선을 따라 코스
  { path: '/doodle', name: 'doodle', component: () => import('@/views/doodle/DoodleView.vue'), meta: { title: '낙서로 코스 만들기', nav: 'doodle', fullBleed: true } },

  // 여행지 월드컵 (AI 취향 분석) - 리포트는 /worldcup/report?id=
  { path: '/worldcup', name: 'worldcup', component: () => import('@/views/worldcup/WorldcupView.vue'), meta: { title: '여행지 월드컵', nav: 'worldcup' } },
  { path: '/worldcup/report', name: 'worldcup-report', component: () => import('@/views/worldcup/WorldcupView.vue'), meta: { title: '여행지 월드컵 리포트', nav: 'worldcup' } },

  { path: '/:pathMatch(.*)*', name: 'not-found', component: () => import('@/views/NotFoundView.vue'), meta: { title: '페이지를 찾을 수 없음' } },
]

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes,
  scrollBehavior: (to, from, saved) => saved ?? (to.hash ? { el: to.hash } : { top: 0 }),
})

// 화면을 옮기는 동안 위쪽 진행 표시줄 (화면 코드를 내려받는 동안)
router.beforeEach(() => {
  startProgress()
})
router.afterEach(() => doneProgress())
router.onError(() => doneProgress())

// 로그인이 필요한 화면: 로그인 모달을 띄우고, 로그인하면 원래 가려던 화면으로
router.beforeEach((to, from) => {
  // 다른 화면(아직 JSP 인 화면)에서 ?auth=login|signup 으로 들어오면 그 모달을 띄우고 주소에서 뺌
  const { auth: authModal, redirect, ...query } = to.query
  if (authModal === 'login' || authModal === 'signup') {
    if (!useAuthStore().isLoggedIn) useUiStore().openAuth(authModal, { redirect: typeof redirect === 'string' && redirect.startsWith('/') ? redirect : null })
    return { ...to, query, replace: true }
  }
  const auth = useAuthStore()
  if (to.meta.requiresAdmin && auth.isLoggedIn && !auth.isAdmin) {
    useUiStore().notify('관리자만 이용할 수 있습니다.', { type: 'danger' })
    return from.matched.length > 0 ? false : { name: 'home' }
  }
  if (!to.meta.requiresAuth || auth.isLoggedIn) return true
  const ui = useUiStore()
  ui.notify('로그인이 필요합니다.')
  ui.openAuth('login', { redirect: to.fullPath })
  return from.matched.length > 0 ? false : { name: 'home' }
})

// 화면을 옮기면 펼쳐 둔 메뉴를 닫고 탭 제목을 바꿈
router.afterEach((to) => {
  document.querySelectorAll('#header [data-bs-toggle="dropdown"]').forEach((el) => Dropdown.getInstance(el)?.hide())
  const nav = document.getElementById('mainNav')
  if (nav?.classList.contains('show')) Collapse.getOrCreateInstance(nav, { toggle: false }).hide()
  if (to.meta.title) document.title = `EnjoyTrip - ${to.meta.title}`
  else if (to.name === 'home') document.title = 'EnjoyTrip'
})

export default router
