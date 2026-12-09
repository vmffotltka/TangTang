package com.ssafy.enjoytrip.model.service;

import java.time.Duration;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Consumer;

import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.external.EvChargerClient;
import com.ssafy.enjoytrip.model.dao.ChargerDao;
import com.ssafy.enjoytrip.model.dao.RegionDao;
import com.ssafy.enjoytrip.model.dto.ChargerStationDto;
import com.ssafy.enjoytrip.model.dto.RegionDto;
import com.ssafy.enjoytrip.model.dto.RouteChargerDto;
import com.ssafy.enjoytrip.util.GeoUtil;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 전기차 충전소 (F114)
 * 한국환경공단 충전기 정보를 구군 단위로 받아 ev_charger_station / ev_charger 에 저장하고, 화면에는 DB 에서 조회해 보여줍니다.
 * 충전 상태는 자주 바뀌므로 구군마다 3분이 지나면 다시 받습니다. (API 장애 시에는 마지막으로 저장한 상태를 보여줌)
 *
 * 트랜잭션: 구군 충전소 교체(삭제 → 코드 → 충전소 → 충전기 → 수집 기록)만 TransactionTemplate 으로 한 트랜잭션.
 * - 환경공단 API 를 기다리는 동안에는 DB 연결을 잡지 않음
 * - 같은 클래스 안에서 @Transactional 메서드를 부르면 프록시를 거치지 않아 트랜잭션이 걸리지 않으므로 템플릿을 씀
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class ChargerServiceImpl implements ChargerService {

	private static final Duration REFRESH_AFTER = Duration.ofMinutes(3);
	private static final DateTimeFormatter API_TIME = DateTimeFormatter.ofPattern("yyyyMMddHHmmss");
	/** 여러 행 insert 한 문장에 넣을 행 수 */
	private static final int CHUNK = 500;

	// 강원(51)·전북(52)은 특별자치도 출범으로 바뀐 코드라 충전소 데이터에는 예전 코드로 남아 있을 수 있음
	private static final Map<String, String> OLD_SIDO_CODES = Map.of("51", "42", "52", "45");

	private final RegionDao regionDao;
	private final ChargerDao chargerDao;
	private final PlanService planService;
	private final TransactionTemplate transactionTemplate;
	private final EvChargerClient evCharger;
	// 같은 구군을 동시에 갱신하지 않도록 구군별 잠금
	private final Map<String, Object> locks = new ConcurrentHashMap<>();

	@Override
	public List<ChargerStationDto> listStations(String sidoCode, String gugunCode) {
		if (sidoCode == null || !regionDao.existsSido(sidoCode)) throw ServiceException.badRequest("시도를 선택하세요.");
		if (gugunCode == null || !regionDao.existsGugun(sidoCode, gugunCode)) throw ServiceException.badRequest("구군을 선택하세요.");

		refreshIfStale(sidoCode, gugunCode);
		List<ChargerStationDto> list = chargerDao.listStations(sidoCode, gugunCode);
		list.sort(Comparator.comparingLong(ChargerStationDto::getAvailable).reversed().thenComparing(ChargerStationDto::getStatNm));
		return list;
	}

	@Override
	public List<RouteChargerDto> listRouteChargers(int planId, String memberId) {
		planService.getMyPlan(planId, memberId); // 내 계획인지 확인
		// 여행지가 있는 구군의 충전소를 먼저 DB 에 받아 둠 (지역 코드가 없는 여행코스 등은 이미 저장된 충전소만)
		for (RegionDto region : chargerDao.listPlanRegions(planId)) {
			try {
				refreshIfStale(region.getCode(), region.getName());
			} catch (ServiceException e) {
				log.warn("충전소 갱신 실패 ({}{}): {}", region.getCode(), region.getName(), e.getMessage());
			}
		}
		double dLat = ROUTE_RADIUS / 111_000.0;
		double dLng = ROUTE_RADIUS / 88_000.0; // 위도 33~38도에서 경도 1도 ≈ 88~93km → 넉넉하게
		return chargerDao.findNearPlan(planId, ROUTE_RADIUS, ROUTE_PER_PLACE, dLat, dLng);
	}

	private void refreshIfStale(String sidoCode, String gugunCode) {
		String key = sidoCode + "." + gugunCode;
		synchronized (locks.computeIfAbsent(key, k -> new Object())) {
			LocalDateTime collectedAt = chargerDao.getCollectedAt(sidoCode, gugunCode);
			if (collectedAt != null && collectedAt.isAfter(LocalDateTime.now().minus(REFRESH_AFTER))) return;
			List<ChargerStationDto> fetched;
			try {
				fetched = fetchStations(sidoCode, gugunCode); // 트랜잭션 밖 (외부 API)
			} catch (ServiceException e) {
				if (collectedAt == null) throw e; // 저장된 적도 없으면 오류를 알림
				log.warn("충전소 API 실패, 저장된 상태로 응답: {}", e.getMessage());
				return;
			}
			transactionTemplate.executeWithoutResult(status -> replaceStations(sidoCode, gugunCode, fetched));
		}
	}

	/** 구군의 충전소·충전기를 새로 받은 목록으로 교체 + 수집 기록 (6회차에는 DAO 가 Connection 으로 commit/rollback) */
	void replaceStations(String sidoCode, String gugunCode, List<ChargerStationDto> stations) {
		// 1) 이 구군의 기존 충전소 삭제 (ev_charger 는 ON DELETE CASCADE)
		chargerDao.deleteStations(sidoCode, gugunCode);

		// 2) 코드표에 없는 타입·상태 코드가 오면 FK 를 지키기 위해 먼저 등록
		Set<String> types = new LinkedHashSet<>();
		Set<String> stats = new LinkedHashSet<>();
		List<ChargerDao.ChargerRow> chargers = new ArrayList<>();
		for (ChargerStationDto s : stations) {
			for (ChargerStationDto.Charger c : s.getChargers()) {
				types.add(c.type());
				stats.add(c.stat());
				chargers.add(new ChargerDao.ChargerRow(s.getStatId(), c.chgerId(), c.type(), parseOutput(c.output()), c.stat(),
						parseApiTime(c.statUpdDt())));
			}
		}
		if (!types.isEmpty()) chargerDao.insertTypeCodes(types);
		if (!stats.isEmpty()) chargerDao.insertStatusCodes(stats);

		// 3) 충전소 + 충전기 저장 (다른 구군에 있던 충전소면 이 구군으로 옮기고 충전기를 새로 넣음)
		inChunks(stations, chunk -> {
			chargerDao.upsertStations(sidoCode, gugunCode, chunk);
			chargerDao.deleteChargers(chunk.stream().map(ChargerStationDto::getStatId).toList());
		});
		inChunks(chargers, chargerDao::insertChargers);

		// 4) 수집 기록
		chargerDao.saveCollectLog(sidoCode, gugunCode, stations.size());
	}

	private static <T> void inChunks(List<T> list, Consumer<List<T>> action) {
		for (int i = 0; i < list.size(); i += CHUNK) action.accept(list.subList(i, Math.min(i + CHUNK, list.size())));
	}

	private static Integer parseOutput(String value) {
		if (value == null || !value.matches("^\\d{1,4}$")) return null;
		return Integer.valueOf(value);
	}

	// 환경공단 '20261106090022' (또는 12자리) → LocalDateTime
	private static LocalDateTime parseApiTime(String value) {
		if (value == null || !value.matches("^\\d{12,14}$")) return null;
		try {
			return LocalDateTime.parse((value + "00").substring(0, 14), API_TIME);
		} catch (DateTimeParseException e) {
			return null;
		}
	}

	private List<ChargerStationDto> fetchStations(String sidoCode, String gugunCode) {
		String zscode = sidoCode + gugunCode; // 시도 2 + 구군 3 (세종 36 + 110 = 36110)
		List<JsonNode> items = evCharger.getChargerInfo(sidoCode, zscode);
		String oldSido = OLD_SIDO_CODES.get(sidoCode);
		if (items.isEmpty() && oldSido != null) {
			items = evCharger.getChargerInfo(oldSido, oldSido + gugunCode);
		}
		return groupByStation(items);
	}

	// API 는 충전기 한 대가 한 건 → 충전소 단위로 묶음 (statUpdDt 는 원본 'yyyyMMddHHmmss' 그대로, 저장할 때 변환)
	private static List<ChargerStationDto> groupByStation(List<JsonNode> items) {
		Map<String, ChargerStationDto> stations = new LinkedHashMap<>();
		for (JsonNode item : items) {
			if ("Y".equals(item.path("delYn").asText())) continue; // 삭제된 충전기
			double lat = item.path("lat").asDouble(0);
			double lng = item.path("lng").asDouble(0);
			if (!GeoUtil.inKorea(lat, lng)) continue;
			String statId = item.path("statId").asText();
			String chgerId = item.path("chgerId").asText();
			if (statId.isBlank() || statId.length() > 20 || chgerId.isBlank()) continue;

			ChargerStationDto station = stations.computeIfAbsent(statId, id -> {
				ChargerStationDto s = new ChargerStationDto();
				s.setStatId(id);
				s.setStatNm(item.path("statNm").asText().replaceFirst("^[_\\s]+", "")); // 일부 데이터는 이름 앞에 '_' 가 붙어 옴
				s.setAddr(item.path("addr").asText(""));
				s.setLocation(clean(item.path("location").asText("")));
				s.setLat(lat);
				s.setLng(lng);
				s.setUseTime(item.path("useTime").asText(""));
				s.setBusiNm(item.path("busiNm").asText(""));
				s.setBusiCall(item.path("busiCall").asText(""));
				s.setParkingFree("Y".equals(item.path("parkingFree").asText()));
				s.setLimitDetail("Y".equals(item.path("limitYn").asText()) ? item.path("limitDetail").asText("이용 제한") : "");
				return s;
			});
			String type = code(item.path("chgerType").asText(), 2, "99");
			String stat = code(item.path("stat").asText(), 1, "9");
			station.getChargers().add(new ChargerStationDto.Charger(chgerId, type, "", stat, "",
					item.path("output").asText(""), item.path("statUpdDt").asText("")));
		}
		return new ArrayList<>(stations.values());
	}

	// 코드 컬럼 길이에 맞지 않거나 비어 있으면 기본 코드로
	private static String code(String value, int length, String fallback) {
		return value != null && !value.isBlank() && value.length() <= length ? value : fallback;
	}

	private static String clean(String value) {
		return "null".equalsIgnoreCase(value) ? "" : value;
	}
}
