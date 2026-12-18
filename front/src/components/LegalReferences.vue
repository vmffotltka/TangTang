<script setup>
/**
 * 상담실 "참고할 만한 조문" - AI 가 다시 고르지 않고 검색 결과를 그대로 보여 주는 곳이라 엄격 검색(strict)을 씁니다.
 * 키워드와 의미 검색 양쪽에 걸린 조문만 나오고, 고민 · 어떻게 같은 군말은 키워드에서 뺍니다 (docs/RAG.md 5.3).
 */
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
        params: { q: props.query.slice(0, 300), k: 3, strict: true },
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
      <p class="muted small">
        상담 내용과 키워드 · 뜻이 함께 겹치는 조문만 보여 드려요. 실제 적용 여부는
        변호사 답변에서 확인하세요.
      </p>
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
          : "직접 관련된 조문을 찾지 못했습니다. 법령 자료는 이웃 · 돈 · 직장 같은 생활 분쟁 조문 위주입니다."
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
