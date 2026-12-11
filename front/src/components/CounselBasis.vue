<template>
  <div class="counsel-basis">
    <span class="basis-label">법령·판례 연동 준비 중</span>
    <p>
      현재는 입력한 사건 기록을 바탕으로 상담합니다. 공식 법률 자료의 검색과
      출처 표시는 준비 중입니다.
    </p>
  </div>
</template>
<style scoped>
.counsel-basis {
  display: grid;
  gap: 7px;
  font-size: 0.72rem;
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
  font-size: 0.63rem;
  font-weight: 550;
}
</style>
