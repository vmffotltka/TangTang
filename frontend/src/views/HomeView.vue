<script setup>
import { onBeforeUnmount, onMounted, ref } from 'vue'
import { latestArticles } from '@/api/boards'
import { toDate } from '@/utils/boards'
import heroImage from '@/assets/images/worldcup-journey.png'
import '@/assets/css/home.css'

// 첫 화면: 취향 질문 미리보기 카드가 몇 초마다 다음 질문으로 넘어가고, 한쪽이 선택되는 모습을 보여 줌
const PAIRS = [
  ['더 좋아하는 풍경', '⛰️', '산', '🌊', '바다'],
  ['여행지에서 다닐 때', '🚲', '자전거', '👟', '도보'],
  ['머물고 싶은 곳', '🌿', '자연', '🏙️', '도시'],
  ['관심 가는 쪽', '🏯', '역사', '🖼️', '현대문화'],
  ['하루를 보낼 곳', '🏛️', '실내', '☀️', '야외'],
]
const FEATURES = [
  ['/attraction', '지역별 관광지', '지도에서 관광지를 찾고, 궁금한 점은 AI 여행 안내에 물어보세요.', '🗺️'],
  ['/plan', '나의 여행계획', '가고 싶은 곳을 담고 순서를 바꿔 동선과 일정을 저장하세요.', '📍'],
  ['/hotplace', '핫플 자랑하기', '여행지에서 찍은 사진으로 나만 아는 장소를 남겨 보세요.', '📸'],
  ['/charger', '전기차 충전소', '여행지 근처 충전소 위치와 지금 충전할 수 있는지 확인하세요.', '⚡'],
]

const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches
const step = ref(0)
const picked = ref(-1) // 미리보기에서 고른 쪽 (0: 왼쪽, 2: 오른쪽)
const pairKey = ref(0)
let pairTimer = null
let pickTimer = null

function showPair() {
  picked.value = -1
  pairKey.value++ // 다시 그려서 등장 애니메이션
  if (!reduceMotion) pickTimer = setTimeout(() => (picked.value = step.value % 2 === 0 ? 2 : 0), 1300)
}

// 아래 구획은 스크롤해서 보일 때 차례로 나타남
const root = ref(null)
let observer = null

const latest = ref({ notice: [], board: [], qna: [] })

onMounted(async () => {
  showPair()
  if (!reduceMotion) {
    pairTimer = setInterval(() => {
      step.value += 1
      showPair()
    }, 2800)
  }

  const items = root.value.querySelectorAll('.home-reveal')
  if (reduceMotion || !('IntersectionObserver' in window)) {
    items.forEach((el) => el.classList.add('is-in'))
  } else {
    observer = new IntersectionObserver((entries) => entries.forEach((entry) => {
      if (entry.isIntersecting) {
        entry.target.classList.add('is-in')
        observer.unobserve(entry.target)
      }
    }), { threshold: 0.15 })
    items.forEach((el) => observer.observe(el))
  }

  const [notice, board, qna] = await Promise.allSettled(['notice', 'board', 'qna'].map((type) => latestArticles(type, 5)))
  latest.value = {
    notice: notice.value ?? [],
    board: board.value ?? [],
    qna: qna.value ?? [],
  }
})

onBeforeUnmount(() => {
  clearInterval(pairTimer)
  clearTimeout(pickTimer)
  observer?.disconnect()
})

const BOARD_BLOCKS = [
  ['notice', '공지사항'],
  ['board', '여행정보공유 최신글'],
  ['qna', 'QnA 최신 질문'],
]
</script>

<template>
  <main ref="root" class="home">
    <!-- 1. 첫 화면: 여행지 월드컵 일러스트가 화면을 채우는 히어로 -->
    <section class="home-hero" aria-labelledby="home-title">
      <div class="home-hero-bg" aria-hidden="true"><img :src="heroImage" alt="" fetchpriority="high" /></div>
      <div class="container home-hero-inner">
        <div class="home-hero-copy">
          <span class="home-pill"><span aria-hidden="true">✦</span> AI 여행지 월드컵</span>
          <h1 id="home-title">어디 갈지 고민될 땐,<br /><em>둘 중 하나</em>만 고르세요</h1>
          <p>취향 질문에 답하고 여행지 대결을 하다 보면 <br />내 취향에 맞는 여행지와 일차별 여행 코스가 완성돼요.</p>
          <div class="home-cta">
            <RouterLink class="home-btn-primary" to="/worldcup?start=1">여행지 월드컵 시작하기 <span aria-hidden="true">→</span></RouterLink>
            <RouterLink class="home-btn-ghost" to="/attraction">관광지 둘러보기</RouterLink>
          </div>
          <ul class="home-stats">
            <li><strong>12</strong><span>취향 질문</span></li>
            <li><strong>16·32</strong><span>강 대진</span></li>
            <li><strong>1~3일</strong><span>코스 추천</span></li>
          </ul>
        </div>
        <!-- 오른쪽: 실제 질문처럼 둘 중 하나를 고르는 모습을 미리 보여 주는 카드 (장식) -->
        <RouterLink class="home-vs" to="/worldcup?start=1" aria-label="여행지 월드컵 미리보기 - 시작하기">
          <span class="home-vs-top">
            <span class="home-vs-step">QUESTION {{ String((step % 12) + 1).padStart(2, '0') }}</span>
            <span class="home-vs-live"><i></i>미리보기</span>
          </span>
          <strong class="home-vs-q">{{ PAIRS[step % PAIRS.length][0] }}</strong>
          <span :key="pairKey" class="home-vs-pair is-in">
            <span class="home-vs-opt" :class="{ 'is-picked': picked === 0 }"><b>{{ PAIRS[step % PAIRS.length][1] }}</b>{{ PAIRS[step % PAIRS.length][2] }}</span>
            <span class="home-vs-mid">VS</span>
            <span class="home-vs-opt" :class="{ 'is-picked': picked === 2 }"><b>{{ PAIRS[step % PAIRS.length][3] }}</b>{{ PAIRS[step % PAIRS.length][4] }}</span>
          </span>
          <span class="home-vs-foot">이렇게 12번 고르면 대결이 시작돼요 <span aria-hidden="true">→</span></span>
        </RouterLink>
      </div>
      <a class="home-scroll" href="#home-how" aria-label="아래로 이동"><span></span></a>
    </section>

    <!-- 2. 진행 방법 -->
    <section id="home-how" class="container home-section home-how" aria-labelledby="home-how-title">
      <span class="home-eyebrow">HOW IT WORKS</span>
      <h2 id="home-how-title">세 단계면 여행지가 정해져요</h2>
      <ol class="home-steps">
        <li class="home-reveal">
          <span class="home-step-num">01</span><span class="home-step-icon" aria-hidden="true">🧭</span>
          <h3>취향 고르기</h3><p>산과 바다, 도보와 자전거처럼 둘 중 끌리는 쪽을 12번 골라요.</p>
        </li>
        <li class="home-reveal">
          <span class="home-step-num">02</span><span class="home-step-icon" aria-hidden="true">⚔️</span>
          <h3>여행지 대결</h3><p>AI가 취향에 맞춰 고른 관광지 16곳·32곳이 1:1로 맞붙어요.</p>
        </li>
        <li class="home-reveal">
          <span class="home-step-num">03</span><span class="home-step-icon" aria-hidden="true">🗺️</span>
          <h3>리포트와 코스</h3><p>우승지와 취향 리포트, 일차별 동선까지 한 번에 받아 저장해요.</p>
        </li>
      </ol>
      <div class="text-center"><RouterLink class="home-btn-dark" to="/worldcup?start=1">지금 해 보기 <span aria-hidden="true">→</span></RouterLink></div>
    </section>

    <!-- 3. 다른 기능 -->
    <section class="container home-section" aria-labelledby="features-title">
      <span class="home-eyebrow">MORE</span>
      <h2 id="features-title">여행 준비는 여기서 이어서</h2>
      <div class="home-features">
        <RouterLink v-for="[to, title, desc, icon] in FEATURES" :key="to" class="home-feature home-reveal" :to="to">
          <span class="home-feature-icon" aria-hidden="true">{{ icon }}</span>
          <strong>{{ title }}</strong>
          <span>{{ desc }}</span>
          <span class="home-feature-go" aria-hidden="true">→</span>
        </RouterLink>
      </div>
    </section>

    <!-- 4. 게시판 최신글 -->
    <section class="container home-section home-boards home-boards-3">
      <div v-for="[type, title] in BOARD_BLOCKS" :key="type" class="home-board home-reveal">
        <div class="home-board-head"><h2>{{ title }}</h2><RouterLink :to="`/board/${type}`">더보기 →</RouterLink></div>
        <ul>
          <li v-for="a in latest[type]" :key="a.articleNo">
            <RouterLink :to="`/board/${type}/${a.articleNo}`"><span v-if="a.secret" aria-label="비밀글">🔒 </span>{{ a.subject }}</RouterLink>
            <span>{{ toDate(a.registerTime) }}</span>
          </li>
          <li v-if="latest[type].length === 0" class="home-board-empty">아직 등록된 글이 없어요.</li>
        </ul>
      </div>
    </section>
  </main>
</template>
