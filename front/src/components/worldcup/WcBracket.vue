<script setup>
import { computed } from 'vue'
import { HERO_IMAGE, validImage } from '@/utils/worldcup'

// 대진표: 라운드별 열에 경기를 쌓음. 승자는 강조, 아직 정해지지 않은 자리는 '미정'
const props = defineProps({ bracket: { type: Array, default: () => [] } })

const champion = computed(() => {
  const final = props.bracket.at(-1)?.matches[0]
  return final?.winnerId ? [final.left, final.right].find((e) => e?.contentId === final.winnerId) : null
})
const result = (entry, winnerId) => (winnerId ? (winnerId === entry.contentId ? 'is-win' : 'is-lose') : '')
</script>

<template>
  <p v-if="!bracket.length" class="wc-note">대진표 정보가 없어요.</p>
  <div v-else class="wc-bracket" :style="{ '--cols': bracket.length + 1 }">
    <div v-for="round in bracket" :key="round.label" class="wc-bracket-round">
      <h3>{{ round.label }}</h3>
      <div class="wc-bracket-games">
        <div v-for="(m, i) in round.matches" :key="i" class="wc-bracket-game" :class="{ 'is-current': m.current }">
          <template v-for="(entry, side) in [m.left, m.right]" :key="side">
            <span v-if="entry" class="wc-slot" :class="result(entry, m.winnerId)" :title="entry.title">
              <img class="wc-slot-thumb" :src="validImage(entry.image) || HERO_IMAGE" alt="" loading="lazy" />
              <span class="wc-slot-name">{{ entry.title }}</span>
            </span>
            <span v-else class="wc-slot is-empty"><span class="wc-slot-thumb" aria-hidden="true"></span><span class="wc-slot-name">미정</span></span>
          </template>
        </div>
      </div>
    </div>
    <div class="wc-bracket-round wc-bracket-champion">
      <h3>우승</h3>
      <div class="wc-bracket-games">
        <div class="wc-bracket-game">
          <span v-if="champion" class="wc-slot is-win" :title="champion.title">
            <img class="wc-slot-thumb" :src="validImage(champion.image) || HERO_IMAGE" alt="" loading="lazy" />
            <span class="wc-slot-name">🏆 {{ champion.title }}</span>
          </span>
          <span v-else class="wc-slot is-empty"><span class="wc-slot-thumb" aria-hidden="true"></span><span class="wc-slot-name">?</span></span>
        </div>
      </div>
    </div>
  </div>
</template>
