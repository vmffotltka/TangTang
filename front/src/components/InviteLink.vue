<script setup>
// 피고 초대 링크 + 복사 버튼. 사건 접수 직후 화면과 법정(사건 상세)에서 함께 씁니다.
import { computed, onBeforeUnmount, ref } from "vue";

const props = defineProps({ code: { type: String, required: true } });
const url = computed(() => `${location.origin}/invite/${props.code}`);
const copied = ref(false);
const input = ref(null);
let timer = null;

async function copy() {
  try {
    await navigator.clipboard.writeText(url.value);
  } catch {
    input.value?.select();
  }
  copied.value = true;
  clearTimeout(timer);
  timer = setTimeout(() => (copied.value = false), 2200);
}
onBeforeUnmount(() => clearTimeout(timer));
</script>

<template>
  <div class="row invite">
    <input
      ref="input"
      class="input spacer"
      :value="url"
      readonly
      aria-label="초대 링크"
      @focus="$event.target.select()"
    />
    <button :class="['btn', { copied }]" @click="copy">
      {{ copied ? "✓ 복사됨" : "링크 복사" }}
    </button>
  </div>
  <p class="muted small">
    초대 코드 <b>{{ code }}</b>
  </p>
</template>

<style scoped>
.btn.copied {
  background: var(--green-soft);
  border-color: var(--green);
  color: var(--green);
}
</style>
