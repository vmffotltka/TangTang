<script setup>
import { computed } from 'vue'
import { CHARGE_ICON_PATH, CHARGER_GROUP_LABELS, CHARGER_GROUP_ORDER, chargerGroup, formatUpdatedAgo, isSlowCharger } from '@/utils/charger'

/** 충전소 카드: 지금 충전 가능 수, 상태 막대, 주소 · 이용시간 · 주차 · 운영기관, 충전기 목록, 길찾기 */
const props = defineProps({
  station: { type: Object, required: true },
  small: { type: Boolean, default: false },
})
defineEmits(['close'])

// 카드 안 작은 아이콘 (16x16, 선 아이콘)
const ICONS = {
  addr: '<path d="M8 1.5a4.75 4.75 0 0 0-4.75 4.75c0 3.4 4.75 8.25 4.75 8.25s4.75-4.85 4.75-8.25A4.75 4.75 0 0 0 8 1.5z" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round"/><circle cx="8" cy="6.25" r="1.75" fill="currentColor"/>',
  time: '<circle cx="8" cy="8" r="6.25" fill="none" stroke="currentColor" stroke-width="1.4"/><path d="M8 4.75V8l2.25 1.5" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>',
  parking: '<rect x="2.25" y="2.25" width="11.5" height="11.5" rx="3" fill="none" stroke="currentColor" stroke-width="1.4"/><path d="M6.5 11.25v-6.5h2.25a1.9 1.9 0 0 1 0 3.8H6.5" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>',
  call: '<path d="M5.6 2.25 3.9 2 2.4 3.5c.2 5.4 4.7 9.9 10.1 10.1l1.5-1.5-.25-1.7-2.6-1-1.3 1.3a7.2 7.2 0 0 1-3.45-3.45l1.3-1.3z" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round"/>',
  warn: '<path d="M8 2.25 1.75 13.25h12.5z" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round"/><path d="M8 6.5v3" stroke="currentColor" stroke-width="1.4" stroke-linecap="round"/><circle cx="8" cy="11.4" r=".8" fill="currentColor"/>',
  route: '<path d="M8 1.75 14.25 8 8 14.25 1.75 8z" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round"/><path d="M6.25 10V8.4c0-.5.4-.9.9-.9h2.6M8.6 6l1.6 1.5-1.6 1.5" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>',
}

const counts = computed(() => {
  const result = Object.fromEntries(CHARGER_GROUP_ORDER.map((g) => [g, 0]))
  props.station.chargers.forEach((c) => (result[chargerGroup(c.stat)] += 1))
  return result
})
const groups = computed(() => CHARGER_GROUP_ORDER.filter((g) => counts.value[g] > 0))
const fast = computed(() => props.station.chargers.filter((c) => !isSlowCharger(c.type)).length)
const slow = computed(() => props.station.total - fast.value)
const latest = computed(() => props.station.chargers.map((c) => c.statUpdDt).filter(Boolean).sort().at(-1) ?? '')
const tel = computed(() => (props.station.busiCall || '').replace(/[^\d+]/g, ''))
// 충전 가능한 것부터, 같은 상태끼리는 충전기 번호 순
const chargers = computed(() =>
  [...props.station.chargers].sort(
    (a, b) =>
      CHARGER_GROUP_ORDER.indexOf(chargerGroup(a.stat)) - CHARGER_GROUP_ORDER.indexOf(chargerGroup(b.stat)) ||
      a.chgerId.localeCompare(b.chgerId),
  ),
)
const routeUrl = computed(
  () => `https://map.kakao.com/link/to/${encodeURIComponent(props.station.statNm)},${props.station.lat},${props.station.lng}`,
)
</script>

<template>
  <article class="map-info charger-card" :class="[station.available > 0 ? 'is-available' : 'is-busy', { 'is-small': small }]"
    :aria-label="`${station.statNm} 충전소 정보`">
    <header class="charger-card-head">
      <span class="charger-card-badge" aria-hidden="true"><svg viewBox="0 0 16 16" fill="currentColor"><path :d="CHARGE_ICON_PATH" /></svg></span>
      <div class="charger-card-title">
        <strong :title="station.statNm">{{ station.statNm }}</strong>
        <span>{{ [fast && `급속 ${fast}`, slow && `완속 ${slow}`].filter(Boolean).join(' · ') }} · 총 {{ station.total }}대</span>
      </div>
      <button type="button" class="btn-close btn-close-white" aria-label="충전소 정보 닫기" @click="$emit('close')"></button>
    </header>

    <section class="charger-card-status" aria-label="충전기 상태">
      <div class="charger-card-now">
        <span class="charger-card-now-label">{{ station.available > 0 ? '지금 충전 가능' : '지금은 모두 사용 중' }}</span>
        <span class="charger-card-now-count"><b>{{ station.available }}</b> / {{ station.total }}대</span>
      </div>
      <div class="charger-bar" role="img" :aria-label="groups.map((g) => `${CHARGER_GROUP_LABELS[g]} ${counts[g]}대`).join(', ')">
        <span v-for="g in groups" :key="g" class="charger-bar-seg" :class="`is-${g}`" :style="{ flex: counts[g] }"
          :title="`${CHARGER_GROUP_LABELS[g]} ${counts[g]}대`"></span>
      </div>
      <div class="charger-legends">
        <span v-for="g in groups" :key="g" class="charger-legend" :class="`is-${g}`"><i aria-hidden="true"></i>{{ CHARGER_GROUP_LABELS[g] }} {{ counts[g] }}</span>
      </div>
    </section>

    <dl class="charger-card-info">
      <div>
        <svg class="charger-card-ico" viewBox="0 0 16 16" aria-hidden="true" v-html="ICONS.addr"></svg>
        <dd>{{ station.addr || '주소 정보 없음' }}<span v-if="station.location" class="charger-card-muted"> · {{ station.location }}</span></dd>
      </div>
      <div>
        <svg class="charger-card-ico" viewBox="0 0 16 16" aria-hidden="true" v-html="ICONS.time"></svg>
        <dd>{{ station.useTime || '이용시간 정보 없음' }}</dd>
      </div>
      <div>
        <svg class="charger-card-ico" viewBox="0 0 16 16" aria-hidden="true" v-html="ICONS.parking"></svg>
        <dd>
          <span v-if="station.parkingFree" class="charger-chip is-free">주차 무료</span>
          <span v-else class="charger-chip">주차 유료 · 정보 없음</span>
        </dd>
      </div>
      <div>
        <svg class="charger-card-ico" viewBox="0 0 16 16" aria-hidden="true" v-html="ICONS.call"></svg>
        <dd>{{ station.busiNm || '운영기관 정보 없음' }}<template v-if="tel"> · <a :href="`tel:${tel}`">{{ station.busiCall }}</a></template></dd>
      </div>
      <div v-if="station.limitDetail">
        <svg class="charger-card-ico" viewBox="0 0 16 16" aria-hidden="true" v-html="ICONS.warn"></svg>
        <dd><span class="charger-card-warn">{{ station.limitDetail }}</span></dd>
      </div>
    </dl>

    <div class="charger-card-list-head">충전기 {{ station.total }}대</div>
    <ul class="charger-card-list">
      <li v-for="c in chargers" :key="c.chgerId" class="charger-row" :class="`is-${chargerGroup(c.stat)}`">
        <span class="charger-row-no">{{ c.chgerId }}</span>
        <span class="charger-row-main">
          <b>{{ c.typeName }}</b>
          <span>{{ isSlowCharger(c.type) ? '완속' : '급속' }}{{ c.output ? ` · ${c.output}kW` : '' }}</span>
        </span>
        <span class="charger-row-stat">{{ c.statName }}</span>
      </li>
    </ul>

    <footer class="charger-card-foot">
      <span class="charger-card-muted">{{ latest ? `${formatUpdatedAgo(latest)} 갱신 · ` : '' }}한국환경공단</span>
      <a class="btn btn-sm btn-primary charger-card-route" target="_blank" rel="noopener" :href="routeUrl">
        <svg class="charger-card-ico" viewBox="0 0 16 16" aria-hidden="true" v-html="ICONS.route"></svg>길찾기
      </a>
    </footer>
  </article>
</template>
