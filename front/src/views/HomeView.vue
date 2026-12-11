<script setup>
import { onMounted, ref } from "vue";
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
import StatusBadge from "@/components/StatusBadge.vue";
import AnimatedScales from "@/components/AnimatedScales.vue";
const auth = useAuthStore();
const cases = ref([]),
  active = ref(null),
  loading = ref(true),
  error = ref(""),
  myError = ref("");
async function load() {
  loading.value = true;
  error.value = "";
  try {
    cases.value = await getPublicPreview(3);
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
async function loadMine() {
  if (!auth.loggedIn) return;
  myError.value = "";
  try {
    const mine = await getMyCases();
    active.value = mine.find((c) => c.status !== "SENTENCED") || null;
  } catch (e) {
    myError.value = e.message;
  }
}
onMounted(() => {
  load();
  loadMine();
});
const steps = [
  {
    icon: "document",
    title: "사건 접수",
    description: "상황을 간단히 적고 상대방을 초대하세요.",
  },
  {
    icon: "chat",
    title: "개별 변호사 상담",
    description: "나의 AI 변호사와 입장을 정리합니다.",
  },
  {
    icon: "scale",
    title: "변론과 AI 판결",
    description: "양측의 변론을 듣고 AI 판결을 확인하세요.",
  },
];
</script>
<template>
  <div>
    <section class="court-hero" aria-labelledby="hero-title">
      <div class="hero-backdrop" />
      <div class="container hero-inner">
        <div class="hero-copy enter">
          <h1 id="hero-title">
            <span>AI가 여는 법정,</span><br /><em>근거로 내리는 판결.</em>
          </h1>
          <div class="row hero-actions">
            <AppButton
              to="/cases/new"
              variant="light"
              size="lg"
              class="metal-button"
              trailing="arrow"
              >재판 열기</AppButton
            >
            <AppButton to="/enter" variant="on-dark" size="lg"
              >내 재판 입장</AppButton
            >
          </div>
        </div>
        <div class="hero-object enter" style="--i: 2">
          <AnimatedScales />
        </div>
      </div>
      <div class="hero-bottom container">
        <a href="#public-cases"
          >공개 재판 둘러보기<AppIcon name="down" :size="14"
        /></a>
      </div>
    </section>
    <div v-if="auth.loggedIn" class="container resume-area">
      <RouterLink
        v-if="active"
        :to="caseDestination(active, true)"
        class="resume-card"
        ><span class="resume-icon"
          ><AppIcon name="briefcase" :size="23"
        /></span>
        <div class="resume-content">
          <span class="resume-label"
            >{{ auth.member?.nickname }}님의 진행 중인 재판</span
          >
          <h2>{{ active.title }}</h2>
        </div>
        <StatusBadge :status="active.status" /><span class="resume-action"
          >{{ caseAction(active) }}<AppIcon name="arrow" :size="18" /></span
      ></RouterLink>
      <div v-else-if="myError" class="resume-error">
        <p>내 사건을 불러오지 못했습니다.</p>
        <button class="text-link" @click="loadMine">다시 시도</button>
      </div>
    </div>
    <section id="public-cases" class="container section-pad">
      <SectionHeading title="진행 중인 공개 재판" to="/cases" /><AsyncState
        :loading="loading"
        :error="error"
        :empty="!cases.length"
        title="다음 공개 재판을 준비하고 있습니다"
        description="공개된 재판이 시작되면 이곳에서 방청할 수 있습니다."
        retry
        @retry="load"
        ><div class="grid grid-3">
          <CaseCard v-for="c in cases" :key="c.caseId" :c="c" /></div
      ></AsyncState>
    </section>
    <section id="how-it-works" class="how-section">
      <div class="container">
        <div class="how-heading">
          <h2>재판 이용 안내</h2>
          <p>사건 접수부터 판결까지.</p>
        </div>
        <div class="how-steps">
          <article v-for="(s, i) in steps" :key="s.title">
            <div class="step-top">
              <span>0{{ i + 1 }}</span
              ><AppIcon :name="s.icon" :size="24" />
            </div>
            <h3>{{ s.title }}</h3>
            <p>{{ s.description }}</p>
          </article>
        </div>
      </div>
    </section>
  </div>
</template>
<style scoped>
.court-hero {
  position: relative;
  isolation: isolate;
  color: #fff;
  overflow: hidden;
  background: #242824;
}
.hero-backdrop {
  position: absolute;
  inset: 0;
  z-index: -2;
  background: url("/images/courtroom-hero.png") center 42% / cover;
}
.hero-backdrop::after {
  content: "";
  position: absolute;
  inset: 0;
  background:
    linear-gradient(90deg, #101b17c4, #101b1760 60%, #101b1770),
    linear-gradient(0deg, #101b1780, transparent 65%);
}
.hero-inner {
  position: relative;
  display: grid;
  grid-template-columns: 1fr 1.1fr;
  align-items: center;
  min-height: min(820px, 90svh);
  padding-top: 80px;
  gap: 0;
}
.hero-copy {
  position: relative;
  z-index: 2;
  padding-block: 50px;
}
.hero-copy h1 {
  font-size: clamp(2.3rem, 3.5vw, 3.1rem);
  font-weight: 500;
  line-height: 1.5;
  letter-spacing: -0.055em;
  margin-bottom: 36px;
}

.hero-copy h1 span {
  color: #e7e8e4;
  background: linear-gradient(165deg, #fff 8%, #d2d6d5 55%, #f4f4ed 85%);
  -webkit-background-clip: text;
  background-clip: text;
  -webkit-text-fill-color: transparent;
}
.hero-copy h1 em {
  font-style: normal;
  color: #d8c29e;
  background: linear-gradient(125deg, #f1e5c9, #c9af79 52%, #e9d7b1);
  -webkit-background-clip: text;
  background-clip: text;
  -webkit-text-fill-color: transparent;
}
.hero-actions {
  gap: 12px;
}
.hero-actions .metal-button {
  color: #293332;
  border: 1px solid #e9ede9b0;
  border-radius: 5px;
  background:
    repeating-linear-gradient(
      0deg,
      #ffffff08 0,
      #ffffff08 1px,
      #52615e07 1px,
      #52615e07 3px
    ),
    linear-gradient(160deg, #f5f6f3 0%, #c8d0cd 40%, #e6e9e5 52%, #afb9b5 100%);
  box-shadow:
    inset 0 1px 0 #fff,
    inset 0 -1px 0 #75827b80,
    0 5px 18px #0002;
  font-weight: 600;
}
.hero-actions .metal-button:hover {
  color: #15201d;
  filter: brightness(1.06);
  border-color: #fff;
}

.hero-object {
  position: relative;
  width: min(50vw, 650px);
  max-width: 100%;
  justify-self: end;
}
.hero-bottom {
  display: flex;
  justify-content: center;
  padding: 0 0 25px;
  color: #ffffffb0;
  font-size: 0.73rem;
}
.hero-bottom a {
  display: flex;
  align-items: center;
  gap: 10px;
}
.resume-area {
  padding-top: 28px;
}
.resume-card {
  display: flex;
  align-items: center;
  gap: 22px;
  padding: 22px 28px;
  border: 1px solid #d8dfce;
  border-radius: 9px;
  background: #edf1e5;
  transition: background 0.2s;
}
.resume-card:hover {
  background: #e7eddd;
}
.resume-icon {
  display: grid;
  place-items: center;
  width: 44px;
  height: 44px;
  background: #fff9;
  color: var(--brown);
  border-radius: 50%;
}
.resume-content {
  flex: 1;
}
.resume-label {
  font-size: 0.7rem;
  color: #76816b;
}
.resume-card h2 {
  font-family: var(--serif);
  font-size: 1rem;
  margin-top: 3px;
}
.resume-action {
  display: flex;
  align-items: center;
  gap: 10px;
  font-size: 0.8rem;
  font-weight: 550;
  color: var(--brown);
}
.resume-error {
  display: flex;
  justify-content: space-between;
  padding: 18px;
  background: var(--paper-2);
  font-size: 0.8rem;
}
.resume-error button {
  border: 0;
  background: none;
}
.how-section {
  background: #eff1e9;
  border-block: 1px solid var(--line);
  padding: 65px 0;
}
.how-section > .container {
  display: grid;
  grid-template-columns: 0.9fr 1.8fr;
  gap: 65px;
  align-items: center;
}
.how-heading h2 {
  font-family: var(--serif);
  font-size: 1.65rem;
  line-height: 1.65;
  font-weight: 550;
}
.how-heading > p:last-child {
  font-size: 0.8rem;
  color: var(--muted);
  margin-top: 18px;
  line-height: 1.9;
}
.how-steps {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 24px;
}
.how-steps article {
  padding-left: 22px;
  border-left: 1px solid #d9dece;
}
.step-top {
  display: flex;
  align-items: center;
  justify-content: space-between;
  color: #798a70;
  margin-bottom: 28px;
}
.step-top > span {
  font-family: var(--serif);
  font-size: 1.55rem;
  font-weight: 400;
  color: #adb79f;
}
.how-steps h3 {
  font-size: 0.95rem;
}
.how-steps p {
  font-size: 0.78rem;
  color: var(--muted);
  line-height: 1.9;
  margin-top: 9px;
}
@media (max-width: 900px) {
  .hero-inner {
    min-height: 650px;
  }
  .hero-copy h1 {
    font-size: 2.6rem;
  }
  .hero-actions .btn {
    padding-inline: 18px;
    font-size: 0.84rem;
  }
  .how-section > .container {
    grid-template-columns: 1fr;
    gap: 30px;
  }
  .resume-card {
    gap: 16px;
    padding: 20px;
  }
}
@media (max-width: 640px) {
  .hero-inner {
    min-height: auto;
    display: flex;
    flex-direction: column-reverse;
    padding-top: 112px;
    gap: 0;
    align-items: center;
  }
  .hero-object {
    width: min(390px, 100%);
    max-width: 100%;
    align-self: center;
  }
  .hero-copy {
    padding: 8px 0 40px;
    text-align: center;
    width: 100%;
  }
  .hero-copy h1 {
    font-size: 2.1rem;
    margin-bottom: 24px;
  }
  .hero-actions {
    justify-content: center;
    gap: 10px;
  }
  .hero-actions .btn {
    min-height: 48px;
    padding-inline: 20px;
    font-size: 0.84rem;
  }
  .hero-bottom {
    padding-bottom: 24px;
    font-size: 0.67rem;
  }
  .hero-backdrop {
    background-position: center 0;
  }
  .hero-backdrop::after {
    background: linear-gradient(0deg, #101b17eb, #101b1760 65%, #101b1760);
  }
  .resume-card {
    flex-wrap: wrap;
    gap: 12px;
    padding: 18px;
  }
  .resume-content {
    width: calc(100% - 60px);
    flex: auto;
  }
  .resume-card > .badge {
    margin-left: 56px;
  }
  .resume-action {
    margin-left: auto;
    font-size: 0.72rem;
  }
  .how-section {
    padding: 40px 0;
  }
  .how-heading h2 {
    font-size: 1.4rem;
  }
  .how-steps {
    grid-template-columns: 1fr;
    gap: 25px;
  }
  .how-steps article {
    position: relative;
    padding: 0 0 22px 52px;
    border: 0;
    border-bottom: 1px solid #d9dece;
  }
  .step-top {
    margin: 0;
  }
  .step-top > span {
    position: absolute;
    left: 0;
    top: -4px;
    font-size: 1.35rem;
  }
  .step-top > svg {
    display: none;
  }
}
</style>
