<script setup>
import { computed, nextTick, onBeforeUnmount, onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import http from "@/api/http";
import { postStream } from "@/api/sse";
import { SIDE } from "@/utils/format";
import LegalReferences from "@/components/LegalReferences.vue";
import PageLayout from "@/layouts/PageLayout.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import CaseNavigation from "@/components/CaseNavigation.vue";
import CounselBasis from "@/components/CounselBasis.vue";
import AccessReceipt from "@/components/AccessReceipt.vue";
import CaseLifecycleControls from "@/components/CaseLifecycleControls.vue";
const router = useRouter(),
  id = useRoute().params.id;
const data = ref(null),
  messages = ref([]),
  checklist = ref([]),
  input = ref("");
const loading = ref(true),
  streaming = ref(false),
  drafting = ref(false),
  error = ref(""),
  box = ref(null);
let controller = null;
const lawQuery = computed(() =>
  [
    data.value?.case?.title,
    data.value?.case?.summary,
    ...checklist.value.filter((s) => s.content).map((s) => s.content),
  ]
    .filter(Boolean)
    .join(" ")
    .slice(0, 300),
);
const filled = computed(() => checklist.value.filter((c) => c.content).length);
const standalone = computed(() => data.value?.case.type === "CONSULT");
async function changed(status) {
  if (status === "CLOSED") {
    controller?.abort();
    await load();
  }
}
const open = computed(
  () =>
    data.value &&
    ["FILED", "CONSULTING"].includes(data.value.case.status) &&
    !data.value.confirmed,
);
async function load() {
  loading.value = true;
  error.value = "";
  try {
    data.value = await http.get(`/cases/${id}/consult`);
    messages.value = data.value.messages.map((m) => ({
      role: m.role,
      content: m.content,
    }));
    checklist.value = data.value.checklist;
    scroll();
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
function scroll() {
  nextTick(() => {
    if (box.value) box.value.scrollTop = box.value.scrollHeight;
  });
}
function handleEnter(event) {
  if (event.isComposing || event.keyCode === 229) return;
  event.preventDefault();
  send();
}
async function send() {
  const text = input.value.trim();
  if (!text || streaming.value || !open.value) return;
  input.value = "";
  error.value = "";
  messages.value.push(
    { role: "USER", content: text },
    { role: "AI", content: "", typing: true },
  );
  const live = messages.value[messages.value.length - 1];
  streaming.value = true;
  controller = new AbortController();
  scroll();
  let completed = false;
  try {
    await postStream(
      `/cases/${id}/consult`,
      { message: text },
      {
        signal: controller.signal,
        onEvent(event, payload) {
          if (event === "token") {
            live.content += payload;
            scroll();
          }
          if (event === "done") {
            completed = true;
            try {
              checklist.value =
                JSON.parse(payload).checklist || checklist.value;
            } catch {}
          }
          if (event === "error")
            throw new Error(payload || "답변을 완료하지 못했습니다.");
        },
      },
    );
    if (!completed) {
      live.incomplete = true;
      error.value =
        "답변 연결이 종료되었습니다. 상담 기록을 새로 확인해주세요.";
    }
  } catch (e) {
    if (e.name !== "AbortError") {
      error.value = e.message;
      live.incomplete = true;
    }
  } finally {
    live.typing = false;
    streaming.value = false;
  }
}
async function draft() {
  if (drafting.value || streaming.value) return;
  drafting.value = true;
  error.value = "";
  try {
    await http.post(`/cases/${id}/statement`);
    router.push(`/cases/${id}/statement`);
  } catch (e) {
    error.value = e.message;
  } finally {
    drafting.value = false;
  }
}
onMounted(load);
onBeforeUnmount(() => controller?.abort());
</script>
<template>
  <PageLayout wide>
    <AsyncState
      :loading="loading"
      :error="!data ? error : ''"
      retry
      @retry="load"
    >
      <template v-if="data">
        <template v-if="standalone">
          <nav class="case-navigation" aria-label="상담 기록">
            <RouterLink to="/my-cases">내 상담 기록</RouterLink
            ><RouterLink to="/consultations/new">새 상담 시작</RouterLink>
          </nav>
          <CaseLifecycleControls :id="id" @changed="changed" />
          <AccessReceipt :case-id="id" consultation-only />
        </template>
        <CaseNavigation v-else :id="id" :status="data.case.status" />
        <div :class="['consult-layout', { standalone }]">
          <aside v-reveal="{ from: 'left' }" class="counsel-profile">
            <div class="counsel-portrait">
              <AppIcon name="scale" :size="42" /><span>COUNSEL</span>
            </div>
            <p class="eyebrow">YOUR AI COUNSEL</p>
            <h2 class="profile-title">AI 변호사</h2>
            <p class="counsel-side">
              {{
                standalone
                  ? "나의 비공개 상담"
                  : `${SIDE[data.side]} 측 AI 변호사`
              }}
            </p>
            <div class="profile-rule" />
            <h2>{{ data.case.title }}</h2>
            <p class="case-no">{{ data.case.caseNo }}</p>
            <p class="privacy-note">
              <AppIcon name="lock" :size="15" />나와 AI 변호사의 비공개 상담
            </p>
            <RouterLink
              :to="standalone ? '/my-cases' : `/cases/${id}/room`"
              class="text-link"
              ><AppIcon name="back" :size="14" />{{
                standalone ? "내 상담 기록" : "사건 대기실"
              }}</RouterLink
            >
          </aside>
          <section v-reveal="1" class="consult-chat">
            <header class="chat-header">
              <div>
                <span class="presence-dot" />
                <h1>AI 변호사 상담실</h1>
                <span class="chat-sub">{{
                  open ? (standalone ? "상담 중" : "변론 준비") : "상담 기록"
                }}</span>
              </div>
              <span class="badge outline">개인 상담</span>
            </header>
            <CounselBasis class="chat-basis" />
            <div
              ref="box"
              class="chat-messages"
              role="log"
              aria-live="polite"
              aria-label="상담 대화"
            >
              <div v-if="!messages.length" class="chat-welcome">
                <span class="welcome-mark"
                  ><AppIcon name="chat" :size="26"
                /></span>
                <h2>
                  {{
                    standalone
                      ? "무엇이 궁금하신가요?"
                      : "사건의 쟁점부터 살펴보겠습니다."
                  }}
                </h2>
                <p>
                  사건이 발생한 경위와 확인할 자료를 알려주세요.<br />AI
                  변호사가 사실관계와 주장을 정리합니다.
                </p>
                <div class="starter-list">
                  <button
                    @click="input = '사건이 시작된 상황부터 이야기할게요.'"
                  >
                    처음 상황부터 설명할게요<AppIcon
                      name="arrow"
                      :size="14"
                    /></button
                  ><button
                    @click="
                      input = '상대방과 의견이 다른 부분을 정리하고 싶어요.'
                    "
                  >
                    의견이 다른 부분을 정리하고 싶어요<AppIcon
                      name="arrow"
                      :size="14"
                    />
                  </button>
                </div>
              </div>
              <article
                v-for="(m, i) in messages"
                :key="i"
                :class="[
                  'chat-message',
                  m.role === 'USER' ? 'from-me' : 'from-counsel',
                ]"
              >
                <span v-if="m.role !== 'USER'" class="message-avatar"
                  ><AppIcon name="scale" :size="17"
                /></span>
                <div class="message-body">
                  <span class="message-author">{{
                    m.role === "USER" ? "나" : "AI 변호사"
                  }}</span>
                  <div
                    v-if="m.typing && !m.content"
                    class="typing-dots"
                    aria-label="답변 작성 중"
                  >
                    <i /><i /><i />
                  </div>
                  <p v-else class="message-text pre">
                    {{ m.content
                    }}<span v-if="m.typing" class="typing-cursor">▍</span>
                  </p>
                  <span v-if="m.incomplete" class="incomplete-label"
                    >답변이 완료되지 않았습니다.</span
                  >
                </div>
              </article>
            </div>
            <p v-if="error" class="error chat-error" role="alert">
              {{ error }}
              <button v-if="!streaming" class="text-link" @click="load">
                기록 다시 확인
              </button>
            </p>
            <form v-if="open" class="chat-composer" @submit.prevent="send">
              <div class="composer-input">
                <textarea
                  v-model="input"
                  rows="2"
                  maxlength="1000"
                  aria-label="상담 메시지"
                  :placeholder="
                    standalone
                      ? '궁금한 점을 AI 변호사에게 물어보세요…'
                      : 'AI 변호사에게 사건 경위를 알려주세요…'
                  "
                  :disabled="streaming"
                  @keydown.enter.exact="handleEnter"
                /><AppButton
                  type="submit"
                  icon="send"
                  :loading="streaming"
                  :disabled="!input.trim()"
                  aria-label="메시지 보내기"
                />
              </div>
              <div class="composer-meta">
                <span>Enter 전송 · Shift + Enter 줄바꿈</span
                ><span>{{ input.length }} / 1,000</span>
              </div>
            </form>
            <div v-else class="chat-closed">
              <p>
                {{
                  standalone
                    ? "상담이 종료되었습니다. 이전 대화를 다시 읽을 수 있습니다."
                    : "저장된 상담과 진술서를 확인할 수 있습니다."
                }}
              </p>
              <AppButton
                :to="
                  standalone ? '/consultations/new' : `/cases/${id}/statement`
                "
                variant="secondary"
                size="sm"
                >{{
                  standalone ? "새 상담 시작하기" : "진술서 보기"
                }}</AppButton
              >
            </div>
          </section>
          <aside
            v-if="!standalone"
            v-reveal="{ from: 'right', index: 2 }"
            class="consult-notes"
          >
            <div class="notes-heading">
              <AppIcon name="document" :size="20" />
              <h2>함께 정리한 내용</h2>
              <span>{{ filled }}/{{ checklist.length }}</span>
            </div>
            <p class="notes-description">대화에서 확인한 내용을 정리합니다.</p>
            <div class="notes-progress">
              <span
                :style="{
                  width: `${checklist.length ? (filled / checklist.length) * 100 : 0}%`,
                }"
              />
            </div>
            <ul class="fact-list">
              <li
                v-for="s in checklist"
                :key="s.slot"
                :class="{ complete: s.content }"
              >
                <span class="fact-check"
                  ><AppIcon v-if="s.content" name="check" :size="11"
                /></span>
                <div>
                  <h3>{{ s.label }}</h3>
                  <p>{{ s.content || "대화하며 함께 확인할게요" }}</p>
                </div>
              </li>
            </ul>
            <LegalReferences :query="lawQuery" />
            <div class="draft-panel">
              <h3>상담 내용을 진술서로</h3>
              <p>
                정리된 내용으로 초안을 만듭니다. 제출 전 직접 확인하고 수정할 수
                있어요.
              </p>
              <AppButton
                class="block"
                :loading="drafting"
                :disabled="streaming || !open || !messages.length"
                trailing="arrow"
                @click="draft"
                >진술서 초안 만들기</AppButton
              >
            </div>
          </aside>
        </div>
        <LegalReferences v-if="standalone" :query="lawQuery" />
      </template>
    </AsyncState>
  </PageLayout>
</template>
<style scoped>
.consult-layout {
  display: grid;
  grid-template-columns: 220px minmax(0, 1fr) 300px;
  gap: 26px;
  align-items: start;
}
.consult-layout.standalone {
  grid-template-columns: 220px minmax(0, 1fr);
  max-width: 1120px;
  margin: 0 auto;
}
.counsel-profile {
  padding: 5px 0;
}
.counsel-portrait {
  display: grid;
  place-items: center;
  align-content: center;
  gap: 12px;
  width: 100%;
  aspect-ratio: 1.13;
  background: var(--metal-grain), var(--metal-dark);
  border: 1px solid #607967;
  border-radius: 8px;
  color: #d3dfd6;
  box-shadow: inset 0 1px 0 #e7eee45c;
  margin-bottom: 25px;
}
.counsel-portrait span {
  font-size: 0.5rem;
  letter-spacing: 0.25em;
}
.counsel-profile .eyebrow {
  font-size: 0.55rem;
  color: var(--ink-2);
}
.counsel-profile .profile-title {
  font-size: 1.8rem;
  font-weight: 750;
}
.counsel-side {
  font-size: 1rem;
  font-weight: 500;
  color: var(--muted);
  margin-top: 7px;
}
.profile-rule {
  height: 1px;
  background: var(--line);
  margin: 25px 0;
}
.counsel-profile h2 {
  font-size: 1.2rem;
  line-height: 1.6;
  font-weight: 700;
}
.case-no {
  font-size: 0.9rem;
  color: var(--muted);
  margin-top: 8px;
}
.privacy-note {
  display: flex;
  gap: 7px;
  align-items: center;
  font-size: 0.9rem;
  color: var(--muted);
  margin: 25px 0;
}
.counsel-profile .text-link {
  font-size: 1rem;
  font-weight: 650;
}
.consult-chat {
  border: 1px solid var(--line);
  border-radius: 10px;
  overflow: hidden;
  background: white;
  display: flex;
  flex-direction: column;
  height: 760px;
  max-height: calc(100dvh - 160px);
  min-height: 580px;
}
.chat-header {
  background: var(--metal-surface);
  padding: 19px 22px;
  border-bottom: 1px solid var(--line);
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
}
.chat-basis {
  padding: 12px 22px;
  background: #f5f7f5;
  border-bottom: 1px solid var(--line);
  flex: none;
  font-size: 0.88rem;
}
.chat-header > div {
  display: flex;
  align-items: center;
  gap: 9px;
  flex-wrap: wrap;
}
.chat-header h1 {
  font-family: var(--sans);
  font-size: 1.2rem;
  font-weight: 750;
}
.presence-dot {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: var(--green);
}
.chat-sub {
  font-size: 0.88rem;
  font-weight: 500;
  color: var(--muted);
}
.chat-messages {
  flex: 1;
  min-height: 0;
  overflow-y: auto;
  padding: 25px 22px;
  scroll-behavior: smooth;
  display: flex;
  flex-direction: column;
  gap: 24px;
}
.chat-welcome {
  margin: auto 0;
  text-align: center;
  padding: 25px 12px;
}
.welcome-mark {
  display: grid;
  place-items: center;
  width: 55px;
  height: 55px;
  background: var(--metal-silver);
  color: var(--brown);
  border-radius: 50%;
  margin: 0 auto 19px;
}
.chat-welcome h2 {
  font-family: var(--serif);
  font-size: 1.45rem;
  font-weight: 700;
}
.chat-welcome > p {
  font-size: 1rem;
  color: var(--muted);
  line-height: 1.9;
  margin-top: 13px;
}
.starter-list {
  display: grid;
  gap: 10px;
  margin: 27px auto 0;
  max-width: 370px;
}
.starter-list button {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
  text-align: left;
  background: var(--metal-surface);
  border: 1px solid var(--line);
  border-radius: 7px;
  padding: 12px 14px;
  font-size: 0.95rem;
  font-weight: 550;
  color: var(--ink-2);
  transition:
    border-color 0.2s,
    background 0.2s,
    transform 0.2s;
}
.starter-list button:is(:hover, :focus-visible) {
  border-color: var(--metal-line);
  background: var(--metal-silver);
  transform: translateY(-2px);
}
.starter-list button svg {
  flex: none;
  transition: transform 0.2s;
}
.starter-list button:is(:hover, :focus-visible) svg {
  transform: translateX(3px);
}
.chat-message {
  display: flex;
  align-items: flex-start;
  gap: 9px;
  max-width: 93%;
  animation: message-arrive 0.35s var(--ease) backwards;
  --message-x: -8px;
}
@keyframes message-arrive {
  from {
    opacity: 0;
    translate: var(--message-x) 8px;
  }
  to {
    opacity: 1;
    translate: none;
  }
}
.message-avatar {
  display: grid;
  place-items: center;
  flex: none;
  width: 29px;
  height: 29px;
  border-radius: 50%;
  background: var(--metal-silver);
  color: var(--brown);
  margin-top: 22px;
}
.message-author {
  display: block;
  font-size: 0.87rem;
  font-weight: 650;
  color: var(--muted);
  margin-bottom: 6px;
}
.message-text {
  border-radius: 0 9px 9px;
  background: var(--metal-surface);
  padding: 14px 17px;
  font-size: 1.02rem;
  font-weight: 450;
  line-height: 1.85;
}
.from-me {
  --message-x: 8px;
  margin-left: auto;
  max-width: 85%;
}
.from-me .message-author {
  text-align: right;
}
.from-me .message-text {
  background: var(--metal-dark);
  color: #f0f5f2;
  border-radius: 9px 0 9px 9px;
}
.incomplete-label {
  font-size: 0.85rem;
  color: #a16a54;
}
.chat-composer {
  border-top: 1px solid var(--line);
  padding: 17px 20px 12px;
}
.composer-input {
  border: 1px solid var(--line);
  border-radius: 8px;
  padding: 10px;
  display: flex;
  align-items: flex-end;
  gap: 8px;
  background: #fff;
}
.composer-input:focus-within {
  border-color: var(--metal-line);
}
.composer-input textarea {
  flex: 1;
  border: 0;
  outline: none;
  background: none;
  resize: none;
  font-size: 1rem;
  padding: 3px 4px;
  line-height: 1.8;
  min-width: 0;
}
.composer-input .btn {
  min-height: 36px;
  width: 37px;
  padding: 0;
  border-radius: 6px;
}
.composer-meta {
  display: flex;
  justify-content: space-between;
  font-size: 0.8rem;
  color: var(--muted);
  margin-top: 7px;
}
.chat-error {
  margin: 0 18px 10px;
}
.chat-error button {
  border: 0;
  background: none;
  font-size: 0.9rem;
}
.chat-closed {
  padding: 17px;
  display: grid;
  gap: 12px;
  text-align: center;
  border-top: 1px solid var(--line);
  font-size: 0.95rem;
  color: var(--muted);
}
.consult-notes {
  padding: 20px;
  border: 1px solid var(--line);
  border-radius: 9px;
  background: var(--metal-surface);
}
.notes-heading {
  display: flex;
  align-items: center;
  gap: 8px;
  color: var(--brown);
}
.notes-heading h2 {
  font-size: 1.1rem;
  font-weight: 700;
  flex: 1;
}
.notes-heading > span {
  font-size: 0.85rem;
  color: var(--muted);
}
.notes-description {
  font-size: 0.92rem;
  color: var(--muted);
  margin-top: 11px;
}
.notes-progress {
  height: 3px;
  border-radius: 3px;
  background: var(--paper-3);
  margin: 18px 0;
}
.notes-progress > span {
  display: block;
  height: 100%;
  background: var(--metal-dark);
  border-radius: 3px;
  transition: width 0.4s;
}
.fact-list {
  list-style: none;
  margin: 0;
  padding: 0;
  display: grid;
  gap: 20px;
}
.fact-list li {
  display: flex;
  align-items: flex-start;
  gap: 10px;
}
.fact-check {
  width: 15px;
  height: 15px;
  margin-top: 3px;
  border: 1px solid var(--metal-line);
  border-radius: 50%;
  flex: none;
  display: grid;
  place-items: center;
  color: white;
}
.complete .fact-check {
  background: var(--metal-dark);
  border-color: var(--brown);
}
.fact-list h3 {
  font-size: 1rem;
  font-weight: 700;
}
.fact-list p {
  color: var(--muted);
  font-size: 0.93rem;
  line-height: 1.8;
  margin-top: 5px;
}
.fact-list .complete p {
  color: var(--ink-2);
}
.draft-panel {
  border-top: 1px solid var(--line);
  padding-top: 22px;
  margin-top: 27px;
}
.draft-panel h3 {
  font-family: var(--serif);
  font-size: 1.1rem;
  font-weight: 700;
}
.draft-panel p {
  font-size: 0.93rem;
  line-height: 1.9;
  color: var(--muted);
  margin: 10px 0 17px;
}
.draft-panel .btn {
  font-size: 0.95rem;
  padding-inline: 9px;
}
.typing-dots {
  display: flex;
  gap: 5px;
  padding: 14px 17px;
  background: var(--metal-surface);
  border-radius: 8px;
}
.typing-dots i {
  width: 5px;
  height: 5px;
  background: var(--brown);
  border-radius: 50%;
  animation: pulse 1.1s infinite;
}
.typing-dots i:nth-child(2) {
  animation-delay: 0.2s;
}
.typing-dots i:nth-child(3) {
  animation-delay: 0.4s;
}
.typing-cursor {
  animation: pulse 0.9s infinite;
}
@media (max-width: 1120px) {
  .consult-layout {
    grid-template-columns: minmax(0, 1fr) 260px;
    gap: 20px;
  }
  .counsel-profile {
    display: none;
  }
  .consult-layout.standalone {
    grid-template-columns: minmax(0, 1fr);
  }
  .consult-chat {
    height: 680px;
    max-height: none;
  }
}
@media (max-width: 740px) {
  .consult-layout {
    grid-template-columns: 1fr;
  }
  .consult-chat {
    height: calc(100dvh - 170px);
    min-height: 470px;
  }
  .chat-header {
    padding: 16px;
  }
  .chat-header h1 {
    font-size: 1.1rem;
  }
  .chat-header .badge {
    flex: none;
  }
  .chat-sub {
    display: none;
  }
  .chat-messages {
    padding: 22px 14px;
  }
  .chat-composer {
    padding: 12px;
  }
  .consult-notes {
    padding: 22px;
  }
  .fact-list {
    grid-template-columns: 1fr 1fr;
  }
  .chat-welcome {
    padding: 15px 5px;
  }
  .message-text {
    font-size: 0.8rem;
  }
  .draft-panel {
    margin-top: 22px;
  }
}
</style>
