package com.ssafy.enjoytrip.model.service;

import java.time.Duration;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.external.TourApiClient;
import com.ssafy.enjoytrip.model.dao.AttractionDao;
import com.ssafy.enjoytrip.model.dao.RegionDao;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.model.dto.AttractionPage;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.RegionDto;
import com.ssafy.enjoytrip.util.GeoUtil;
import com.ssafy.enjoytrip.util.TtlCache;

import lombok.extern.slf4j.Slf4j;

/**
 * 관광지 (F101~F103, F112)
 * - TourAPI 로 받은 관광지는 모두 attraction 테이블에 저장(upsert)합니다. 지역 조회·여행계획·상세는 DB 를 먼저 봅니다.
 * - 상세(소개·사진)는 attraction.overview / attraction_image 에 저장하고 7일이 지나면 다시 받습니다.
 *
 * 트랜잭션
 * - 조회·수집은 TourAPI 를 기다리는 동안 DB 연결을 잡지 않도록 트랜잭션 없이 (저장은 upsert 한 문장씩)
 * - 상세 저장(관광지 upsert + 사진 교체)은 REQUIRES_NEW 템플릿: 여행계획 저장(PlanService 트랜잭션) 중에 불려도
 *   따로 commit 되고, 실패해도 여행계획 저장을 함께 rollback 시키지 않음
 * - 관리자 등록(번호 발급 FOR UPDATE + 저장)과 삭제(사용처 확인 + 삭제)는 @Transactional
 */
@Slf4j
@Service
public class AttractionServiceImpl implements AttractionService {

	private static final int PAGE_SIZE = 100;
	// 지역 수집: 한 번에 1,000건씩 최대 2번 (TourAPI 개발계정 일일 1,000건 호출 제한)
	private static final int COLLECT_PAGE_SIZE = 1000;
	private static final int COLLECT_MAX_PAGES = 2;
	private static final Duration COLLECT_TTL = Duration.ofDays(7);
	private static final Duration DETAIL_TTL = Duration.ofDays(7);
	private static final Duration REGION_KEYS_TTL = Duration.ofHours(1);
	private static final int MAX_IMAGES = 20;
	/** 여러 행 insert 한 문장에 넣을 행 수 */
	private static final int CHUNK = 500;

	private final AttractionDao attractionDao;
	private final RegionDao regionDao;
	private final TransactionTemplate newTransaction;
	private final TourApiClient tourApi;

	// 지도를 움직일 때마다 TourAPI 를 부르지 않도록 짧게 메모리에 보관 (결과는 DB 에도 저장)
	private final TtlCache<String, AttractionPage> nearbyCache = new TtlCache<>(Duration.ofMinutes(10), 500);
	private final TtlCache<String, List<AttractionDto>> searchCache = new TtlCache<>(Duration.ofMinutes(30), 500);
	private final TtlCache<String, List<GalleryPhoto>> galleryCache = new TtlCache<>(Duration.ofHours(6), 300);
	private final TtlCache<String, List<AttractionDto>> courseCache = new TtlCache<>(Duration.ofHours(6), 1);

	private volatile Set<String> regionKeys = Set.of();
	private volatile long regionKeysLoadedAt = 0;

	public AttractionServiceImpl(AttractionDao attractionDao, RegionDao regionDao, TourApiClient tourApi,
			PlatformTransactionManager transactionManager) {
		this.attractionDao = attractionDao;
		this.regionDao = regionDao;
		this.tourApi = tourApi;
		this.newTransaction = new TransactionTemplate(transactionManager);
		this.newTransaction.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
	}

	/* ---------- 지역 ---------- */

	@Override
	public List<RegionDto> listSido() {
		return regionDao.listSido();
	}

	@Override
	public List<RegionDto> listGugun(String sidoCode) {
		if (!regionDao.existsSido(sidoCode)) throw ServiceException.badRequest("시도 코드가 올바르지 않습니다.");
		List<RegionDto> guguns = regionDao.listGugun(sidoCode);
		if (!guguns.isEmpty()) return guguns;

		// data-init.sql 로 전국 구군을 넣어 두지만, 새로 생긴 시도라 비어 있으면 TourAPI 에서 받아 저장
		TourApiClient.Result result = tourApi.request("ldongCode2",
				Map.of("lDongRegnCd", TourApiClient.apiSidoCode(sidoCode), "lDongListYn", "N", "numOfRows", "100", "pageNo", "1"));
		List<RegionDto> fetched = new ArrayList<>();
		for (JsonNode item : result.items()) {
			String code = item.path("code").asText(item.path("lDongSignguCd").asText(""));
			String name = item.path("name").asText(item.path("lDongSignguNm").asText(""));
			if (code.matches("^\\d{3}$") && !name.isBlank()) fetched.add(new RegionDto(code, name));
		}
		if (!fetched.isEmpty()) regionDao.insertGuguns(sidoCode, fetched);
		regionKeysLoadedAt = 0;
		return regionDao.listGugun(sidoCode);
	}

	/* ---------- 지역별 관광지 (DB + TourAPI 수집) ---------- */

	@Override
	public AttractionPage findByRegion(String sidoCode, String gugunCode, String contentTypeId, int maxItems) {
		if (sidoCode == null || !regionDao.existsSido(sidoCode)) throw ServiceException.badRequest("시도를 선택해주세요.");
		String gugun = gugunCode == null ? "" : gugunCode.trim();
		Integer typeId = parseType(contentTypeId);
		int limit = clampMax(maxItems);
		int logType = typeId == null ? 0 : typeId;

		LocalDateTime collectedAt = attractionDao.getCollectedAt(sidoCode, gugun, logType);
		if (collectedAt == null || collectedAt.isBefore(LocalDateTime.now().minus(COLLECT_TTL))) {
			try {
				collect(sidoCode, gugun, typeId, COLLECT_MAX_PAGES);
			} catch (ServiceException e) {
				// TourAPI 장애·일일 한도 초과여도 이미 저장된 관광지(수집분·관리자 등록)는 보여줌
				if (attractionDao.countByRegion(sidoCode, gugun, typeId) == 0) throw e;
				log.warn("관광지 수집 실패, 저장된 데이터로 응답: {}", e.getMessage());
			}
		}

		List<AttractionDto> items = attractionDao.findByRegion(sidoCode, gugun, typeId, limit);
		items.forEach(AttractionServiceImpl::stripDetail); // 목록에는 소개 글을 싣지 않음
		int total = Math.max(attractionDao.countByRegion(sidoCode, gugun, typeId),
				attractionDao.getCollectedTotal(sidoCode, gugun, logType));
		return new AttractionPage(items, total, total > items.size(), 0);
	}

	@Override
	public CollectResult collectRegion(String sidoCode, String gugunCode, String contentTypeId, int maxPages) {
		if (sidoCode == null || !regionDao.existsSido(sidoCode)) throw ServiceException.badRequest("시도 코드가 올바르지 않습니다: " + sidoCode);
		return collect(sidoCode, gugunCode == null ? "" : gugunCode.trim(), parseType(contentTypeId), Math.max(maxPages, 1));
	}

	// TourAPI 지역기반 조회 → attraction 테이블에 저장, 수집 기록 남김
	private CollectResult collect(String sidoCode, String gugunCode, Integer typeId, int maxPages) {
		Map<String, String> params = new HashMap<>();
		params.put("arrange", "A");
		params.put("lDongRegnCd", TourApiClient.apiSidoCode(sidoCode));
		if (!gugunCode.isBlank() && TourApiClient.hasGugunQuery(sidoCode)) params.put("lDongSignguCd", gugunCode);
		if (typeId != null) params.put("contentTypeId", String.valueOf(typeId));
		params.put("numOfRows", String.valueOf(COLLECT_PAGE_SIZE));

		int totalCount = 0;
		int saved = 0;
		for (int page = 1; page <= maxPages; page++) {
			params.put("pageNo", String.valueOf(page));
			TourApiClient.Result result = tourApi.request("areaBasedList2", params);
			totalCount = result.totalCount();
			List<AttractionDto> collected = new ArrayList<>();
			for (JsonNode item : result.items()) {
				AttractionDto a = TourApiClient.toAttraction(item);
				if (a.getSidoCode().isBlank()) a.setSidoCode(sidoCode);
				if (a.getGugunCode().isBlank() && !gugunCode.isBlank()) a.setGugunCode(gugunCode);
				collected.add(a);
			}
			List<AttractionDto> valid = storable(collected);
			upsertAll(valid); // 수집은 저장이 목적이라 DB 오류를 그대로 알림
			saved += valid.size();
			if (page * COLLECT_PAGE_SIZE >= totalCount) break;
		}
		attractionDao.saveCollectLog(sidoCode, gugunCode, typeId == null ? 0 : typeId, totalCount);
		return new CollectResult(sidoCode, gugunCode, totalCount, saved);
	}

	/* ---------- 지도 주변 관광지 ---------- */

	@Override
	public AttractionPage findNearby(double lat, double lng, int radius, String contentTypeId, int maxItems) {
		if (!GeoUtil.inKorea(lat, lng)) throw ServiceException.badRequest("지도 위치가 국내 범위를 벗어났습니다.");
		int r = Math.min(Math.max(radius, 500), 20000); // TourAPI 허용 범위 최대 20km
		Integer typeId = parseType(contentTypeId);
		int limit = clampMax(maxItems);
		String key = String.format("%.4f,%.4f,%d,%s,%d", lat, lng, r, typeId, limit);

		AttractionPage fromApi = nearbyCache.get(key, () -> {
			Map<String, String> params = new HashMap<>();
			params.put("arrange", "E");
			params.put("mapX", String.format("%.6f", lng));
			params.put("mapY", String.format("%.6f", lat));
			params.put("radius", String.valueOf(r));
			if (typeId != null) params.put("contentTypeId", String.valueOf(typeId));
			AttractionPage page = fetchPages("locationBasedList2", params, limit);
			saveQuietly(page.items());
			return page;
		});

		// 관리자가 등록한 관광지 중 반경 안에 있는 것을 합쳐 다시 가까운 순으로
		double dLat = r / 111_000.0;
		double dLng = r / (111_000.0 * Math.cos(Math.toRadians(lat)));
		List<AttractionDto> merged = new ArrayList<>();
		for (AttractionDto a : attractionDao.findAdminInBounds(lat - dLat, lat + dLat, lng - dLng, lng + dLng, typeId)) {
			double dist = GeoUtil.distance(lat, lng, a.getLat(), a.getLng());
			if (dist > r) continue;
			AttractionDto copy = a.copy();
			copy.setDist(dist);
			stripDetail(copy);
			merged.add(copy);
		}
		if (merged.isEmpty()) return fromApi;
		merged.addAll(fromApi.items());
		merged.sort(Comparator.comparingDouble(a -> a.getDist() == null ? Double.MAX_VALUE : a.getDist()));
		return new AttractionPage(merged, fromApi.totalCount() + merged.size() - fromApi.items().size(), fromApi.isTruncated(), fromApi.skipped());
	}

	/* ---------- 지도 화면에 고르게 퍼진 대표 관광지 ---------- */

	/** 칸 나누기 기준 위도 (칸 위치가 지도를 움직여도 그대로 있도록 고정값) */
	private static final double SPREAD_BASE_LAT = 36.5;

	@Override
	public AttractionPage findSpread(double swLat, double swLng, double neLat, double neLng, int cell, String contentTypeId) {
		if (!(swLat < neLat && swLng < neLng)) throw ServiceException.badRequest("지도 범위가 올바르지 않습니다.");
		double lat = (swLat + neLat) / 2, lng = (swLng + neLng) / 2;
		if (!GeoUtil.inKorea(lat, lng)) throw ServiceException.badRequest("지도 위치가 국내 범위를 벗어났습니다.");
		int radius = (int) Math.ceil(GeoUtil.distance(lat, lng, neLat, neLng));
		if (radius > 20000) throw ServiceException.badRequest("지도를 조금 더 확대해 주세요."); // TourAPI 반경 최대 20km
		int cellSize = Math.min(Math.max(cell, 50), 5000);
		Integer typeId = parseType(contentTypeId);

		// 지도를 조금씩 움직여도 캐시가 맞도록, 중심은 약 500m 단위 · 반경은 1km 단위로 넉넉히 잡아 받아 둠
		double cLat = Math.round(lat * 200) / 200.0, cLng = Math.round(lng * 200) / 200.0;
		int r = Math.min(20000, (radius / 1000 + 2) * 1000);
		String key = String.format("spread:%.3f,%.3f,%d,%s", cLat, cLng, r, typeId);
		AttractionPage pool = nearbyCache.get(key, () -> {
			// Q: 수정일순 + 대표 이미지가 있는 곳만 (거리순이 아니라 반경 전체에 고루 섞임)
			Map<String, String> params = new HashMap<>();
			params.put("arrange", "Q");
			params.put("mapX", String.format("%.6f", cLng));
			params.put("mapY", String.format("%.6f", cLat));
			params.put("radius", String.valueOf(r));
			if (typeId != null) params.put("contentTypeId", String.valueOf(typeId));
			AttractionPage page = fetchPages("locationBasedList2", params, MAX_ITEMS);
			saveQuietly(page.items());
			return page;
		});

		// 관리자가 등록한 관광지가 먼저 (우리 서비스에만 있는 곳)
		List<AttractionDto> candidates = new ArrayList<>();
		for (AttractionDto a : attractionDao.findAdminInBounds(swLat, neLat, swLng, neLng, typeId)) {
			AttractionDto copy = a.copy();
			stripDetail(copy);
			candidates.add(copy);
		}
		candidates.addAll(pool.items());
		List<AttractionDto> picked = pickSpread(candidates, swLat, swLng, neLat, neLng, cellSize);
		return new AttractionPage(picked, pool.totalCount(), pool.isTruncated(), 0);
	}

	/**
	 * 화면 안의 관광지를 cell(m) 칸마다 하나씩. 같은 칸이면 유형 우선순위(관광지 · 문화시설 → 레포츠 · 쇼핑 · 축제 → 음식점 → 숙박 → 코스),
	 * 같은 유형이면 받은 순서. 칸은 위도 · 경도에 고정이라 지도를 옮겨도 같은 곳이 같은 칸에 남음
	 */
	static List<AttractionDto> pickSpread(List<AttractionDto> items, double swLat, double swLng, double neLat, double neLng, int cell) {
		double metersPerLng = 111_320 * Math.cos(Math.toRadians(SPREAD_BASE_LAT));
		Map<String, AttractionDto> best = new LinkedHashMap<>();
		Set<String> seen = new LinkedHashSet<>();
		for (AttractionDto a : items) {
			if (a.getLat() < swLat || a.getLat() > neLat || a.getLng() < swLng || a.getLng() > neLng) continue;
			if (!seen.add(a.getContentId())) continue;
			String key = (long) Math.floor(a.getLng() * metersPerLng / cell) + ":" + (long) Math.floor(a.getLat() * 110_540 / cell);
			AttractionDto current = best.get(key);
			if (current == null || spreadRank(a) < spreadRank(current)) best.put(key, a);
		}
		return new ArrayList<>(best.values());
	}

	private static int spreadRank(AttractionDto a) {
		return switch (a.getContentTypeId() == null ? "" : a.getContentTypeId()) {
			case "12", "14" -> 0;
			case "15", "28", "38" -> 1;
			case "39" -> 2;
			case "32" -> 3;
			default -> 4;
		};
	}

	// 여러 페이지를 한 번에 (최대 maxItems 건)
	private AttractionPage fetchPages(String operation, Map<String, String> params, int maxItems) {
		List<AttractionDto> fetched = new ArrayList<>();
		params.put("numOfRows", String.valueOf(PAGE_SIZE));
		int totalCount = 0;
		for (int page = 1; page <= (maxItems + PAGE_SIZE - 1) / PAGE_SIZE; page++) {
			params.put("pageNo", String.valueOf(page));
			TourApiClient.Result result = tourApi.request(operation, params);
			totalCount = result.totalCount();
			result.items().forEach(item -> fetched.add(TourApiClient.toAttraction(item)));
			if (page * PAGE_SIZE >= totalCount) break;
		}
		List<AttractionDto> items = fetched.stream().filter(a -> GeoUtil.inKorea(a.getLat(), a.getLng())).toList();
		return new AttractionPage(items, totalCount, totalCount > fetched.size(), fetched.size() - items.size());
	}

	@Override
	public AttractionPage findCoursesNear(double lat, double lng, int radius, int maxItems) {
		int limit = Math.min(Math.max(maxItems, 1), MAX_ITEMS);
		List<AttractionDto> near = new ArrayList<>();
		for (AttractionDto course : allCourses()) {
			double dist = GeoUtil.distance(lat, lng, course.getLat(), course.getLng());
			if (dist > radius) continue;
			AttractionDto copy = course.copy();
			copy.setDist(dist);
			near.add(copy);
		}
		near.sort(Comparator.comparingDouble(AttractionDto::getDist));
		return new AttractionPage(near.stream().limit(limit).toList(), near.size(), near.size() > limit, 0);
	}

	// 전국 여행코스 (약 1,100건, API 2회) - 서버 메모리에 6시간 보관
	private List<AttractionDto> allCourses() {
		return courseCache.get("all", () -> {
			Map<String, String> params = new HashMap<>(Map.of("contentTypeId", "25", "arrange", "A", "numOfRows", "1000"));
			List<AttractionDto> courses = new ArrayList<>();
			for (int page = 1; page <= 5; page++) {
				params.put("pageNo", String.valueOf(page));
				TourApiClient.Result result = tourApi.request("areaBasedList2", params);
				result.items().stream().map(TourApiClient::toAttraction)
						.filter(a -> GeoUtil.inKorea(a.getLat(), a.getLng())).forEach(courses::add);
				if (page * 1000 >= result.totalCount()) break;
			}
			saveQuietly(courses);
			return courses;
		});
	}

	/* ---------- 검색 · 상세 · 사진 ---------- */

	@Override
	public List<AttractionDto> search(String keyword) {
		String word = keyword == null ? "" : keyword.trim();
		if (word.isEmpty()) throw ServiceException.badRequest("검색어를 입력하세요.");
		if (word.length() > 50) throw ServiceException.badRequest("검색어는 50자 이하로 입력하세요.");

		List<AttractionDto> admin = attractionDao.searchAdmin(word);
		List<AttractionDto> fromApi;
		try {
			fromApi = searchCache.get(word, () -> {
				List<AttractionDto> found = tourApi.request("searchKeyword2",
						Map.of("keyword", word, "arrange", "A", "numOfRows", "100", "pageNo", "1"))
						.items().stream().map(TourApiClient::toAttraction)
						.filter(a -> GeoUtil.inKorea(a.getLat(), a.getLng())).toList();
				saveQuietly(found);
				return found;
			});
		} catch (ServiceException e) {
			if (admin.isEmpty()) throw e; // 관리자 등록 관광지라도 찾았으면 그것만 보여줌
			fromApi = List.of();
		}

		List<AttractionDto> result = new ArrayList<>(admin);
		result.forEach(AttractionServiceImpl::stripDetail);
		result.addAll(fromApi);

		// API 는 제목 가나다순이라 "해운대해수욕장" 검색 시 "다비치안경 해운대해수욕장입구점" 이 먼저 옴 → 다시 정렬
		String target = word.replaceAll("\\s", "");
		result.sort(Comparator.comparingInt(a -> {
			String name = a.getTitle().replaceAll("\\s", "");
			if (name.equals(target)) return 0;
			return name.startsWith(target) ? 1 : 2;
		}));
		return result;
	}

	@Override
	public AttractionDto getDetail(String contentId) {
		if (contentId == null || !contentId.matches("^A?\\d{1,15}$")) throw ServiceException.badRequest("관광지 번호가 올바르지 않습니다.");

		// 1) DB 에 상세가 있고 7일이 지나지 않았으면 DB 에서 (관리자 등록 관광지는 항상 DB)
		AttractionDto saved = attractionDao.findById(contentId);
		boolean fresh = saved != null && ("ADMIN".equals(saved.getSource())
				|| (saved.getDetailUpdatedAt() != null && saved.getDetailUpdatedAt().isAfter(LocalDateTime.now().minus(DETAIL_TTL))));
		if (fresh) return toDetail(saved);
		if (contentId.startsWith("A")) throw ServiceException.notFound("상세 정보를 찾을 수 없습니다.");

		// 2) TourAPI 에서 받아 DB 에 저장
		AttractionDto detail;
		try {
			detail = fetchDetail(contentId);
		} catch (ServiceException e) {
			if (saved != null) return toDetail(saved); // API 장애 시 저장된 정보(오래됐거나 소개 없음)라도 보여줌
			throw e;
		}
		List<AttractionDto> valid = storable(List.of(detail));
		if (!valid.isEmpty()) {
			try {
				saveDetail(valid.get(0));
			} catch (DataAccessException e) {
				log.warn("관광지 상세 저장 실패: {}", e.getMessage());
			}
		}
		return detail;
	}

	private AttractionDto fetchDetail(String contentId) {
		TourApiClient.Result common = tourApi.request("detailCommon2", Map.of("contentId", contentId));
		if (common.items().isEmpty()) throw ServiceException.notFound("상세 정보를 찾을 수 없습니다.");
		JsonNode item = common.items().get(0);
		AttractionDto detail = TourApiClient.toAttraction(item);
		detail.setOverview(TourApiClient.toPlainText(item.path("overview").asText("")));
		detail.setHomepage(TourApiClient.extractUrl(item.path("homepage").asText("")));

		Set<String> images = new LinkedHashSet<>();
		if (!detail.getImage().isBlank()) images.add(detail.getImage());
		try {
			// 추가 사진은 실패해도 상세 정보는 보여줌
			tourApi.request("detailImage2", Map.of("contentId", contentId, "imageYN", "Y", "numOfRows", "10", "pageNo", "1"))
					.items().forEach(img -> images.add(TourApiClient.toHttps(img.path("originimgurl").asText(""))));
		} catch (ServiceException e) {
			log.warn("추가 사진 조회 실패: {}", e.getMessage());
		}
		images.remove("");
		detail.setImages(new ArrayList<>(images));
		return detail;
	}

	/** 상세(소개·홈페이지·사진) 저장 - 관광지 upsert + 사진 교체를 새 트랜잭션 하나로 (6회차에는 DAO 가 Connection 으로 commit) */
	private void saveDetail(AttractionDto d) {
		List<String> images = (d.getImages() == null ? List.<String>of() : d.getImages()).stream()
				.filter(url -> !url.isBlank() && url.length() <= 500).limit(MAX_IMAGES).toList();
		newTransaction.executeWithoutResult(status -> {
			attractionDao.upsertDetail(d);
			attractionDao.deleteImages(d.getContentId());
			if (!images.isEmpty()) attractionDao.insertImages(d.getContentId(), images);
		});
	}

	// DB 의 관광지 → 상세 응답 (사진은 attraction_image, 없으면 대표 사진)
	private AttractionDto toDetail(AttractionDto saved) {
		AttractionDto detail = saved.copy();
		detail.setOverview(saved.getOverview() == null ? "" : saved.getOverview());
		detail.setHomepage(saved.getHomepage() == null ? "" : saved.getHomepage());
		List<String> images = attractionDao.listImages(saved.getContentId());
		if (images.isEmpty() && !saved.getImage().isBlank()) images = List.of(saved.getImage());
		detail.setImages(images);
		return detail;
	}

	@Override
	public Map<String, AttractionDto> ensureSaved(List<String> contentIds) {
		Map<String, AttractionDto> found = new HashMap<>(attractionDao.findByIds(contentIds));
		boolean fetched = false;
		for (String id : contentIds) {
			if (found.containsKey(id)) continue;
			if (id.startsWith("A")) throw ServiceException.badRequest("삭제된 관광지가 담겨 있습니다. 목록에서 빼고 다시 저장해주세요.");
			try {
				getDetail(id); // TourAPI 에서 받아 attraction 에 저장
			} catch (ServiceException e) {
				if (e.getStatus() != 404) throw e;
				throw ServiceException.badRequest("관광지 정보를 확인할 수 없습니다. (" + id + ")");
			}
			fetched = true;
		}
		if (fetched) found = new HashMap<>(attractionDao.findByIds(contentIds));
		for (String id : contentIds) {
			if (!found.containsKey(id)) throw ServiceException.badRequest("관광지 정보를 확인할 수 없습니다. (" + id + ")");
		}
		return found;
	}

	@Override
	public List<GalleryPhoto> gallery(String keyword, int limit) {
		String word = keyword == null ? "" : keyword.trim();
		if (word.isEmpty() || word.length() > 50) throw ServiceException.badRequest("검색어가 올바르지 않습니다.");
		int max = Math.min(Math.max(limit, 1), 30);

		List<GalleryPhoto> photos = galleryCache.get(word, () -> {
			TourApiClient.Result result = tourApi.request(TourApiClient.PHOTO_SERVICE, "gallerySearchList1",
					Map.of("keyword", word, "arrange", "C", "numOfRows", "60", "pageNo", "1"));
			// 같은 제목의 사진이 여러 장 와서 제목당 1장만
			Map<String, GalleryPhoto> byTitle = new LinkedHashMap<>();
			for (JsonNode item : result.items()) {
				String title = item.path("galTitle").asText();
				String image = item.path("galWebImageUrl").asText("");
				if (byTitle.containsKey(title) || image.isBlank()) continue;
				byTitle.put(title, new GalleryPhoto(title, TourApiClient.toHttps(image),
						item.path("galPhotographyLocation").asText(""), item.path("galPhotographer").asText(""),
						formatPhotoMonth(item.path("galPhotographyMonth").asText(""))));
			}
			return new ArrayList<>(byTitle.values());
		});
		return photos.stream().limit(max).toList();
	}

	// 촬영월 '202408' → '2024.08' (월이 '00' 이면 연도만)
	private static String formatPhotoMonth(String value) {
		if (!value.matches("^\\d{6}$")) return "";
		String month = value.substring(4);
		return "00".equals(month) ? value.substring(0, 4) : value.substring(0, 4) + "." + month;
	}

	/* ---------- 저장 공통 ---------- */

	/**
	 * DB 에 넣을 수 있는 관광지만 남기고 지역 코드를 정리합니다.
	 * 좌표가 국내 범위 밖이거나 유형이 없는 관광지는 제외(CHECK·FK), 모르는 시도·구군 코드는 NULL 로 (복합 FK)
	 */
	private List<AttractionDto> storable(Collection<AttractionDto> items) {
		Set<String> keys = regionKeys();
		List<AttractionDto> valid = new ArrayList<>();
		for (AttractionDto a : items) {
			if (a.getContentId() == null || !a.getContentId().matches("^\\d{1,15}$")) continue;
			if (!CONTENT_TYPE_IDS.contains(a.getContentTypeId()) || !GeoUtil.inKorea(a.getLat(), a.getLng())) continue;
			String sido = a.getSidoCode() == null ? "" : a.getSidoCode();
			String gugun = a.getGugunCode() == null ? "" : a.getGugunCode();
			if (!keys.contains(sido)) {
				sido = "";
				gugun = "";
			} else if (!gugun.isEmpty() && !keys.contains(sido + "." + gugun)) {
				gugun = "";
			}
			a.setSidoCode(sido);
			a.setGugunCode(gugun);
			valid.add(a);
		}
		return valid;
	}

	// 지도·검색 결과 저장은 부가 기능이라 실패해도 사용자 응답은 그대로 보냄
	private void saveQuietly(List<AttractionDto> items) {
		try {
			upsertAll(storable(items));
		} catch (DataAccessException e) {
			log.warn("관광지 저장 실패: {}", e.getMessage());
		}
	}

	private void upsertAll(List<AttractionDto> items) {
		for (int i = 0; i < items.size(); i += CHUNK) attractionDao.upsertAll(items.subList(i, Math.min(i + CHUNK, items.size())));
	}

	private Set<String> regionKeys() {
		long now = System.currentTimeMillis();
		if (now - regionKeysLoadedAt > REGION_KEYS_TTL.toMillis()) {
			regionKeys = regionDao.listRegionKeys();
			regionKeysLoadedAt = now;
		}
		return regionKeys;
	}

	private static void stripDetail(AttractionDto a) {
		a.setOverview(null);
		a.setHomepage(null);
	}

	/* ---------- 관리자 관광지 등록 ---------- */

	@Override
	@Transactional
	public String registAttraction(AttractionDto a, MemberDto admin) {
		requireAdmin(admin);
		String title = trim(a.getTitle());
		if (title.isEmpty() || title.length() > 200) throw ServiceException.badRequest("관광지 이름을 200자 이하로 입력하세요.");
		if (!CONTENT_TYPE_IDS.contains(a.getContentTypeId())) throw ServiceException.badRequest("콘텐츠 유형을 선택하세요.");
		if (a.getSidoCode() == null || !regionDao.existsSido(a.getSidoCode())) throw ServiceException.badRequest("시도를 선택하세요.");
		if (!trim(a.getGugunCode()).isEmpty() && !regionDao.existsGugun(a.getSidoCode(), a.getGugunCode())) {
			throw ServiceException.badRequest("구군을 다시 선택하세요.");
		}
		if (!GeoUtil.inKorea(a.getLat(), a.getLng())) throw ServiceException.badRequest("지도를 클릭해 관광지 위치를 지정하세요.");
		if (trim(a.getAddr()).length() > 300 || trim(a.getTel()).length() > 100) throw ServiceException.badRequest("주소나 전화번호가 너무 깁니다.");
		if (!isHttpUrl(a.getImage()) || !isHttpUrl(a.getHomepage())) throw ServiceException.badRequest("사진·홈페이지 주소는 http(s):// 로 시작해야 합니다.");
		if (trim(a.getOverview()).length() > 5000) throw ServiceException.badRequest("소개는 5,000자 이하로 입력하세요.");

		a.setTitle(title);
		a.setAddr(trim(a.getAddr()));
		a.setTel(trim(a.getTel()));
		a.setImage(trim(a.getImage()));
		a.setHomepage(trim(a.getHomepage()));
		a.setOverview(trim(a.getOverview()));
		a.setMemberId(admin.getMemberId());
		// 번호 발급(FOR UPDATE 로 잠금)과 저장을 한 트랜잭션으로 - 동시에 등록해도 번호가 겹치지 않음
		a.setContentId("A" + attractionDao.nextAdminNumber());
		attractionDao.insertAdmin(a);
		return a.getContentId();
	}

	@Override
	public List<AttractionDto> listAdminAttractions() {
		return attractionDao.listAdmin();
	}

	@Override
	@Transactional
	public void deleteAttraction(String contentId, MemberDto admin) {
		requireAdmin(admin);
		// trip_plan_place → attraction FK 는 ON DELETE RESTRICT: 여행계획에 담긴 관광지는 지울 수 없음
		int usage = attractionDao.countPlanUsage(contentId);
		if (usage > 0) throw new ServiceException(409, "여행계획 " + usage + "개에 담긴 관광지라 삭제할 수 없습니다.");
		attractionDao.deleteAdmin(contentId);
	}

	private static void requireAdmin(MemberDto user) {
		if (user == null) throw ServiceException.unauthorized();
		if (!user.isAdmin()) throw ServiceException.forbidden("관리자만 관광지를 등록할 수 있습니다.");
	}

	private static Integer parseType(String contentTypeId) {
		if (contentTypeId == null || contentTypeId.isBlank()) return null;
		if (!CONTENT_TYPE_IDS.contains(contentTypeId)) throw ServiceException.badRequest("콘텐츠 유형이 올바르지 않습니다.");
		return Integer.valueOf(contentTypeId);
	}

	private static int clampMax(int maxItems) {
		return maxItems <= 0 ? MAX_ITEMS : Math.min(maxItems, MAX_ITEMS);
	}

	private static boolean isHttpUrl(String url) {
		String value = trim(url);
		return value.isEmpty() || (value.matches("^https?://\\S+$") && value.length() <= 500);
	}

	private static String trim(String value) {
		return value == null ? "" : value.trim();
	}
}
