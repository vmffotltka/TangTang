<script setup>
/** 법정 캐릭터 - J 판사 · P 원고 측 변호사 · D 피고 측 변호사. 말할 때 입과 팔이 움직입니다. */
defineProps({
  role: { type: String, required: true },
  talking: Boolean,
  /** idle | point(반박할 때 가리킴) | win | lose */
  pose: { type: String, default: "idle" },
});
</script>
<template>
  <svg
    viewBox="0 0 200 200"
    aria-hidden="true"
    :class="['character', `role-${role}`, `pose-${pose}`, { talking }]"
  >
    <g class="figure">
      <!-- 머리 뒤쪽 -->
      <g v-if="role === 'J'" class="wig">
        <path d="M55 82c-9-44 22-64 45-64s54 20 45 64l5 37H50Z" />
        <circle
          v-for="(p, i) in [
            [53, 72],
            [49, 92],
            [51, 112],
            [147, 72],
            [151, 92],
            [149, 112],
          ]"
          :key="i"
          :cx="p[0]"
          :cy="p[1]"
          r="12"
        />
      </g>
      <path
        v-else-if="role === 'D'"
        class="hair"
        d="M56 112c-11-62 12-92 44-92s55 30 44 92c-8 8-20 6-24-2H80c-4 8-16 10-24 2Z"
      />
      <!-- 몸 -->
      <path class="body" d="M22 200c2-42 24-62 56-66h44c32 4 54 24 56 66Z" />
      <path class="neck" d="M86 112h28v22c-4 10-24 10-28 0Z" />
      <template v-if="role === 'J'">
        <path
          class="trim"
          d="M74 134 88 200H76L62 138ZM126 134l-14 66h12l14-62Z"
        />
        <path class="shirt" d="M88 136h24l5 34-17 8-17-8Z" />
        <path class="fold" d="M94 146v20M100 146v24M106 146v20" />
      </template>
      <template v-else>
        <path class="shirt" d="M80 134h40l-20 48Z" />
        <path class="tie" d="m95 138h10l-2 9 5 28-8 12-8-12 5-28Z" />
        <path
          class="lapel"
          d="M78 133 100 184 84 200 62 140ZM122 133l-22 51 16 16 22-60Z"
        />
      </template>
      <!-- 얼굴 -->
      <g class="face">
        <circle class="skin" cx="63" cy="84" r="8" />
        <circle class="skin" cx="137" cy="84" r="8" />
        <path
          class="skin"
          d="M64 74c0-30 16-42 36-42s36 12 36 42c0 32-16 50-36 50S64 106 64 74Z"
        />
        <g class="cheeks">
          <ellipse cx="76" cy="97" rx="7" ry="4" />
          <ellipse cx="124" cy="97" rx="7" ry="4" />
        </g>
        <g class="brows">
          <path d="M77 71q7-5 14-1M109 70q7-4 14 1" />
        </g>
        <g class="eyes">
          <ellipse cx="85" cy="83" rx="3.8" ry="5" />
          <ellipse cx="115" cy="83" rx="3.8" ry="5" />
        </g>
        <path class="nose" d="M100 88q4 6-1 7" />
        <path v-if="!talking" class="smile" d="M91 106q9 7 18 0" />
        <ellipse v-else class="mouth" cx="100" cy="107" rx="8" ry="6" />
        <g v-if="role === 'D'" class="glasses">
          <circle cx="85" cy="83" r="12" />
          <circle cx="115" cy="83" r="12" />
          <path d="M97 82q3-3 6 0" />
        </g>
      </g>
      <!-- 머리 앞쪽 -->
      <path
        v-if="role === 'J'"
        class="wig front"
        d="M62 78c-3-34 14-54 38-54s41 20 38 54c-5-19-14-27-38-27s-33 8-38 27Z"
      />
      <path
        v-else-if="role === 'P'"
        class="hair"
        d="M60 80c-8-40 12-62 42-62 34 0 46 24 38 62-3-12-7-20-13-25-16 4-36 2-50-8-6 8-13 18-17 33Z"
      />
      <path
        v-else
        class="hair"
        d="M62 84c-4-40 12-58 38-58s42 18 38 58c-4-16-10-26-20-32-14 10-34 12-46 10-5 6-8 13-10 22Z"
      />
      <!-- 팔 -->
      <g class="arm">
        <path class="sleeve" d="M150 190q2-32 16-50l16 9q-8 22-8 48Z" />
        <path
          class="skin"
          d="M166 142c-3-9 0-17 6-19l4-17c1-4 7-3 7 1l-1 17c6 3 7 13 1 22Z"
        />
      </g>
      <g v-if="pose === 'win'" class="sparkles">
        <path
          d="m30 46 4 10 10 4-10 4-4 10-4-10-10-4 10-4ZM172 24l3 8 8 3-8 3-3 8-3-8-8-3 8-3Z"
        />
      </g>
      <path
        v-if="pose === 'lose'"
        class="sweat"
        d="M146 48c5 8 7 11 7 15a7 7 0 0 1-14 0c0-4 2-7 7-15Z"
      />
    </g>
  </svg>
</template>
<style scoped>
.character {
  display: block;
  width: 100%;
  overflow: visible;
  --skin: #efd3bb;
  --hair: #33403a;
  --suit: #4c7a68;
  --suit-dark: #37604f;
  --tie: var(--gold);
}
.role-D {
  --skin: #f3dcc8;
  --hair: #232b28;
  --suit: #a2aeaa;
  --suit-dark: #7f8d88;
  --tie: #23493b;
}
.role-J {
  --skin: #ecccb2;
  --suit: #24382f;
  --suit-dark: #24382f;
}
.figure {
  transform-origin: 100px 200px;
  animation: breathe 3.6s ease-in-out infinite;
}
.role-D .figure {
  animation-delay: -1.3s;
}
.talking .figure {
  animation: chatter 0.62s ease-in-out infinite alternate;
}
.skin,
.neck {
  fill: var(--skin);
}
.neck {
  filter: brightness(0.91);
}
.hair {
  fill: var(--hair);
}
.wig {
  fill: #eef1ec;
}
.wig circle {
  stroke: #cbd3cc;
  stroke-width: 2;
}
.wig.front {
  fill: #f9faf6;
  stroke: #d5dcd5;
  stroke-width: 1.5;
}
.body,
.sleeve {
  fill: var(--suit);
}
.lapel {
  fill: var(--suit-dark);
}
.trim {
  fill: var(--gold);
}
.shirt {
  fill: #fbfcf9;
}
.fold {
  stroke: #ccd4ce;
  stroke-width: 2;
  fill: none;
}
.tie {
  fill: var(--tie);
}
.cheeks {
  fill: #e0987f;
  opacity: 0.35;
}
.brows,
.nose,
.smile {
  fill: none;
  stroke: #4a3c33;
  stroke-width: 2.8;
  stroke-linecap: round;
}
.role-J .brows {
  stroke: #a9aea6;
  stroke-width: 4;
}
.nose {
  stroke-width: 2;
  opacity: 0.4;
}
.eyes {
  fill: #26302b;
  transform-origin: 100px 83px;
  animation: blink 4.4s infinite;
}
.role-D .eyes {
  animation-delay: -1.7s;
}
.role-J .eyes {
  animation-delay: -3s;
}
.glasses {
  fill: #ffffff2e;
  stroke: #8d7649;
  stroke-width: 2.6;
}
.mouth {
  fill: #823f37;
  transform-origin: 100px 107px;
  animation: talk 0.28s ease-in-out infinite alternate;
}
.brows {
  transition: transform 0.25s var(--ease);
}
.talking .brows {
  transform: translateY(-3px);
}
.arm {
  opacity: 0;
  transform: translateY(46px) rotate(14deg);
  transform-origin: 160px 190px;
  transition:
    transform 0.4s var(--ease),
    opacity 0.2s;
}
.talking .arm,
.pose-win .arm {
  opacity: 1;
  transform: none;
}
.pose-point.talking .arm {
  transform: rotate(-16deg) scale(1.06);
}
/* 오른쪽에 서는 피고 측은 가운데를 보고 손을 듭니다. */
.role-D .arm {
  transform: translate(200px, 46px) scaleX(-1);
  transform-origin: 0 0;
}
.role-D.talking .arm,
.role-D.pose-win .arm {
  transform: translate(200px, 0) scaleX(-1);
}
.role-D.pose-point.talking .arm {
  transform: translate(196px, -8px) scale(-1.06, 1.06);
}
.pose-win .figure {
  animation: hop 0.55s var(--ease) infinite alternate;
}
.pose-lose .brows {
  transform: translateY(3px);
}
.pose-lose .smile {
  transform: translateY(213px) scaleY(-1);
}
.sparkles {
  fill: var(--gold-2);
  transform-origin: center;
  animation: twinkle 0.8s ease-in-out infinite alternate;
}
.sweat {
  fill: #b9d4d6;
}
@keyframes breathe {
  50% {
    transform: scaleY(1.012);
  }
}
@keyframes chatter {
  from {
    transform: rotate(-1.1deg);
  }
  to {
    transform: rotate(1.3deg) translateY(-3px);
  }
}
@keyframes hop {
  to {
    transform: translateY(-9px);
  }
}
@keyframes talk {
  from {
    transform: scaleY(0.35);
  }
  to {
    transform: scaleY(1.1);
  }
}
@keyframes blink {
  0%,
  94%,
  100% {
    transform: none;
  }
  97% {
    transform: scaleY(0.08);
  }
}
@keyframes twinkle {
  from {
    opacity: 0.35;
  }
}
@media (prefers-reduced-motion: reduce) {
  .character * {
    animation: none !important;
    transition: none !important;
  }
}
</style>
