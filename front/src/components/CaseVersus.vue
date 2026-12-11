<script setup>
defineProps({ plaintiff: String, defendant: String });
</script>

<template>
  <div class="case-versus" role="group" aria-label="재판의 양측">
    <div v-reveal="{ from: 'left', index: 1 }" class="versus-party plaintiff">
      <span>원고 측</span><strong>{{ plaintiff || "원고" }}</strong>
    </div>
    <div v-reveal="3" class="versus-divider" aria-hidden="true">
      <span class="versus-emblem">VS</span>
    </div>
    <div v-reveal="{ from: 'right', index: 1 }" class="versus-party defendant">
      <span>피고 측</span><strong>{{ defendant || "응답 대기" }}</strong>
    </div>
  </div>
</template>

<style scoped>
.case-versus {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 74px minmax(0, 1fr);
  align-items: center;
  max-width: 730px;
  margin-top: 28px;
}
.versus-party {
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 4px;
  padding: 16px 22px;
  border: 1px solid #c5d3ca45;
  border-radius: 5px;
  box-shadow: inset 0 1px 0 #ffffff0d;
  background: linear-gradient(115deg, #789c8426, #193f2f40);
}
.versus-party > span {
  font-size: 0.78rem;
  font-weight: 600;
  color: #c0d0c5;
}
.versus-party strong {
  font-size: 1.14rem;
  font-weight: 700;
  color: #f2f6f3;
  overflow-wrap: anywhere;
}
.defendant {
  text-align: right;
  background: linear-gradient(115deg, #bbc9c114, #dbe3de26);
  border-color: #d2dbd352;
}
.defendant > span {
  color: #d6ded8;
}
.versus-divider {
  display: grid;
  place-items: center;
  position: relative;
}
.versus-divider::before {
  content: "";
  position: absolute;
  left: 0;
  right: 0;
  height: 1px;
  background: linear-gradient(90deg, #bdcfc540, #ecf2ed99, #bdcfc540);
}
.versus-emblem {
  position: relative;
  display: grid;
  place-items: center;
  width: 40px;
  height: 40px;
  border-radius: 50%;
  border: 1px solid #b2c0b7;
  background: var(--metal-grain), var(--metal-silver);
  box-shadow:
    var(--metal-inset),
    0 3px 12px #0002;
  color: var(--ink);
  font-size: 0.82rem;
  font-weight: 800;
  letter-spacing: 0.02em;
}
@media (max-width: 640px) {
  .case-versus {
    grid-template-columns: minmax(0, 1fr) 48px minmax(0, 1fr);
    margin-top: 23px;
  }
  .versus-party {
    padding: 12px;
  }
  .versus-party strong {
    font-size: 0.98rem;
  }
  .versus-emblem {
    width: 32px;
    height: 32px;
    font-size: 0.7rem;
  }
}
</style>
