<script setup>
import { onMounted, ref } from "vue";
import http from "@/api/http";
const status = ref(null),
  failed = ref(false);
onMounted(async () => {
  try {
    status.value = await http.get("/legal/status");
  } catch {
    failed.value = true;
  }
});
</script>
<template>
  <div class="counsel-basis">
    <span class="basis-label">{{
      status?.documents > 0
        ? "국가법령정보센터 법령 근거"
        : failed
          ? "법령 연결 확인 필요"
          : status
            ? "법령 자료 준비 중"
            : "법령 자료 확인 중"
    }}</span>
    <p>
      {{
        status?.documents > 0
          ? "사건 기록과 검색된 법령을 함께 참고합니다. 관련 조문과 공식 원문도 함께 확인할 수 있습니다."
          : "입력한 사건 기록으로 상담을 준비합니다. 법령 근거는 자료 조회가 가능한 경우에만 제공합니다."
      }}
    </p>
  </div>
</template>
<style scoped>
.counsel-basis {
  display: grid;
  gap: 7px;
  font-size: 0.9rem;
  line-height: 1.7;
  color: var(--muted);
}
.basis-label {
  display: inline-flex;
  width: max-content;
  padding: 3px 9px;
  border: 1px solid var(--metal-line);
  border-radius: 4px;
  background: var(--metal-surface);
  color: var(--ink-2);
  font-size: 0.82rem;
  font-weight: 650;
}
</style>
