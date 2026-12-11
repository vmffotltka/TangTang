<script setup>
import { computed, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import { useAuthStore } from "@/stores/auth";
import { caseDestination } from "@/api/cases";
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppButton from "@/components/ui/AppButton.vue";
import PinField from "@/components/PinField.vue";
const router = useRouter(),
  route = useRoute(),
  auth = useAuthStore();
const entryNumber = ref(
    String(route.query.number || "")
      .replace(/\D/g, "")
      .slice(0, 10),
  ),
  pin = ref(""),
  busy = ref(false),
  error = ref("");
const valid = computed(
  () => /^[0-9]{10}$/.test(entryNumber.value) && /^[0-9]{4}$/.test(pin.value),
);
async function enter() {
  if (!valid.value || busy.value) return;
  busy.value = true;
  error.value = "";
  try {
    const result = await auth.enter(entryNumber.value, pin.value);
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
  <PageLayout narrow>
    <div class="entry-page">
      <PageHeading
        title="재판·상담 이어가기"
        description="본인의 입장번호 10자리와 비밀번호 4자리로 이어서 진행하세요."
      />
      <form v-reveal="1" class="card entry-form" @submit.prevent="enter">
        <label class="field"
          ><span>입장번호</span
          ><input
            :value="entryNumber"
            @input="
              entryNumber = $event.target.value.replace(/\D/g, '').slice(0, 10)
            "
            class="input entry-number"
            inputmode="numeric"
            autocomplete="username"
            pattern="[0-9]{10}"
            maxlength="10"
            placeholder="입장번호 10자리"
            required
        /></label>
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
        <p class="small muted">
          재판이나 상담을 시작할 때 발급받은 본인의 번호를 입력하세요.
        </p>
      </form>
      <div v-if="auth.entries.length" class="remembered">
        <h2>이 기기에 저장된 입장번호</h2>
        <button
          v-for="entry in auth.entries"
          :key="entry.entryNumber"
          type="button"
          @click="
            entryNumber = entry.entryNumber;
            pin = '';
          "
        >
          <span>{{
            entry.entryNumber.replace(/(\d{5})(\d{5})/, "$1 $2")
          }}</span><span class="muted">{{
            entry.type === "CONSULT"
              ? "상담"
              : entry.side === "P"
                ? "원고"
                : "피고"
          }}</span>
        </button>
        <p class="small muted">비밀번호는 저장하지 않습니다.</p>
      </div>
      <div class="entry-links">
        <RouterLink to="/cases/new">새 재판 열기</RouterLink
        ><RouterLink to="/login">기존 회원·관리자 로그인</RouterLink>
      </div>
    </div>
  </PageLayout>
</template>
<style scoped>
.entry-page {
  max-width: 510px;
  margin: 15px auto;
}
.entry-form {
  display: grid;
  gap: 24px;
  padding: 32px;
}
.entry-number {
  letter-spacing: 0.08em;
  font-variant-numeric: tabular-nums;
}
.entry-number::placeholder {
  letter-spacing: 0;
}
.entry-links {
  display: flex;
  justify-content: space-between;
  gap: 16px;
  flex-wrap: wrap;
  margin-top: 26px;
  font-size: 0.78rem;
  color: var(--ink-2);
}
.remembered {
  margin-top: 30px;
}
.remembered h2 {
  font-size: 0.88rem;
  margin-bottom: 12px;
}
.remembered button {
  width: 100%;
  display: flex;
  justify-content: space-between;
  padding: 14px 0;
  border: 0;
  border-bottom: 1px solid var(--line);
  background: none;
  font-variant-numeric: tabular-nums;
}
.remembered p {
  margin-top: 12px;
}
@media (max-width: 640px) {
  .entry-form {
    padding: 24px;
  }
}
</style>
