<script setup>
import AppIcon from "@/components/ui/AppIcon.vue";
defineProps({ title: String, description: String });
</script>
<template>
  <div class="auth-layout">
    <aside class="auth-scene">
      <div class="auth-scene-copy">
        <AppIcon name="scale" :size="38" />
        <p class="eyebrow">TANGTANG · AI COURT</p>
        <h2>당신의 이야기에<br />귀 기울이는 법정.</h2>
        <p>각자의 입장을 듣고,<br />근거를 바탕으로 함께 판단합니다.</p>
      </div>
    </aside>
    <section class="auth-content">
      <div class="auth-form">
        <RouterLink to="/" class="back-link"
          ><AppIcon name="back" :size="16" />홈으로</RouterLink
        >
        <header class="page-head">
          <h1>{{ title }}</h1>
          <p>{{ description }}</p>
        </header>
        <slot />
      </div>
    </section>
  </div>
</template>
