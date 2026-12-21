<script setup>
import { computed, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import { useAuthStore } from "@/stores/auth";
import { caseDestination } from "@/api/cases";
import PageLayout from "@/layouts/PageLayout.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AskScene from "@/components/court/AskScene.vue";
import PinField from "@/components/PinField.vue";
const router = useRouter(),
  route = useRoute(),
  auth = useAuthStore();
const entryNumber = ref(
    String(window.history.state?.entryNumber || route.query.number || "")
      .replace(/\D/g, "")
      .slice(0, 10),
  ),
  pin = ref(""),
  busy = ref(false),
  error = ref("");
const number = computed(() => entryNumber.value.replace(/\s+/g, ""));
const valid = computed(
  () =>
    /^(?:[0-9]{10}|[0-9]{4}가소[0-9]{1,14})$/.test(number.value) &&
    /^[0-9]{4}$/.test(pin.value),
);
async function enter() {
  if (!valid.value || busy.value) return;
  busy.value = true;
  error.value = "";
  try {
    const result = await auth.enter(number.value, pin.value);
    pin.value = "";
    const redirect = String(route.query.redirect || "");
    // Resume only a path within the case just authenticated, never an external URL or another case.
    const base = `/cases/${result.case.caseId}`;
    const safe =
      result.case.type === "CONSULT"
        ? redirect === `/consultations/${result.case.caseId}`
        : redirect === base ||
          ["/room", "/consult", "/statement", "/verdict"].some(
            (s) => redirect === base + s,
          );
    await router.replace(safe ? redirect : caseDestination(result.case, true));
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
</script>
<template>
  <PageLayout>
    <AskScene
      title="어느 재판으로 들어갈까요?"
      hint="재판 번호 또는 개인 입장번호와 비밀번호 4자리를 입력하세요."
    >
      <div v-if="auth.entries.length" class="remembered">
        <button
          v-for="entry in auth.entries"
          :key="entry.entryNumber"
          type="button"
          :class="{ active: entryNumber === entry.entryNumber }"
          @click="
            entryNumber = entry.entryNumber;
            pin = '';
          "
        >
          <small
            >{{ entry.caseNo || "최근" }} ·
            {{
              entry.type === "CONSULT"
                ? "상담"
                : entry.side === "P"
                  ? "원고"
                  : "피고"
            }}</small
          >{{ entry.entryNumber.replace(/(\d{5})(\d{5})/, "$1 $2") }}
        </button>
      </div>
      <form class="entry-form" @submit.prevent="enter">
        <label class="field"
          ><span>재판 번호 또는 개인 입장번호</span>
          <input
            v-model="entryNumber"
            aria-label="입장번호"
            class="input entry-number"
            autocomplete="username"
            maxlength="30"
            placeholder="예) 2026가소23 또는 입장번호 10자리"
            required
        /></label>
        <p class="muted small">
          상담 기록을 열거나 두 사람의 비밀번호가 같을 때는 개인 입장번호
          10자리를 사용하세요.
        </p>
        <PinField v-model="pin" autocomplete="current-password" />
        <p v-if="error" role="alert" class="error">{{ error }}</p>
        <AppButton
          type="submit"
          size="lg"
          :disabled="!valid"
          :loading="busy"
          trailing="arrow"
          >입장하기</AppButton
        >
      </form>
    </AskScene>
    <p class="entry-links">
      <RouterLink to="/cases/new">새 재판 열기</RouterLink
      ><RouterLink to="/login">회원 로그인</RouterLink>
    </p>
  </PageLayout>
</template>
<style scoped>
.entry-form {
  display: grid;
  gap: 22px;
}
.entry-number {
  font-size: 1.2rem;
  letter-spacing: 0.08em;
  font-variant-numeric: tabular-nums;
}
.entry-number::placeholder {
  font-size: 1rem;
  letter-spacing: 0;
}
.remembered {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  margin-bottom: 24px;
}
.remembered button {
  padding: 10px 18px;
  border: 2px solid transparent;
  border-radius: 14px;
  background: var(--surface);
  font-weight: 700;
  font-variant-numeric: tabular-nums;
  text-align: left;
}
.remembered button:hover,
.remembered button.active {
  border-color: var(--brown);
}
.remembered small {
  display: block;
  color: var(--muted);
  font-weight: 600;
}
.entry-links {
  display: flex;
  justify-content: center;
  gap: 26px;
  margin-top: 22px;
  color: var(--ink-2);
  font-weight: 600;
}
.entry-links a:hover {
  text-decoration: underline;
  text-underline-offset: 4px;
}
</style>
