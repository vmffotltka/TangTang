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
    title="다시 오신 것을 환영합니다"
    description="내 사건을 확인하고, 준비하던 이야기를 이어가세요."
    ><form @submit.prevent="submit">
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
    <p class="account-help">
      계정 이용에 도움이 필요하면 <RouterLink to="/qna">문의하기</RouterLink>를
      이용해주세요.
    </p></AuthLayout
  >
</template>
<style scoped>
.account-help {
  font-size: 0.72rem;
  color: var(--muted);
  text-align: center;
  margin-top: 17px;
}
.account-help a {
  text-decoration: underline;
  text-underline-offset: 3px;
}
</style>
