<script setup>
import { computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useUiStore } from '@/stores/ui'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const ui = useUiStore()

// 메뉴 묶음: 여행지 월드컵(강조) · 여행지 찾기 ▾ · 나의 여행계획 · 커뮤니티 ▾
const exploreItems = [
  { to: '/attraction', title: '지역별 관광지', desc: '지도에서 관광지 찾기 · AI 여행 안내', icon: 'M9 4 3 6v14l6-2 6 2 6-2V4l-6 2-6-2zM9 4v14M15 6v14' },
  { to: '/charger', title: '전기차 충전소', desc: '충전소 위치와 지금 충전 가능 여부', icon: 'M13 2 4 14h7l-1 8 9-12h-7l1-8z' },
  { to: '/news', title: '관광지 뉴스', desc: '여행지 관련 최신 소식 모아 보기', icon: 'M4 5h13v14H6a2 2 0 0 1-2-2V5zM17 9h3v8a2 2 0 0 1-2 2M8 9h5M8 13h5M8 16h3' },
]
const communityItems = [
  { to: '/hotplace', title: '핫플 자랑하기', desc: '사진과 함께 나만 아는 장소 공유', icon: 'M4 8h3l2-3h6l2 3h3v11H4V8z' },
  { to: '/board/board', title: '여행정보공유', desc: '여행 팁과 후기 나누기', icon: 'M4 5h16v11H9l-5 4V5zM8 9h8M8 12h5' },
  { to: '/board/qna', title: 'QnA', desc: '궁금한 점을 묻고 답변 받기', icon: 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM9.5 9a2.5 2.5 0 1 1 3.5 2.3c-.6.3-1 .9-1 1.6v.6M12 17h.01' },
  { to: '/board/notice', title: '공지사항', desc: 'EnjoyTrip 소식과 안내', icon: 'M4 10v4h3l6 4V6L7 10H4zM16 9a4 4 0 0 1 0 6M18.5 6.5a8 8 0 0 1 0 11' },
]

const isActive = (to) => route.path === to || route.path.startsWith(`${to}/`)
const navGroup = computed(() => route.meta.nav)
const initial = computed(() => auth.user?.name?.charAt(0) ?? '')

async function logout() {
  await auth.logout()
  ui.notify('로그아웃했습니다.')
  if (route.meta.requiresAuth) router.push({ name: 'home' })
}
</script>

<template>
  <header id="header">
    <nav class="navbar navbar-expand-xl bg-body-tertiary shadow-sm" aria-label="주요 메뉴">
      <div class="container">
        <RouterLink class="navbar-brand fw-bold" to="/">EnjoyTrip</RouterLink>
        <button class="navbar-toggler" type="button" data-bs-toggle="collapse" data-bs-target="#mainNav"
          aria-controls="mainNav" aria-expanded="false" aria-label="메뉴 열기">
          <span class="navbar-toggler-icon"></span>
        </button>
        <div id="mainNav" class="collapse navbar-collapse">
          <ul class="navbar-nav nav-main">
            <li class="nav-item">
              <RouterLink class="nav-link nav-feature" active-class="active" to="/worldcup">
                <svg class="nav-feature-icon" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M12 2.5l1.9 5.6 5.6 1.9-5.6 1.9L12 17.5l-1.9-5.6L4.5 10l5.6-1.9L12 2.5zM18.5 14.5l.9 2.6 2.6.9-2.6.9-.9 2.6-.9-2.6-2.6-.9 2.6-.9.9-2.6z" /></svg>
                여행지 월드컵<span class="nav-feature-badge">AI</span>
              </RouterLink>
            </li>
            <li class="nav-item">
              <RouterLink class="nav-link nav-feature nav-doodle" active-class="active" to="/doodle">
                <svg class="nav-feature-icon" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M3 21l1.2-4.6L16.5 4.1a2 2 0 0 1 2.8 0l.6.6a2 2 0 0 1 0 2.8L7.6 19.8z" /></svg>
                낙서 코스<span class="nav-feature-badge">NEW</span>
              </RouterLink>
            </li>

            <li class="nav-item dropdown nav-mega">
              <button type="button" class="nav-link dropdown-toggle" :class="{ active: navGroup === 'explore' }"
                data-bs-toggle="dropdown" data-bs-display="static" aria-expanded="false">여행지 찾기</button>
              <div class="dropdown-menu mega-menu">
                <div class="container mega-inner">
                  <div class="mega-intro"><strong>여행지 찾기</strong><p>지도에서 관광지를 찾고, 궁금한 점은 AI 안내로 물어보세요.</p></div>
                  <div class="mega-items">
                    <RouterLink v-for="item in exploreItems" :key="item.to" class="mega-item" :class="{ active: isActive(item.to) }" :to="item.to">
                      <span class="mega-icon" aria-hidden="true"><svg viewBox="0 0 24 24"><path :d="item.icon" /></svg></span>
                      <span><strong>{{ item.title }}</strong><small>{{ item.desc }}</small></span>
                    </RouterLink>
                  </div>
                  <RouterLink class="mega-feature" to="/worldcup"><span class="mega-feature-eyebrow">추천</span><strong>어디 갈지 모르겠다면?</strong><small>여행지 월드컵으로 취향에 맞는 곳과 여행 코스를 찾아보세요 →</small></RouterLink>
                </div>
              </div>
            </li>

            <li class="nav-item"><RouterLink class="nav-link" active-class="active" to="/plan">나의 여행계획</RouterLink></li>

            <li class="nav-item dropdown nav-mega">
              <button type="button" class="nav-link dropdown-toggle" :class="{ active: navGroup === 'community' }"
                data-bs-toggle="dropdown" data-bs-display="static" aria-expanded="false">커뮤니티</button>
              <div class="dropdown-menu mega-menu">
                <div class="container mega-inner">
                  <div class="mega-intro"><strong>커뮤니티</strong><p>다녀온 곳을 자랑하고, 여행 정보를 나눠요.</p></div>
                  <div class="mega-items">
                    <RouterLink v-for="item in communityItems" :key="item.to" class="mega-item" :class="{ active: isActive(item.to) }" :to="item.to">
                      <span class="mega-icon" aria-hidden="true"><svg viewBox="0 0 24 24"><path :d="item.icon" /></svg></span>
                      <span><strong>{{ item.title }}</strong><small>{{ item.desc }}</small></span>
                    </RouterLink>
                  </div>
                  <RouterLink class="mega-feature" to="/board/qna"><span class="mega-feature-eyebrow">문의</span><strong>궁금한 점이 있나요?</strong><small>QnA 게시판에 남기면 관리자가 답변해 드려요 →</small></RouterLink>
                </div>
              </div>
            </li>
          </ul>

          <ul id="nav-auth" class="navbar-nav ms-xl-auto align-items-xl-center">
            <li v-if="auth.isLoggedIn" class="nav-item dropdown">
              <button type="button" class="nav-link dropdown-toggle nav-user" :class="{ active: route.name === 'mypage' || route.name === 'attraction-regist' }"
                data-bs-toggle="dropdown" aria-expanded="false">
                <span class="nav-avatar" aria-hidden="true">{{ initial }}</span>
                <span>{{ auth.user.name }}님</span>
              </button>
              <ul class="dropdown-menu dropdown-menu-end nav-user-menu">
                <li><RouterLink class="dropdown-item" active-class="active" to="/mypage">마이페이지</RouterLink></li>
                <li v-if="auth.isAdmin">
                  <RouterLink class="dropdown-item" active-class="active" to="/attraction/regist">관광지 등록 <span class="nav-admin-badge">관리자</span></RouterLink>
                </li>
                <li><hr class="dropdown-divider" /></li>
                <li><button type="button" class="dropdown-item" @click="logout">로그아웃</button></li>
              </ul>
            </li>
            <template v-else>
              <li class="nav-item"><button type="button" class="nav-link" @click="ui.openAuth('signup')">회원가입</button></li>
              <li class="nav-item"><button type="button" class="nav-link" @click="ui.openAuth('login')">로그인</button></li>
            </template>
          </ul>
        </div>
      </div>
    </nav>
  </header>
</template>
