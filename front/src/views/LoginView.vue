<script setup>
import { ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import { useAuthStore } from "@/stores/auth";
import AuthLayout from "@/layouts/AuthLayout.vue";
import AppButton from "@/components/ui/AppButton.vue";
const auth = useAuthStore(),
  route = useRoute(),
  router = useRouter(),
  form = ref({ email: "", password: "" }),
  busy = ref(false),
  error = ref("");
const safeRedirect = () =>
  typeof route.query.redirect === "string" &&
  route.query.redirect.startsWith("/") &&
  !route.query.redirect.startsWith("//")
    ? route.query.redirect
    : "/";
async function submit() {
  if (busy.value) return;
  error.value = "";
  busy.value = true;
  try {
    await auth.login(form.value.email, form.value.password);
    router.replace(safeRedirect());
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
</script>
<template>
  <AuthLayout
    title="다시 만나서 반가워요"
    description="비회원은 재판 번호와 비밀번호 4자리로 이어갈 수 있어요."
  >
    <AppButton
      :to="{ name: 'enter', query: route.query }"
      variant="secondary"
      class="block"
      size="lg"
      trailing="arrow"
      >재판 번호로 로그인</AppButton
    >
    <h2 class="email-title">이메일 로그인</h2>
    <form @submit.prevent="submit">
      <label class="field"
        ><span>이메일</span
        ><input
          v-model="form.email"
          class="input"
          type="email"
          autocomplete="email"
          placeholder="이메일을 입력해주세요"
          required /></label
      ><label class="field"
        ><span>비밀번호</span
        ><input
          v-model="form.password"
          class="input"
          type="password"
          autocomplete="current-password"
          placeholder="비밀번호를 입력해주세요"
          required
      /></label>
      <p v-if="error" class="error" role="alert">{{ error }}</p>
      <AppButton
        type="submit"
        :loading="busy"
        class="block"
        size="lg"
        trailing="arrow"
        >로그인</AppButton
      >
    </form>
    <p class="auth-bottom">
      아직 계정이 없으신가요?
      <RouterLink :to="{ name: 'signup', query: route.query }"
        >회원가입</RouterLink
      >
    </p>
    <p class="auth-bottom">
      비밀번호를 잊으셨다면 운영자에게 임시 비밀번호를 요청해 주세요.
    </p></AuthLayout
  >
</template>
<style scoped>
.email-title {
  margin: 28px 0 16px;
  font-size: 1rem;
}
</style>
