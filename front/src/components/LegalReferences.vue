<script setup>
import { onMounted, ref } from "vue";
import http from "@/api/http";
import LawList from "./LawList.vue";
import AppButton from "./ui/AppButton.vue";
const props = defineProps({ query: String });
const items = ref([]),
  loading = ref(false),
  error = ref("");
async function load() {
  if (!props.query?.trim() || loading.value) return;
  loading.value = true;
  error.value = "";
  try {
    items.value = (
      await http.get("/legal/search", {
        params: { q: props.query.slice(0, 300), k: 3 },
      })
    ).items;
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
onMounted(load);
</script>
<template>
  <section class="legal-references">
    <header>
      <p class="muted small">국가법령정보센터에서 찾은 조문입니다.</p>
      <AppButton variant="ghost" size="sm" :loading="loading" @click="load"
        >다시 찾기</AppButton
      >
    </header>
    <p v-if="error" class="error" role="alert">{{ error }}</p>
    <LawList v-else-if="items.length" :laws="items" compact />
    <p v-else class="muted small">
      {{
        loading
          ? "관련 자료를 확인하고 있습니다."
          : "현재 자료에서 직접 관련된 조문을 찾지 못했습니다."
      }}
    </p>
  </section>
</template>
<style scoped>
.legal-references {
  display: grid;
  gap: 14px;
}
header {
  display: flex;
  gap: 12px;
  justify-content: space-between;
  align-items: center;
}
</style>
