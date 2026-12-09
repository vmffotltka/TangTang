package com.ssafy.enjoytrip.model.service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import java.util.concurrent.ConcurrentHashMap;

import org.springframework.stereotype.Service;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.external.WeatherApiClient;
import com.ssafy.enjoytrip.model.dao.WeatherDao;
import com.ssafy.enjoytrip.model.dto.WeatherDto;
import com.ssafy.enjoytrip.util.GeoUtil;
import com.ssafy.enjoytrip.util.WeatherGrid;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 날씨 (F111) · 일출/일몰 (F113)
 * - 예보: 격자별로 발표 시각이 바뀌었을 때만 기상청을 호출해 weather_forecast 에 저장, 응답은 DB 에서
 * - 현재 날씨: 매시 정각 기준으로 weather_nowcast 갱신
 * - 일출·일몰: 날짜별 값이 바뀌지 않으므로 sun_time 에 한 번 저장하면 계속 사용
 * 트랜잭션: 저장은 모두 upsert 한 문장(그 자체로 원자적)이고, 외부 API 를 기다리는 동안 DB 연결을 잡지 않도록 쓰지 않음
 * 같은 격자를 동시에 갱신하지 않도록 격자별로 잠금 (Spring 빈은 싱글턴이라 locks 를 모든 요청이 공유)
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class WeatherServiceImpl implements WeatherService {

	private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
	private static final DateTimeFormatter COMPACT_DATE = DateTimeFormatter.BASIC_ISO_DATE;
	private static final DateTimeFormatter COMPACT_TIME = DateTimeFormatter.ofPattern("HHmm");

	private final WeatherDao weatherDao;
	private final WeatherApiClient weatherApi;
	private final Map<String, Object> locks = new ConcurrentHashMap<>();

	/* ---------- 예보 ---------- */

	@Override
	public Map<String, WeatherDto.Daily> getForecast(double lat, double lng) {
		WeatherGrid.Grid g = grid(lat, lng);
		ZonedDateTime now = ZonedDateTime.now(SEOUL);
		LocalDateTime base = WeatherGrid.forecastBase(now);

		synchronized (lock("fcst", g)) {
			LocalDateTime saved = weatherDao.getForecastBase(g.nx(), g.ny());
			if (saved == null || saved.isBefore(base)) {
				try {
					List<JsonNode> items = weatherApi.kma("getVilageFcst", Map.of(
							"base_date", base.format(COMPACT_DATE), "base_time", base.format(COMPACT_TIME),
							"nx", String.valueOf(g.nx()), "ny", String.valueOf(g.ny()), "numOfRows", "1500"));
					Map<LocalDate, WeatherDto.Daily> daily = summarizeForecast(items);
					if (!daily.isEmpty()) weatherDao.upsertForecast(g.nx(), g.ny(), base, daily);
				} catch (ServiceException e) {
					if (saved == null) throw e;
					log.warn("단기예보 갱신 실패, 저장된 예보로 응답: {}", e.getMessage());
				}
			}
		}
		return weatherDao.listForecast(g.nx(), g.ny(), now.toLocalDate());
	}

	/**
	 * 단기예보 항목들 → 날짜별 요약 (예전 weather.js 의 fetchForecast 와 같은 규칙)
	 * - 최저/최고: TMN/TMX, 없으면(이미 지난 시각) 남은 시간의 TMP 로
	 * - 대표 날씨: 낮(9~18시)에 비/눈이 있으면 그 시각, 없으면 정오에 가장 가까운 시각의 하늘상태
	 * - 강수확률: 그날 최대값
	 * - 예보 범위 끝에 다음 날 0시만 섞여 오는 경우가 있어, 최저/최고기온이 없는 날은 제외 (첫날은 예외)
	 */
	public static Map<LocalDate, WeatherDto.Daily> summarizeForecast(List<JsonNode> items) {
		class Day {
			final List<Double> temps = new ArrayList<>();
			Double tmn;
			Double tmx;
			int pop;
			final TreeMap<Integer, Integer[]> hours = new TreeMap<>(); // 시 → [sky, pty]
		}
		Map<String, Day> days = new LinkedHashMap<>();
		for (JsonNode item : items) {
			String category = item.path("category").asText();
			String date = item.path("fcstDate").asText();
			String time = item.path("fcstTime").asText();
			if (date.length() != 8 || time.length() < 2) continue;
			Day day = days.computeIfAbsent(date, d -> new Day());
			int hour = Integer.parseInt(time.substring(0, 2));
			Double value = number(item.path("fcstValue").asText());
			if (value == null) continue;
			switch (category) {
			case "TMP" -> day.temps.add(value);
			case "TMN" -> day.tmn = value;
			case "TMX" -> day.tmx = value;
			case "POP" -> day.pop = Math.max(day.pop, value.intValue());
			case "SKY" -> day.hours.computeIfAbsent(hour, h -> new Integer[2])[0] = value.intValue();
			case "PTY" -> day.hours.computeIfAbsent(hour, h -> new Integer[2])[1] = value.intValue();
			default -> {
			}
			}
		}

		Map<LocalDate, WeatherDto.Daily> daily = new LinkedHashMap<>();
		int index = 0;
		for (Map.Entry<String, Day> e : days.entrySet()) {
			Day day = e.getValue();
			if (index++ > 0 && day.tmn == null && day.tmx == null) continue;
			Integer rainHour = day.hours.entrySet().stream()
					.filter(h -> h.getKey() >= 9 && h.getKey() <= 18 && h.getValue()[1] != null && h.getValue()[1] > 0)
					.map(Map.Entry::getKey).findFirst().orElse(null);
			Integer noon = day.hours.keySet().stream().min(Comparator.comparingInt(h -> Math.abs(h - 12))).orElse(null);
			Integer repHour = rainHour != null ? rainHour : noon;
			Integer[] rep = repHour == null ? null : day.hours.get(repHour); // 하늘상태가 하나도 없는 날
			Double min = day.tmn != null ? day.tmn : day.temps.stream().min(Double::compare).orElse(null);
			Double max = day.tmx != null ? day.tmx : day.temps.stream().max(Double::compare).orElse(null);
			daily.put(LocalDate.parse(e.getKey(), COMPACT_DATE), new WeatherDto.Daily(min, max,
					rep == null ? null : rep[0], rep == null || rep[1] == null ? 0 : rep[1], day.pop));
		}
		return daily;
	}

	/* ---------- 현재 날씨 ---------- */

	@Override
	public WeatherDto.Current getCurrent(double lat, double lng) {
		WeatherGrid.Grid g = grid(lat, lng);
		ZonedDateTime now = ZonedDateTime.now(SEOUL);
		LocalDateTime base = WeatherGrid.nowcastBase(now);

		synchronized (lock("ncst", g)) {
			WeatherDao.Nowcast saved = weatherDao.getNowcast(g.nx(), g.ny());
			if (saved == null || saved.baseTime().isBefore(base)) {
				try {
					List<JsonNode> items = weatherApi.kma("getUltraSrtNcst", Map.of(
							"base_date", base.format(COMPACT_DATE), "base_time", base.format(COMPACT_TIME),
							"nx", String.valueOf(g.nx()), "ny", String.valueOf(g.ny()), "numOfRows", "10"));
					if (!items.isEmpty()) {
						Double pty = observed(items, "PTY");
						Integer sky = ultraForecastSky(g, now);
						if (sky == null) sky = weatherDao.getForecastSky(g.nx(), g.ny(), now.toLocalDate());
						weatherDao.saveNowcast(g.nx(), g.ny(), base, new WeatherDto.Current(observed(items, "T1H"),
								observed(items, "REH"), observed(items, "WSD"), pty == null ? 0 : pty.intValue(), sky));
					}
				} catch (ServiceException e) {
					if (saved == null) throw e;
					log.warn("초단기실황 갱신 실패, 저장된 날씨로 응답: {}", e.getMessage());
				}
			}
		}
		WeatherDao.Nowcast nowcast = weatherDao.getNowcast(g.nx(), g.ny());
		if (nowcast == null) throw ServiceException.notFound("현재 날씨 정보가 아직 없습니다.");
		return nowcast.current();
	}

	// 실황에는 하늘상태가 없어 초단기예보의 가장 가까운 시각 값을 씀 (실패하면 null)
	private Integer ultraForecastSky(WeatherGrid.Grid g, ZonedDateTime now) {
		LocalDateTime base = WeatherGrid.ultraForecastBase(now);
		try {
			return weatherApi.kma("getUltraSrtFcst", Map.of(
					"base_date", base.format(COMPACT_DATE), "base_time", base.format(COMPACT_TIME),
					"nx", String.valueOf(g.nx()), "ny", String.valueOf(g.ny()), "numOfRows", "60"))
					.stream().filter(i -> "SKY".equals(i.path("category").asText()))
					.min(Comparator.comparing(i -> i.path("fcstDate").asText() + i.path("fcstTime").asText()))
					.map(i -> number(i.path("fcstValue").asText())).map(Double::intValue).orElse(null);
		} catch (ServiceException e) {
			return null;
		}
	}

	private static Double observed(List<JsonNode> items, String category) {
		return items.stream().filter(i -> category.equals(i.path("category").asText()))
				.map(i -> number(i.path("obsrValue").asText())).filter(v -> v != null).findFirst().orElse(null);
	}

	/* ---------- 일출 · 일몰 ---------- */

	@Override
	public WeatherDto.Sun getSunTime(double lat, double lng, String date) {
		if (!GeoUtil.inKorea(lat, lng)) throw ServiceException.badRequest("위치가 국내 범위를 벗어났습니다.");
		LocalDate day;
		try {
			day = LocalDate.parse(date);
		} catch (DateTimeParseException | NullPointerException e) {
			throw ServiceException.badRequest("날짜가 올바르지 않습니다.");
		}
		LocalDate today = LocalDate.now(SEOUL);
		if (day.isBefore(today.minusYears(1)) || day.isAfter(today.plusYears(2))) {
			throw ServiceException.badRequest("일출·일몰은 1년 전부터 2년 뒤까지 볼 수 있습니다.");
		}

		// 관측 지점이 수십 km 간격이라 좌표를 소수 둘째 자리(약 1km)로 묶어 저장
		BigDecimal latKey = BigDecimal.valueOf(lat).setScale(2, RoundingMode.HALF_UP);
		BigDecimal lngKey = BigDecimal.valueOf(lng).setScale(2, RoundingMode.HALF_UP);
		WeatherDto.Sun saved = weatherDao.getSunTime(latKey, lngKey, day);
		if (saved != null) return saved;

		WeatherApiClient.RiseSet r = weatherApi.riseSet(day, latKey.doubleValue(), lngKey.doubleValue());
		WeatherDto.Sun sun = new WeatherDto.Sun(r.location(), toClock(r.sunrise()), toClock(r.sunset()));
		weatherDao.saveSunTime(latKey, lngKey, day, sun);
		return sun;
	}

	// '0649' → '06:49' (값이 없으면 '-')
	private static String toClock(String hhmm) {
		return hhmm != null && hhmm.matches("^\\d{4}.*") ? hhmm.substring(0, 2) + ":" + hhmm.substring(2, 4) : "-";
	}

	/* ---------- 공통 ---------- */

	private static WeatherGrid.Grid grid(double lat, double lng) {
		if (!GeoUtil.inKorea(lat, lng)) throw ServiceException.badRequest("위치가 국내 범위를 벗어났습니다.");
		return WeatherGrid.toGrid(lat, lng);
	}

	private Object lock(String kind, WeatherGrid.Grid g) {
		return locks.computeIfAbsent(kind + "." + g.nx() + "." + g.ny(), k -> new Object());
	}

	private static Double number(String text) {
		try {
			return Double.valueOf(text.trim());
		} catch (NumberFormatException | NullPointerException e) {
			return null;
		}
	}
}
