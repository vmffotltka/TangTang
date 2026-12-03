<script setup>
import { ref, watch } from 'vue'
import { fetchCurrentWeather, fetchForecast, fetchSunTimes } from '@/api/weather'
import { toDateString } from '@/utils/format'
import { describeWeather, formatRelativeDay, formatTemp } from '@/utils/weather'

// 상세보기 날씨: 현재 날씨 + 일출 · 일몰 + 3일 예보 (하나가 실패해도 나머지는 표시)
const props = defineProps({ lat: { type: Number, required: true }, lng: { type: Number, required: true } })

const loading = ref(true)
const now = ref(null)
const sun = ref(null)
const days = ref([])

watch(
  () => [props.lat, props.lng],
  async ([lat, lng]) => {
    loading.value = true
    const [n, f, s] = await Promise.allSettled([fetchCurrentWeather(lat, lng), fetchForecast(lat, lng), fetchSunTimes(lat, lng, toDateString())])
    if (props.lat !== lat || props.lng !== lng) return
    now.value = n.status === 'fulfilled' && n.value.temp !== null ? n.value : null
    sun.value = s.status === 'fulfilled' ? s.value : null
    days.value = f.status === 'fulfilled' ? Object.entries(f.value.daily).slice(0, 4) : []
    loading.value = false
  },
  { immediate: true },
)
</script>

<template>
  <div class="detail-weather">
    <div v-if="loading" class="skeleton skeleton-block mb-0"></div>
    <template v-else>
      <div class="weather-now">
        <div class="d-flex align-items-center gap-3">
          <template v-if="now">
            <span class="weather-now-icon" aria-hidden="true">{{ describeWeather(now)[1] }}</span>
            <div>
              <div class="weather-now-temp">{{ formatTemp(now.temp) }}<span>{{ describeWeather(now)[0] }}</span></div>
              <div class="weather-now-meta">습도 {{ now.humidity ?? '-' }}% · 바람 {{ now.wind ?? '-' }}m/s · 지금</div>
            </div>
          </template>
          <p v-else class="text-secondary mb-0">현재 날씨를 불러오지 못했습니다.</p>
        </div>
        <div class="weather-sun">
          <template v-if="sun">
            <span class="sun-pill"><span aria-hidden="true">🌅</span>일출 <strong>{{ sun.sunrise }}</strong></span>
            <span class="sun-pill"><span aria-hidden="true">🌇</span>일몰 <strong>{{ sun.sunset }}</strong></span>
            <span class="weather-now-meta">{{ sun.location }} 기준</span>
          </template>
          <span v-else class="weather-now-meta">일출·일몰 정보 없음</span>
        </div>
      </div>
      <ul v-if="days.length" class="weather-days list-unstyled mb-0">
        <li v-for="[date, day] in days" :key="date">
          <span class="weather-day-name">{{ formatRelativeDay(date) }}</span>
          <span class="weather-day-icon" aria-hidden="true">{{ describeWeather(day)[1] }}</span>
          <span class="visually-hidden">{{ describeWeather(day)[0] }}</span>
          <span class="weather-day-temp"><span class="text-primary">{{ formatTemp(day.min) }}</span> / <span class="text-danger">{{ formatTemp(day.max) }}</span></span>
          <span class="weather-day-pop">💧 {{ day.pop }}%</span>
        </li>
      </ul>
      <p v-else class="small text-secondary mb-0">예보를 불러오지 못했습니다.</p>
    </template>
  </div>
</template>
