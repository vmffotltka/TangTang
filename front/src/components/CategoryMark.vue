<script setup>
/** 분야 그림 - 무엇을 두고 다투는지 한눈에 보이도록 카드와 접수 화면에 함께 씁니다. */
defineProps({ name: String });
</script>
<template>
  <svg viewBox="0 0 48 48" aria-hidden="true" class="category-mark">
    <template v-if="name === '연애'">
      <path
        class="a"
        d="M24 42C6 30 4 20 8 13c4-6 12-5 16 2 4-7 12-8 16-2 4 7 2 17-16 29Z"
      />
      <path class="c" d="m25 16-5 8 8 3-5 9" />
    </template>
    <template v-else-if="name === '직장'">
      <path class="c" d="M17 15v-5h14v5" />
      <rect class="a" x="5" y="14" width="38" height="27" rx="5" />
      <path class="b" d="M5 24h38v5H5z" />
      <rect class="w" x="20" y="22" width="8" height="9" rx="2" />
    </template>
    <template v-else-if="name === '음식'">
      <path
        class="b"
        d="m26 27 9 9c4-2 8 1 7 5-1 3-5 4-7 2-2 2-6 2-7-1-1-2 0-4 1-5l-8-8Z"
      />
      <path
        class="a"
        d="M7 10c6-7 18-6 23 2 4 7 3 14-3 18-6 5-14 3-19-3C3 22 2 15 7 10Z"
      />
      <path class="c" d="M12 14c3-3 7-4 11-2" />
    </template>
    <template v-else-if="name === '돈'">
      <circle class="b" cx="27" cy="27" r="18" />
      <circle class="a" cx="22" cy="22" r="18" />
      <path class="c" d="m13 15 4 14 5-13 5 13 4-14M11 21h22" />
    </template>
    <template v-else-if="name === '가족'">
      <path class="a" d="M9 21h30v21H9z" />
      <path class="b" d="M24 4 3 22l4 5 17-14 17 14 4-5Z" />
      <path class="w" d="M20 30h8v12h-8z" />
    </template>
    <template v-else-if="name === '친구'">
      <path
        class="b"
        d="M22 18h19a4 4 0 0 1 4 4v11a4 4 0 0 1-4 4v6l-8-6H22a4 4 0 0 1-4-4V22a4 4 0 0 1 4-4Z"
      />
      <path
        class="a"
        d="M7 5h22a4 4 0 0 1 4 4v13a4 4 0 0 1-4 4H16l-8 7v-7H7a4 4 0 0 1-4-4V9a4 4 0 0 1 4-4Z"
      />
      <path class="c" d="M11 13h14M11 19h9" />
    </template>
    <template v-else-if="name === '이웃'">
      <path
        class="a"
        d="M5 17h9L27 7v34L14 31H5a2 2 0 0 1-2-2V19a2 2 0 0 1 2-2Z"
      />
      <path class="c stroke-a" d="M33 17c4 4 4 10 0 14M38 11c8 8 8 18 0 26" />
    </template>
    <template v-else>
      <!-- 생활 - 장바구니 (중고거래 · 무인점포 · 헬스장 같은 일상 거래) -->
      <path class="c" d="M17 20v-6a7 7 0 0 1 14 0v6" />
      <path
        class="a"
        d="M9 16h30a2 2 0 0 1 2 2.2l-2.4 21A3 3 0 0 1 35.6 42H12.4a3 3 0 0 1-3-2.8L7 18.2A2 2 0 0 1 9 16Z"
      />
      <path class="b" d="M7.5 22h33l-.5 4.5H8z" />
      <circle class="w" cx="17" cy="20" r="2" />
      <circle class="w" cx="31" cy="20" r="2" />
    </template>
  </svg>
</template>
<style scoped>
.category-mark {
  display: block;
  overflow: visible;
  --mark: #ecd6ac;
  --mark-2: #c4a267;
  --mark-line: #7c602f;
}
.a {
  fill: var(--mark);
}
.b {
  fill: var(--mark-2);
}
.w {
  fill: #fffaf0;
}
.c {
  fill: none;
  stroke: var(--mark-line);
  stroke-width: 3;
  stroke-linecap: round;
  stroke-linejoin: round;
}
.stroke-a {
  stroke: var(--mark-2);
  stroke-width: 3.6;
}
</style>
