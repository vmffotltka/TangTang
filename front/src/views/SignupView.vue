<script setup>
import { ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import { useAuthStore } from "@/stores/auth";
import AuthLayout from "@/layouts/AuthLayout.vue";
import AppButton from "@/components/ui/AppButton.vue";
const auth = useAuthStore(),
  route = useRoute(),
  router = useRouter(),
  form = ref({ email: "", nickname: "", password: "", password2: "", bio: "" }),
  error = ref(""),
  busy = ref(false);
async function submit() {
  error.value = "";
  if (form.value.password !== form.value.password2) {
    error.value = "비밀번호 확인이 일치하지 않습니다.";
    return;
  }
  if (busy.value) return;
  busy.value = true;
  try {
    await auth.signup({
      email: form.value.email,
      nickname: form.value.nickname,
      password: form.value.password,
      bio: form.value.bio || null,
    });
    const redirect = route.query.redirect;
    router.replace(
      typeof redirect === "string" &&
        redirect.startsWith("/") &&
        !redirect.startsWith("//")
        ? redirect
        : "/",
    );
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
</script>
<template>
  <AuthLayout
    title="당신의 이야기를 시작하세요"
    description="사건을 준비하고, 공개된 재판에 참여할 수 있습니다."
    ><form @submit.prevent="submit">
      <label class="field"
        ><span>이메일</span
        ><input
          v-model="form.email"
          class="input"
          type="email"
          autocomplete="email"
          placeholder="이메일 주소"
          required /></label
      ><label class="field"
        ><span>닉네임</span
        ><input
          v-model="form.nickname"
          class="input"
          minlength="2"
          maxlength="12"
          autocomplete="nickname"
          placeholder="사용할 이름을 입력해주세요"
          required
        /><small>2~12자. 실명 대신 별칭을 사용할 수 있습니다.</small></label
      ><label class="field"
        ><span>비밀번호</span
        ><input
          v-model="form.password"
          class="input"
          type="password"
          minlength="8"
          autocomplete="new-password"
          placeholder="8자 이상의 비밀번호"
          required /></label
      ><label class="field"
        ><span>비밀번호 확인</span
        ><input
          v-model="form.password2"
          class="input"
          type="password"
          autocomplete="new-password"
          placeholder="비밀번호를 다시 입력해주세요"
          required
      /></label>
      <label class="field"
        ><span>한 줄 소개 <small>선택</small></span
        ><input
          v-model="form.bio"
          class="input"
          maxlength="60"
          placeholder="나를 소개하는 짧은 문장"
      /></label>
      <p class="small muted">소개를 제외한 항목은 필수입니다.</p>
      <p v-if="error" class="error" role="alert">{{ error }}</p>
      <AppButton
        type="submit"
        :loading="busy"
        size="lg"
        class="block"
        trailing="arrow"
        >가입하고 시작하기</AppButton
      >
    </form>
    <p class="auth-bottom">
      이미 계정이 있으신가요?
      <RouterLink :to="{ name: 'login', query: route.query }"
        >로그인</RouterLink
      >
    </p></AuthLayout
  >
</template>
