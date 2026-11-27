package com.ssafy.enjoytrip.model.service;

import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.time.temporal.ChronoUnit;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Isolation;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dao.PlanDao;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.model.dto.PlanDto;
import com.ssafy.enjoytrip.model.dto.PlanPlaceDto;
import com.ssafy.enjoytrip.util.GeoUtil;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class PlanServiceImpl implements PlanService {

	private final PlanDao planDao;
	private final AttractionService attractionService;

	@Override
	public List<PlanDto> listPlan(String memberId) {
		return planDao.listPlan(memberId);
	}

	@Override
	public PlanDto getMyPlan(int planId, String memberId) {
		PlanDto saved = planDao.getPlan(planId);
		if (saved == null) throw ServiceException.notFound("여행계획을 찾을 수 없습니다.");
		if (!saved.getWriter().equals(memberId)) throw ServiceException.forbidden("내 여행계획만 볼 수 있습니다.");
		return saved;
	}

	/**
	 * 계획 + 여행지 목록을 한 트랜잭션으로 저장 (6회차에는 DAO 가 Connection 으로 직접 commit/rollback)
	 * 여행지 저장 중 오류가 나면 계획 저장도 함께 rollback 됩니다.
	 *
	 * READ_COMMITTED: DB 에 없는 관광지는 AttractionService 가 TourAPI 에서 받아 별도 트랜잭션(REQUIRES_NEW)으로 저장한 뒤
	 * 다시 조회합니다. MySQL 기본값(REPEATABLE READ)이면 이 트랜잭션은 첫 조회 때의 스냅샷만 보므로
	 * 방금 commit 된 관광지를 찾지 못해 저장이 실패합니다.
	 */
	@Override
	@Transactional(isolation = Isolation.READ_COMMITTED)
	public PlanDto savePlan(PlanDto plan, String memberId) {
		validate(plan);
		plan.setWriter(memberId);
		boolean isNew = plan.getId() == null;
		if (!isNew) getMyPlan(plan.getId(), memberId); // 남의 계획이면 관광지 조회 전에 막음

		// trip_plan_place.content_id → attraction FK: 담은 관광지가 DB 에 없으면 TourAPI 에서 받아 먼저 저장
		// 거리도 브라우저가 보낸 좌표가 아니라 DB 에 저장된 관광지 좌표로 계산
		Map<String, AttractionDto> attractions = attractionService.ensureSaved(
				plan.getPlaces().stream().map(PlanPlaceDto::getContentId).toList());
		plan.setTotalDistance((int) Math.round(totalDistance(plan.getPlaces(), attractions)));

		if (isNew) {
			planDao.insertPlan(plan);
		} else {
			planDao.updatePlan(plan);
			planDao.deletePlaces(plan.getId());
		}
		planDao.insertPlaces(plan.getId(), plan.getPlaces());
		return planDao.getPlan(plan.getId());
	}

	@Override
	@Transactional
	public void deletePlan(int planId, String memberId) {
		getMyPlan(planId, memberId);
		planDao.deletePlan(planId);
	}

	// 거리는 프론트와 같이 여행지 순서대로 좌표 사이 직선거리 합 (서버에서 DB 좌표로 다시 계산)
	private static double totalDistance(List<PlanPlaceDto> places, Map<String, AttractionDto> attractions) {
		double sum = 0;
		for (int i = 1; i < places.size(); i++) {
			AttractionDto a = attractions.get(places.get(i - 1).getContentId());
			AttractionDto b = attractions.get(places.get(i).getContentId());
			sum += GeoUtil.distance(a.getLat(), a.getLng(), b.getLat(), b.getLng());
		}
		return sum;
	}

	private static void validate(PlanDto plan) {
		String title = plan.getTitle() == null ? "" : plan.getTitle().trim();
		if (title.isEmpty() || title.length() > 50) throw ServiceException.badRequest("여행 제목을 50자 이하로 입력하세요.");
		plan.setTitle(title);

		LocalDate start;
		LocalDate end;
		try {
			start = LocalDate.parse(plan.getStartDate());
			end = LocalDate.parse(plan.getEndDate());
		} catch (DateTimeParseException | NullPointerException e) {
			throw ServiceException.badRequest("출발일과 도착일을 입력하세요.");
		}
		// DB 에도 같은 규칙의 CHECK 제약(ck_plan_period, ck_plan_budget)이 있습니다.
		if (end.isBefore(start)) throw ServiceException.badRequest("도착일은 출발일 이후여야 합니다.");
		long days = ChronoUnit.DAYS.between(start, end) + 1;
		if (days > MAX_DAYS) throw ServiceException.badRequest("여행 기간은 최대 " + MAX_DAYS + "일입니다.");

		if (plan.getBudget() < 0) throw ServiceException.badRequest("경비는 0원 이상이어야 합니다.");
		String memo = plan.getMemo().trim();
		if (memo.length() > 1000) throw ServiceException.badRequest("상세 계획은 1,000자 이하로 입력하세요.");
		plan.setMemo(memo);

		List<PlanPlaceDto> places = plan.getPlaces();
		if (places.isEmpty()) throw ServiceException.badRequest("여행지를 1곳 이상 추가해주세요.");
		if (places.size() > MAX_PLACES) throw ServiceException.badRequest("여행지는 최대 " + MAX_PLACES + "곳까지 담을 수 있습니다.");

		// 여행지는 관광지 번호와 일차만 저장 (이름·주소·좌표는 attraction 테이블에서 조인)
		Set<String> seen = new HashSet<>();
		for (PlanPlaceDto p : places) {
			if (p.getContentId() == null || !p.getContentId().matches("^A?\\d{1,15}$")) {
				throw ServiceException.badRequest("여행지 정보가 올바르지 않습니다.");
			}
			if (!seen.add(p.getContentId())) throw ServiceException.badRequest("같은 여행지가 두 번 담겨 있습니다."); // uk_place_plan_attraction
			p.setDay(Math.min(Math.max(p.getDay(), 1), (int) days));
		}
	}
}
