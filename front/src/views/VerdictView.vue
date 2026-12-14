<script setup>
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import VerdictReveal from "@/components/court/VerdictReveal.vue";
import AppDialog from "@/components/ui/AppDialog.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import { computed, onMounted, ref } from "vue";
import { useRoute } from "vue-router";
import http from "@/api/http";
import { useAuthStore } from "@/stores/auth";
import LawList from "@/components/LawList.vue";
import { useCasesStore } from "@/stores/cases";
import { downloadVerdictCard, shareVerdictLink } from "@/utils/shareCard";
const cases = useCasesStore();
import JuryBar from "@/components/JuryBar.vue";
import CommentSection from "@/components/CommentSection.vue";
import { formatDate, rulingLabel } from "@/utils/format";

const route = useRoute();
const auth = useAuthStore();
const id = route.params.id;
const data = ref(null);
const mySide = ref(null);
const tab = ref(0);
const revealed = ref(false); // 선고 장면이 끝나기 전에는 옆에서 결론을 먼저 보여주지 않습니다
const error = ref("");
const appealReason = ref("");
const appealMsg = ref("");
const loading = ref(true),
  busy = ref(false),
  confirmOpen = ref(false);

const verdicts = computed(() =>
  [...(data.value?.verdicts || [])].sort((a, b) => b.instance - a.instance),
);
const v = computed(() => verdicts.value[tab.value]);
const c = computed(() => data.value?.case);
const first = computed(() =>
  data.value?.verdicts?.find((x) => x.instance === 1),
);
const canAppeal = computed(
  () =>
    mySide.value &&
    first.value &&
    !data.value.appeal &&
    c.value.status === "SENTENCED" &&
    first.value.ruling !== "SETTLE" &&
    first.value.ruling !== mySide.value,
);
const safeUrl = (value) => {
  try {
    const url = new URL(value);
    return ["https:", "http:"].includes(url.protocol) ? url.href : null;
  } catch {
    return null;
  }
};

async function load() {
  error.value = "";
  try {
    data.value = await http.get(`/cases/${id}/verdict`);
    if (auth.loggedIn) mySide.value = (await cases.fetchCase(id)).mySide;
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
const readJudgment = () =>
  document.getElementById("judgment")?.scrollIntoView({ block: "start" });
async function appeal() {
  if (busy.value || !appealReason.value.trim()) return;
  busy.value = true;
  error.value = "";
  try {
    await http.post(`/cases/${id}/appeal`, { reason: appealReason.value });
    appealMsg.value = "항소가 접수되었습니다. 배심원 투표가 다시 열립니다.";
    await load();
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
    confirmOpen.value = false;
  }
}
const shareMsg = ref("");
const shareUrl = () => `${location.origin}/cases/${id}/verdict`;
async function shareLink() {
  try {
    const r = await shareVerdictLink({
      title: `탕탕 판결 · ${c.value.title}`,
      text: rulingLabel(v.value.ruling),
      url: shareUrl(),
    });
    shareMsg.value =
      r === "copied"
        ? "공유 링크를 복사했습니다."
        : r === "shared"
          ? "공유했습니다."
          : "";
  } catch {
    shareMsg.value = `공유 링크: ${shareUrl()}`;
  }
}
async function saveCard() {
  try {
    await downloadVerdictCard(
      {
        caseNo: c.value.caseNo,
        category: c.value.category,
        title: c.value.title,
        instance: v.value.instance,
        aiRuling: rulingLabel(v.value.ruling),
        juryRuling: rulingLabel(v.value.jury?.result),
        matched: v.value.isMatched,
        penalty: v.value.penalty,
        url: shareUrl().replace(/^https?:\/\//, ""),
      },
      `탕탕-판결-${id}.png`,
    );
    shareMsg.value = "판결문 카드를 저장했습니다.";
  } catch {
    shareMsg.value = "카드를 저장하지 못했습니다. 다시 시도해주세요.";
  }
}
onMounted(load);
</script>

<template>
  <PageLayout
    ><AsyncState
      :loading="loading"
      :error="!data ? error : ''"
      :empty="!v"
      title="아직 판결이 선고되지 않았습니다"
      description="재판 화면에서 현재 진행 상태를 확인할 수 있습니다."
      retry
      @retry="load"
      ><template #action
        ><AppButton :to="`/cases/${id}`" variant="secondary"
          >재판으로 돌아가기</AppButton
        ></template
      ><template v-if="v">
        <PageHeading
          :title="c.title"
          :description="`${c.caseNo} · ${c.category}`"
          ><AppButton
            :to="{ path: `/cases/${id}`, query: { stay: '1' } }"
            variant="secondary"
            icon="document"
            >재판 기록</AppButton
          ><AppButton
            v-if="c.type === 'PUBLIC'"
            variant="secondary"
            @click="shareLink"
            >공유 링크</AppButton
          ><AppButton variant="metal" @click="saveCard"
            >판결문 카드 저장</AppButton
          ></PageHeading
        >
        <p v-if="shareMsg" class="info-box" role="status">{{ shareMsg }}</p>
        <div v-if="verdicts.length > 1" class="tabs">
          <button
            v-for="(item, i) in verdicts"
            :key="item.instance"
            :class="{ active: tab === i }"
            :aria-pressed="tab === i"
            @click="tab = i"
          >
            {{ item.instance }}심 판결
          </button>
        </div>
        <VerdictReveal
          :verdict="v"
          @read="readJudgment"
          @revealed="revealed = true"
        />
        <div class="verdict-layout">
          <article id="judgment" v-reveal class="judgment-document">
            <header class="judgment-heading">
              <h2>판결문</h2>
              <span
                >{{ formatDate(v.createdAt, true) }} · {{ v.instance }}심</span
              >
            </header>
            <dl class="judgment-meta">
              <div>
                <dt>사건</dt>
                <dd>{{ c.caseNo }}</dd>
              </div>
              <div>
                <dt>제목</dt>
                <dd>{{ c.title }}</dd>
              </div>
            </dl>
            <section class="judgment-section">
              <h3>주문</h3>
              <p class="judgment-order pre">{{ v.orderText }}</p>
            </section>
            <section class="judgment-section">
              <h3>판단 이유</h3>
              <ol class="judgment-reasons">
                <li v-for="(reason, i) in v.reasons" :key="i">
                  <h4>{{ reason.issue }}</h4>
                  <p class="pre">{{ reason.judgment }}</p>
                </li>
              </ol>
            </section>
            <section v-if="v.penalty" class="judgment-section">
              <h3>권고사항</h3>
              <p class="pre">{{ v.penalty }}</p>
            </section>
            <section v-if="v.citedPrecedents?.length" class="judgment-section">
              <h3>참고한 서비스 사례</h3>
              <p class="small muted">탕탕 내 모의재판 기록입니다.</p>
              <div class="row cited-records">
                <span
                  v-for="record in v.citedPrecedents"
                  :key="record"
                  class="badge outline"
                  >{{ record }}</span
                >
              </div>
            </section>
            <section v-if="v.citedLaws?.length" class="judgment-section">
              <h3>근거 법령</h3>
              <p class="small muted">
                판결 이유에 인용하고 검색 결과로 확인한 국가법령정보센터
                조문입니다.
              </p>
              <LawList
                :laws="v.citedLaws.map((l) => ({ ...l, content: l.excerpt }))"
              />
            </section>
            <section v-if="v.publicStats?.length" class="judgment-section">
              <h3>제공된 참고 자료</h3>
              <ul class="source-list">
                <li v-for="(source, i) in v.publicStats" :key="i">
                  <a
                    v-if="safeUrl(source.url)"
                    :href="safeUrl(source.url)"
                    target="_blank"
                    rel="noopener noreferrer"
                    >{{ source.title }}
                    <AppIcon name="external" :size="12" /></a
                  ><span v-else>{{ source.title }}</span
                  ><small>{{ source.org }} {{ source.period }}</small>
                </li>
              </ul>
            </section>
            <footer class="judgment-footnote">
              이 문서는 AI 모의재판의 결과이며 법적 효력이 없습니다.
            </footer>
          </article>
          <aside class="verdict-aside">
            <section
              v-reveal="1"
              :class="['verdict-summary', { hushed: !revealed }]"
            >
              <p class="eyebrow">JUDGMENT</p>
              <p class="small">AI 판사의 판단</p>
              <h2>{{ rulingLabel(v.ruling) }}</h2>
              <span class="summary-divider" />
              <p class="small">배심원의 판단</p>
              <strong>{{
                rulingLabel(v.jury?.result) || "의견 없음"
              }}</strong><JuryBar
                :p="v.jury?.P || 0"
                :d="v.jury?.D || 0"
                :s="v.jury?.SETTLE || 0"
              />
              <p class="verdict-comparison">
                {{
                  v.isMatched
                    ? "AI 판사와 배심원이 같은 결론을 냈습니다."
                    : "AI 판사와 배심원의 결론을 함께 살펴보세요."
                }}
              </p>
            </section>
            <section v-reveal="2" class="card related-records">
              <h3>다른 사건도 살펴보세요</h3>
              <p>
                비슷한 상황에 관한 서비스 내 판결 기록을 찾아볼 수 있습니다.
              </p>
              <AppButton
                :to="{ path: '/precedents', query: { q: c.title } }"
                variant="secondary"
                size="sm"
                class="block"
                trailing="arrow"
                >관련 기록 찾기</AppButton
              >
            </section>
          </aside>
        </div>
        <p v-if="error" class="error section" role="alert">{{ error }}</p>
        <section v-if="data.appeal" class="card section appeal-panel">
          <span class="badge outline">항소 접수</span>
          <h3>항소 사유</h3>
          <p class="pre">{{ data.appeal.reason }}</p>
          <AppButton
            :to="{ path: `/cases/${id}`, query: { stay: '1' } }"
            variant="secondary"
            size="sm"
            >진행 상황 확인</AppButton
          >
        </section>
        <section v-if="canAppeal" class="card section appeal-panel">
          <div>
            <h3>판단에 이의가 있나요?</h3>
            <p class="muted small">
              판결에 패소한 당사자는 한 차례 항소할 수 있습니다. 다시 살펴볼
              부분을 구체적으로 적어주세요.
            </p>
          </div>
          <label class="field"
            ><span>항소 사유</span
            ><textarea
              v-model="appealReason"
              class="textarea"
              rows="3"
              maxlength="300"
              placeholder="어떤 내용이 다시 검토되어야 하나요?"
            /></label
          ><AppButton
            :disabled="!appealReason.trim() || busy"
            @click="confirmOpen = true"
            >항소장 제출</AppButton
          >
        </section>
        <p v-if="appealMsg" class="info-box section" role="status">
          {{ appealMsg }}
        </p>
        <section class="card section">
          <CommentSection
            target-type="CASE"
            :target-id="id"
            title="판결에 대한 이야기"
          />
        </section>
        <AppDialog
          v-model="confirmOpen"
          title="항소장을 제출할까요?"
          confirm-label="항소장 제출"
          :busy="busy"
          @confirm="appeal"
          ><p>
            항소는 사건당 한 차례 가능합니다. 접수되면 배심원 투표가 다시 열리고
            2심 판단을 받습니다.
          </p></AppDialog
        >
      </template></AsyncState
    ></PageLayout
  >
</template>
<style scoped>
.verdict-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 300px;
  gap: 30px;
  align-items: start;
}
.judgment-document {
  background: #fff;
  border: 1px solid var(--line);
  border-top: 3px solid var(--metal-line);
  border-radius: 3px;
  padding: 40px 44px;
}
.judgment-heading {
  text-align: center;
}
.judgment-heading h2 {
  font-size: 1.8rem;
  letter-spacing: -0.03em;
  font-family: var(--serif);
  font-weight: 700;
  margin: 0 0 12px;
}
.judgment-heading > span {
  font-size: 0.9rem;
  color: var(--muted);
}
.judgment-meta {
  border-block: 1px solid var(--line);
  padding: 20px 0;
  margin: 30px 0;
}
.judgment-meta > div {
  display: grid;
  grid-template-columns: 55px 1fr;
  gap: 18px;
  font-size: 1rem;
  margin: 5px 0;
}
.judgment-meta dt {
  color: var(--muted);
  font-weight: 600;
}
.judgment-meta dd {
  margin: 0;
}
.judgment-section {
  margin-top: 32px;
}
.judgment-section h3 {
  font-family: var(--serif);
  font-size: 1.2rem;
  font-weight: 700;
  letter-spacing: 0.1em;
  margin-bottom: 15px;
}
.judgment-section p {
  font-size: 1rem;
  line-height: 1.95;
  color: var(--ink-2);
}
.judgment-order {
  background: var(--metal-surface);
  padding: 22px;
  border-left: 2px solid var(--metal-line);
  color: var(--green) !important;
}
.judgment-reasons {
  padding-left: 19px;
  display: grid;
  gap: 24px;
}
.judgment-reasons li::marker {
  font-size: 0.8rem;
  color: var(--muted);
}
.judgment-reasons h4 {
  font-size: 1.05rem;
  font-weight: 650;
  margin-bottom: 9px;
}
.judgment-footnote {
  font-size: 0.7rem;
  color: var(--muted);
  margin-top: 38px;
  padding-top: 22px;
  border-top: 1px solid var(--line);
}
.cited-records {
  margin-top: 12px;
}
.source-list {
  padding: 0;
  list-style: none;
  display: grid;
  gap: 12px;
  font-size: 0.8rem;
}
.source-list a {
  color: var(--green);
  display: inline-flex;
  align-items: center;
  gap: 4px;
}
.source-list small {
  display: block;
  color: var(--muted);
  margin-top: 4px;
}
.verdict-summary {
  background: var(--metal-dark);
  color: #f2f3e9;
  border-radius: 6px;
  padding: 30px 25px;
  text-align: center;
}
.verdict-summary > .eyebrow {
  color: #bac8ad;
  font-size: 0.62rem;
  margin-bottom: 24px;
}
.verdict-summary.hushed > :not(.eyebrow) {
  visibility: hidden;
}
.verdict-summary .small {
  color: #c2ceb6;
  font-size: 0.74rem;
}
.verdict-summary h2 {
  font-family: var(--serif);
  font-size: 1.8rem;
  margin: 10px 0 27px;
  font-weight: 550;
}
.summary-divider {
  display: block;
  border-top: 1px solid #ffffff26;
  margin-bottom: 25px;
}
.verdict-summary > strong {
  display: block;
  font-family: var(--serif);
  font-size: 1.12rem;
  margin: 10px 0 22px;
}
.verdict-summary :deep(.muted) {
  color: #d0d7c4;
}
.verdict-summary :deep(.legend) {
  color: #d0d7c4;
  font-size: 0.7rem;
  justify-content: center;
  gap: 8px;
}
.verdict-comparison {
  font-size: 0.71rem;
  color: #cad3bf;
  margin-top: 23px;
  line-height: 1.8;
}
.related-records {
  margin-top: 20px;
}
.related-records h3 {
  font-size: 0.88rem;
}
.related-records p {
  font-size: 0.76rem;
  color: var(--muted);
  margin: 13px 0 20px;
}
.appeal-panel {
  display: grid;
  gap: 18px;
}
.appeal-panel h3 {
  font-size: 1.1rem;
  font-family: var(--serif);
}
.appeal-panel .btn {
  justify-self: start;
}
.appeal-panel > div > p {
  margin-top: 9px;
}
@media (max-width: 900px) {
  .verdict-layout {
    grid-template-columns: 1fr;
  }
  .verdict-aside {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 20px;
  }
  .related-records {
    margin-top: 0;
    align-self: start;
  }
}
@media (max-width: 600px) {
  .judgment-document {
    padding: 30px 22px;
  }
  .verdict-aside {
    grid-template-columns: 1fr;
  }
  .verdict-summary {
    padding: 27px;
  }
  .judgment-order {
    padding: 18px;
  }
}
</style>
