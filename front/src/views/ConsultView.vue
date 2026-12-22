<script setup>
import { computed, nextTick, onBeforeUnmount, onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import http from "@/api/http";
import { postStream } from "@/api/sse";
import LegalReferences from "@/components/LegalReferences.vue";
import RichText from "@/components/RichText.vue";
import PageLayout from "@/layouts/PageLayout.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import CaseNavigation from "@/components/CaseNavigation.vue";
import CourtCharacter from "@/components/court/CourtCharacter.vue";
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
  box = ref(null),
  composer = ref(null);
/** 답을 기다리는 동안에도 입력창을 잠그지 않아, 다시 클릭하지 않고 바로 이어서 쓸 수 있습니다. */
function focusComposer(force = false) {
  nextTick(() => {
    const el = composer.value;
    if (!el) return;
    const active = document.activeElement;
    if (force || !active || active === document.body || active === el)
      el.focus({ preventScroll: true });
  });
}
function useStarter(text) {
  input.value = text;
  focusComposer(true);
}
const safeUrl = (value) => {
  try {
    const url = new URL(value);
    return ["https:", "http:"].includes(url.protocol) ? url.href : null;
  } catch {
    return null;
  }
};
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
/** "상대의 말"은 선택 항목이라 진행 수에서 빼고, 채워졌을 때만 함께 보입니다. */
const required = computed(() => checklist.value.filter((c) => !c.optional));
const filled = computed(() => required.value.filter((c) => c.content).length);
const lawyer = computed(() => data.value?.side || "P");
const standalone = computed(() => data.value?.case.type === "CONSULT");
const starters = computed(() =>
  standalone.value
    ? ["무엇부터 준비하면 되나요?", "비슷한 법이 있나요?"]
    : ["처음부터 설명할게요.", "상대와 생각이 다른 부분이 있어요."],
);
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
      laws: m.laws || [],
    }));
    checklist.value = data.value.checklist;
    scroll();
    if (window.matchMedia?.("(pointer: fine)").matches) focusComposer();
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
              const done = JSON.parse(payload);
              checklist.value = done.checklist || checklist.value;
              live.laws = done.laws || [];
              scroll();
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
    focusComposer();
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
  <PageLayout>
    <AsyncState
      :loading="loading"
      :error="!data ? error : ''"
      retry
      @retry="load"
    >
      <template v-if="data">
        <div v-if="standalone" class="case-bar">
          <nav class="case-navigation" aria-label="상담 기록">
            <RouterLink to="/my-cases">내 상담 기록</RouterLink
            ><RouterLink to="/consultations/new">새 상담 시작</RouterLink>
          </nav>
          <CaseLifecycleControls :id="id" @changed="changed" />
        </div>
        <CaseNavigation v-else :id="id" :status="data.case.status" />
        <div :class="['consult-layout', { standalone }]">
          <section class="consult-chat">
            <header class="chat-header">
              <CourtCharacter :role="lawyer" :talking="streaming" />
              <div>
                <h1>AI 변호사 상담실</h1>
                <p>{{ data.case.title }}</p>
                <small
                  ><AppIcon name="lock" :size="14" />나만 볼 수 있어요</small
                >
              </div>
            </header>
            <div
              ref="box"
              class="chat-messages"
              role="log"
              aria-live="polite"
              aria-label="상담 대화"
            >
              <div v-if="!messages.length" class="chat-welcome">
                <h2>
                  {{
                    standalone
                      ? "무엇이 궁금하세요?"
                      : "편하게 이야기해 주세요. 제가 정리할게요."
                  }}
                </h2>
                <div class="starter-list">
                  <button
                    v-for="starter in starters"
                    :key="starter"
                    class="chip"
                    @click="useStarter(starter)"
                  >
                    {{ starter }}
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
                  ><CourtCharacter :role="lawyer"
                /></span>
                <div class="message-body">
                  <span class="sr-only">{{
                    m.role === "USER" ? "나" : "AI 변호사"
                  }}</span>
                  <div
                    v-if="m.typing && !m.content"
                    class="typing-dots"
                    aria-label="답변 작성 중"
                  >
                    <i /><i /><i />
                  </div>
                  <p v-else-if="m.role === 'USER'" class="message-text pre">
                    {{ m.content }}
                  </p>
                  <div v-else class="message-text">
                    <RichText :text="m.content" :cursor="m.typing" />
                  </div>
                  <ul
                    v-if="m.laws?.length && !m.typing"
                    class="law-chips"
                    aria-label="이 답의 근거 법령"
                  >
                    <li v-for="l in m.laws" :key="l.ref">
                      <AppIcon name="document" :size="13" /><a
                        v-if="safeUrl(l.url)"
                        :href="safeUrl(l.url)"
                        target="_blank"
                        rel="noopener"
                        >출처 · {{ l.ref }} 원문 ↗</a
                      ><b v-else>{{ l.ref }}</b>
                      <span>{{ l.plain || l.title }}</span>
                    </li>
                  </ul>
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
              <textarea
                ref="composer"
                v-model="input"
                rows="1"
                maxlength="1000"
                aria-label="상담 메시지"
                :placeholder="
                  streaming ? '변호사가 답하는 중이에요…' : '변호사에게 말하기…'
                "
                @keydown.enter.exact="handleEnter"
              /><AppButton
                type="submit"
                icon="send"
                :loading="streaming"
                :disabled="!input.trim() || streaming"
                aria-label="메시지 보내기"
              />
            </form>
            <div v-else class="chat-closed">
              <p>
                {{ standalone ? "끝난 상담이에요." : "진술서를 이미 냈어요." }}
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
          <aside v-if="!standalone" class="consult-notes">
            <h2>
              진술서 준비 <b>{{ filled }}/{{ required.length }}</b>
            </h2>
            <ul>
              <li
                v-for="s in checklist"
                :key="s.slot"
                :class="{ complete: s.content }"
              >
                <details v-if="s.content">
                  <summary>
                    <span class="fact-check"
                      ><AppIcon name="check" :size="13" /></span
                    >{{ s.label }}
                  </summary>
                  <p>{{ s.content }}</p>
                </details>
                <template v-else
                  ><span class="fact-check" />{{ s.label
                  }}<small v-if="s.optional" class="optional-tag"
                    >선택</small
                  ></template
                >
              </li>
            </ul>
            <AppButton
              class="block"
              :loading="drafting"
              :disabled="streaming || !open || !messages.length"
              trailing="arrow"
              @click="draft"
              >진술서 초안 만들기</AppButton
            >
          </aside>
        </div>
        <details class="fold">
          <summary>참고할 만한 조문</summary>
          <LegalReferences :query="lawQuery" />
        </details>
        <AccessReceipt v-if="standalone" :case-id="id" consultation-only />
      </template>
    </AsyncState>
  </PageLayout>
</template>
<style scoped>
.consult-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 290px;
  gap: 20px;
  align-items: start;
}
.consult-layout.standalone {
  grid-template-columns: minmax(0, 1fr);
  max-width: 820px;
  margin-inline: auto;
}
.consult-chat {
  display: flex;
  flex-direction: column;
  height: max(540px, calc(100dvh - 190px));
  max-height: 780px;
  border-radius: 24px;
  overflow: hidden;
  background: #fff;
  box-shadow: 0 0 0 1px var(--line);
}
.chat-header {
  display: flex;
  align-items: flex-end;
  gap: 18px;
  flex: none;
  padding: 16px 28px 0;
  color: #fff;
  background: linear-gradient(#24493a 82%, #14291f 82%);
}
.chat-header .character {
  flex: none;
  width: 122px;
}
.chat-header > div {
  align-self: center;
  min-width: 0;
  padding-bottom: 14px;
}
.chat-header h1 {
  font-size: 1.4rem;
}
.chat-header p {
  color: #d5e3db;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
.chat-header small {
  display: flex;
  align-items: center;
  gap: 5px;
  color: #ecd6ac;
  font-size: 0.85rem;
}
.chat-messages {
  flex: 1;
  min-height: 0;
  overflow-y: auto;
  scroll-behavior: smooth;
  display: flex;
  flex-direction: column;
  gap: 16px;
  padding: 24px 26px;
}
.chat-welcome {
  margin: auto;
  text-align: center;
}
.starter-list {
  display: flex;
  flex-wrap: wrap;
  justify-content: center;
  gap: 9px;
  margin-top: 20px;
}
.chat-message {
  --message-x: -8px;
  display: flex;
  align-items: flex-end;
  gap: 10px;
  max-width: 86%;
  animation: message-arrive 0.35s var(--ease) backwards;
}
@keyframes message-arrive {
  from {
    opacity: 0;
    translate: var(--message-x) 8px;
  }
}
.message-avatar {
  flex: none;
  width: 42px;
  height: 42px;
  padding: 5px 3px 0;
  border-radius: 50%;
  background: var(--tint);
  overflow: hidden;
}
.message-text,
.typing-dots {
  padding: 13px 18px;
  border-radius: 20px 20px 20px 5px;
  background: var(--surface);
  font-size: 1.05rem;
  line-height: 1.7;
}
.from-me {
  --message-x: 8px;
  margin-left: auto;
}
.from-me .message-text {
  border-radius: 20px 20px 5px;
  background: var(--brown);
  color: #fff;
}
.law-chips {
  display: grid;
  gap: 4px;
  margin: 6px 0 0 4px;
  padding: 0;
  list-style: none;
  color: var(--muted);
  font-size: 0.8rem;
  line-height: 1.5;
}
.law-chips li {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 2px 6px;
}
.law-chips .app-icon,
.law-chips svg {
  color: var(--gold);
}
.law-chips a,
.law-chips b {
  color: var(--ink-2);
  font-weight: 700;
}
.incomplete-label {
  font-size: 0.85rem;
  color: #a16a54;
}
.typing-dots {
  display: flex;
  gap: 5px;
  padding-block: 20px;
}
.typing-dots i {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: var(--brown);
  animation: pulse 1.1s infinite;
}
.typing-dots i:nth-child(2) {
  animation-delay: 0.2s;
}
.typing-dots i:nth-child(3) {
  animation-delay: 0.4s;
}
.message-text :deep(.typing-cursor) {
  animation: pulse 0.9s infinite;
}
.chat-composer {
  display: flex;
  align-items: center;
  gap: 10px;
  margin: 0 20px 20px;
  padding: 8px 8px 11px 20px;
  border: 2px solid var(--line-strong);
  border-radius: 20px;
}
.chat-composer:focus-within {
  border-color: var(--brown);
}
.chat-composer textarea {
  flex: 1;
  min-width: 0;
  max-height: 130px;
  padding: 8px 0;
  border: 0;
  outline: none;
  background: none;
  resize: none;
  font-size: 1.05rem;
  line-height: 1.6;
  field-sizing: content;
}
.chat-composer .btn {
  width: 50px;
  padding: 0;
}
.chat-error {
  margin: 0 20px 12px;
}
.chat-error button {
  border: 0;
  background: none;
}
.chat-closed {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 18px;
  padding: 16px;
  background: var(--surface);
  color: var(--ink-2);
}
.consult-notes {
  position: sticky;
  top: 92px;
  padding: 24px;
  border-radius: 24px;
  background: #fff;
  box-shadow: 0 0 0 1px var(--line);
}
.consult-notes h2 {
  display: flex;
  justify-content: space-between;
  font-size: 1.15rem;
}
.consult-notes h2 b {
  color: var(--green);
}
.consult-notes ul {
  display: grid;
  gap: 12px;
  margin: 18px 0 22px;
  padding: 0;
  list-style: none;
}
.consult-notes li {
  color: var(--muted);
}
.consult-notes li.complete {
  color: var(--ink);
  font-weight: 650;
}
.consult-notes li p {
  margin: 4px 0 4px 33px;
  color: var(--ink-2);
  font-size: 0.92rem;
  font-weight: 450;
}
.consult-notes summary {
  list-style: none;
}
.fact-check {
  display: inline-grid;
  place-items: center;
  width: 23px;
  height: 23px;
  margin-right: 10px;
  border: 2px solid var(--line-strong);
  border-radius: 50%;
  color: #fff;
  vertical-align: -5px;
}
.complete .fact-check {
  border-color: var(--green);
  background: var(--green);
}
.optional-tag {
  margin-left: 6px;
  padding: 1px 7px;
  border-radius: 999px;
  background: var(--paper-2);
  color: var(--muted);
  font-size: 0.72rem;
  font-weight: 600;
  vertical-align: 1px;
}
.fold {
  margin: 20px 0;
}
.standalone ~ .fold,
.standalone ~ .access-receipt {
  max-width: 820px;
  margin-inline: auto;
}
@media (max-width: 860px) {
  .consult-layout {
    grid-template-columns: minmax(0, 1fr);
  }
  .consult-notes {
    position: static;
  }
  .consult-notes ul {
    grid-template-columns: 1fr 1fr;
  }
}
@media (max-width: 640px) {
  .consult-chat {
    height: calc(100dvh - 160px);
    min-height: 470px;
    border-radius: 20px;
  }
  .chat-header {
    gap: 12px;
    padding: 12px 16px 0;
  }
  .chat-header .character {
    width: 86px;
  }
  .chat-header h1 {
    font-size: 1.2rem;
  }
  .chat-messages {
    padding: 18px 14px;
  }
  .chat-message {
    max-width: 94%;
  }
  /* 좁은 화면 - 변호사 얼굴은 상단에 있으니 말풍선 옆 아바타를 줄이고 글 폭을 넓힘 */
  .from-counsel {
    max-width: 100%;
    gap: 6px;
  }
  .from-counsel .message-avatar {
    width: 30px;
    height: 30px;
    padding: 3px 2px 0;
  }
  .message-text {
    padding: 12px 15px;
    font-size: 1rem;
    line-height: 1.65;
  }
  .chat-composer {
    margin: 0 12px 12px;
  }
}
</style>
