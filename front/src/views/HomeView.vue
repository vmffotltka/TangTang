<script setup>
import { onBeforeUnmount, onMounted, ref } from "vue";
import { useAuthStore } from "@/stores/auth";
import {
  getPublicPreview,
  getMyCases,
  caseDestination,
  caseAction,
} from "@/api/cases";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import SectionHeading from "@/components/ui/SectionHeading.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import CaseCard from "@/components/CaseCard.vue";
import CourtCharacter from "@/components/court/CourtCharacter.vue";
import HeroCourt from "@/components/court/HeroCourt.vue";
const auth = useAuthStore();
const cases = ref([]),
  active = ref(null),
  loading = ref(true),
  error = ref(""),
  myError = ref("");
let refreshing = false,
  timer;
async function load(background = false) {
  if (refreshing) return;
  refreshing = true;
  if (!background) {
    loading.value = true;
    error.value = "";
  }
  try {
    cases.value = await getPublicPreview(3);
    error.value = "";
  } catch (e) {
    if (!background) error.value = e.message;
  } finally {
    refreshing = false;
    loading.value = false;
  }
}
async function loadMine() {
  if (!auth.loggedIn) return;
  myError.value = "";
  try {
    const mine = await getMyCases();
    active.value =
      mine.find((c) => !["SENTENCED", "CLOSED"].includes(c.status)) || null;
  } catch (e) {
    myError.value = e.message;
  }
}
function refreshPreview() {
  if (!document.hidden) load(true);
}
onMounted(() => {
  load();
  loadMine();
  timer = setInterval(refreshPreview, 10000);
  document.addEventListener("visibilitychange", refreshPreview);
});
onBeforeUnmount(() => {
  clearInterval(timer);
  document.removeEventListener("visibilitychange", refreshPreview);
});
const steps = [
  {
    role: "P",
    title: "사연을 적고",
    description: "상대에게 초대 링크를 보내요",
  },
  {
    role: "D",
    title: "변호사와 준비하면",
    description: "AI 변호사가 내 편에서 정리해요",
  },
  {
    role: "J",
    title: "탕탕, 판결!",
    description: "변론을 보고 결과를 확인해요",
  },
];
</script>
<template>
  <div>
    <section class="court-hero" aria-labelledby="hero-title">
      <div class="backdrop" aria-hidden="true" />
      <div class="container hero-copy">
        <h1 id="hero-title" class="enter"><em>법대로</em> 하자, 법대로!</h1>
        <p class="enter" style="--i: 1">
          AI 변호사가 대신 싸우고, AI 판사가 판결합니다.
        </p>
        <div class="hero-actions enter" style="--i: 2">
          <AppButton to="/cases/new" variant="gold" size="lg" trailing="arrow"
            >재판 열기</AppButton
          ><AppButton to="/consultations/new" variant="on-dark" size="lg"
            >AI 변호사 상담</AppButton
          >
        </div>
      </div>
      <HeroCourt class="container" />
    </section>

    <div v-if="auth.loggedIn && (active || myError)" class="container resume">
      <RouterLink
        v-if="active"
        :to="caseDestination(active, true)"
        class="resume-card"
      >
        <div>
          <small>{{
            active.type === "CONSULT"
              ? "진행 중인 내 상담"
              : "진행 중인 내 재판"
          }}</small>
          <b>{{ active.title }}</b>
        </div>
        <span>{{ caseAction(active) }}<AppIcon name="arrow" :size="20" /></span>
      </RouterLink>
      <p v-else>
        내 사건을 불러오지 못했습니다.
        <button class="text-link" @click="loadMine">다시 시도</button>
      </p>
    </div>

    <section id="public-cases" class="container section-pad">
      <SectionHeading title="최근 공개 재판" to="/cases" /><AsyncState
        :loading="loading"
        :error="error"
        :empty="!cases.length"
        title="아직 공개된 재판이 없습니다"
        retry
        @retry="load()"
        ><div class="grid grid-3">
          <div
            v-for="(c, i) in cases"
            :key="c.caseId"
            v-reveal="i"
            class="motion-card-slot"
          >
            <CaseCard :c="c" />
          </div></div
      ></AsyncState>
    </section>

    <section id="how-it-works" class="container how">
      <h2 class="sr-only">이용 방법</h2>
      <ol>
        <li v-for="(s, i) in steps" :key="s.role" v-reveal="i">
          <span class="portrait"><CourtCharacter :role="s.role" /></span>
          <div>
            <h3>{{ s.title }}</h3>
            <p>{{ s.description }}</p>
          </div>
        </li>
      </ol>
    </section>
  </div>
</template>
<style scoped>
.court-hero {
  position: relative;
  isolation: isolate;
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  min-height: clamp(620px, 94svh, 860px);
  padding-top: clamp(104px, 15svh, 140px);
  overflow: hidden;
  color: #fff;
  background: #14291f;
}
/* 팀원이 만든 법정 사진 위에 초록 막을 덮어 글씨 · 인물이 먼저 보이게 */
.backdrop {
  position: absolute;
  inset: 0;
  z-index: -1;
  background:
    linear-gradient(#112a20f0, #17362ad0 34%, #17362a8c 62%, #0f231ae6),
    url("/images/courtroom-hero.webp") center 46% / cover;
}
.hero-copy {
  text-align: center;
}
/* 버튼 아래 남는 높이를 법정 장면이 차지 - 좁은 화면에서 저울이 그 빈 벽에 걸림 */
.court-hero > .hero-court {
  flex: 1;
}
.hero-copy h1 {
  font-size: clamp(2.2rem, 5vw, 4rem);
  font-weight: 900;
  letter-spacing: -0.055em;
  line-height: 1.2;
}
.hero-copy em {
  font-style: normal;
  color: #ecd6ac;
}
.hero-copy p {
  margin-top: 12px;
  font-size: clamp(1rem, 1.6vw, 1.22rem);
  color: #dbe7e0;
}
.hero-actions {
  display: flex;
  justify-content: center;
  flex-wrap: wrap;
  gap: 12px;
  margin-top: 26px;
}
.resume {
  padding-top: 32px;
}
.resume-card {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 20px;
  padding: 20px 26px;
  border-radius: var(--radius);
  background: #ecd6ac;
  color: #1b3328;
}
.resume-card small {
  display: block;
  font-size: 0.88rem;
  font-weight: 600;
}
.resume-card b {
  font-size: 1.2rem;
}
.resume-card > span {
  display: flex;
  align-items: center;
  gap: 8px;
  font-weight: 700;
  white-space: nowrap;
}
.resume-card svg {
  transition: translate 0.2s;
}
.resume-card:hover svg {
  translate: 4px;
}
.how {
  padding-bottom: 84px;
}
.how ol {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 22px;
  margin: 0;
  padding: 0;
  list-style: none;
}
.how li {
  display: flex;
  align-items: center;
  gap: 18px;
}
.portrait {
  flex: none;
  width: 92px;
  height: 92px;
  padding: 12px 8px 0;
  border-radius: 50%;
  background: var(--tint);
  overflow: hidden;
}
.how h3 {
  font-size: 1.25rem;
  font-weight: 800;
}
.how p {
  color: var(--ink-2);
}
@media (max-width: 900px) {
  .how ol {
    grid-template-columns: 1fr;
  }
}
@media (max-width: 800px) {
  .court-hero {
    min-height: min(94svh, 780px);
    padding-top: 92px;
  }
  .hero-copy h1 em {
    display: inline-block;
  }
  .hero-actions .btn {
    padding-inline: 20px;
  }
  .resume-card {
    padding: 18px 20px;
  }
}
</style>
