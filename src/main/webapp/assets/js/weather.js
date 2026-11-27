/**
 * 날씨(기상청 단기예보) + 일출·일몰(한국천문연구원 출몰시각)
 * 담당: 현서님 (지도)
 *
 * 서버의 /api/weather/* (WeatherRestController) 가 공공데이터를 받아 DB 에 저장하고 정리된 JSON 으로 응답합니다.
 * (예전에는 브라우저가 원본 응답을 받아 격자 좌표·일별 요약을 직접 계산했습니다 → 서버 WeatherServiceImpl 로 이동)
 * - 단기예보는 오늘부터 3일 뒤까지만 제공됩니다.
 * - 출몰시각은 날짜 제한이 없고, 입력 좌표와 가장 가까운 관측 지점(예: 부산) 기준입니다.
 */

const SKY_TYPES = { 1: ['맑음', '☀️'], 3: ['구름많음', '⛅'], 4: ['흐림', '☁️'] };
const PTY_TYPES = {
  1: ['비', '🌧️'], 2: ['비/눈', '🌨️'], 3: ['눈', '❄️'], 4: ['소나기', '🌦️'],
  5: ['빗방울', '🌦️'], 6: ['빗방울/눈날림', '🌨️'], 7: ['눈날림', '❄️'],
};

/* ---------- 공통 ---------- */

// 같은 요청은 한 번만 보내도록 (한 화면 안에서 여러 카드가 같은 좌표를 물어볼 때)
const weatherRequests = new Map();
function cached(key, loader) {
  if (!weatherRequests.has(key)) {
    const request = loader().catch((e) => {
      weatherRequests.delete(key); // 실패하면 다음에 다시 요청
      throw e;
    });
    weatherRequests.set(key, request);
  }
  return weatherRequests.get(key);
}

// 서버에 보낼 좌표 (소수 넷째 자리 ≈ 10m 면 충분, 같은 관광지 요청을 하나로 묶기 쉬움)
function coord(value) {
  return Number(value).toFixed(4);
}

/* ---------- 기상청 단기예보 ---------- */

// 하늘상태/강수형태 → [설명, 아이콘]
function describeWeather({ sky, pty }) {
  return PTY_TYPES[pty] ?? SKY_TYPES[sky] ?? ['정보 없음', '❔'];
}

// 날짜별 예보 { daily: { 'YYYY-MM-DD': { min, max, sky, pty, pop } } }
function fetchForecast(lat, lng) {
  return cached(`fcst.${coord(lat)}.${coord(lng)}`, () =>
    apiFetch('/api/weather/forecast', { params: { lat: coord(lat), lng: coord(lng) } }));
}

// 현재 날씨 { temp, humidity, wind, pty, sky }
function fetchCurrentWeather(lat, lng) {
  return cached(`ncst.${coord(lat)}.${coord(lng)}`, () =>
    apiFetch('/api/weather/current', { params: { lat: coord(lat), lng: coord(lng) } }));
}

/* ---------- 화면 표시용 ---------- */

function formatTemp(value) {
  return Number.isFinite(value) ? `${Math.round(value)}°` : '-';
}

// 'YYYY-MM-DD' → '10/2(금)'
function formatDayLabel(date) {
  const [y, m, d] = date.split('-').map(Number);
  const weekday = '일월화수목금토'[new Date(y, m - 1, d).getDay()];
  return `${m}/${d}(${weekday})`;
}

// 오늘 기준 '오늘', '내일', '모레', '글피' (그 외는 날짜)
function formatRelativeDay(date) {
  const diff = Math.round((new Date(date) - new Date(toDateString())) / 86400000);
  return ['오늘', '내일', '모레', '글피'][diff] ?? formatDayLabel(date);
}

// 날짜별 예보 한 칸: 아이콘 + 설명 + 최저/최고 + 강수확률
function dailyWeatherHtml(day) {
  const [label, icon] = describeWeather(day);
  return `
    <span class="weather-icon" aria-hidden="true">${icon}</span>
    <span>${label}</span>
    <span class="weather-temp"><span class="text-primary">${formatTemp(day.min)}</span> / <span class="text-danger">${formatTemp(day.max)}</span></span>
    <span class="text-secondary">강수 ${day.pop}%</span>`;
}

/* ---------- 한국천문연구원 출몰시각 ---------- */

// 'YYYY-MM-DD' 날짜의 일출·일몰 { location, sunrise: '06:19', sunset: '18:07' }
function fetchSunTimes(lat, lng, date) {
  // 관측 지점이 수십 km 간격이라 서버도 좌표를 소수 둘째 자리로 묶어 저장합니다.
  return cached(`sun.${Number(lat).toFixed(2)}.${Number(lng).toFixed(2)}.${date}`, () =>
    apiFetch('/api/weather/sun', { params: { lat: coord(lat), lng: coord(lng), date } }));
}
