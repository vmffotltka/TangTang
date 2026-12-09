package com.ssafy.enjoytrip;

import java.util.List;
import java.util.Map;
import java.util.stream.Stream;

import org.springframework.boot.WebApplicationType;
import org.springframework.boot.builder.SpringApplicationBuilder;
import org.springframework.context.ApplicationContext;
import org.springframework.context.ConfigurableApplicationContext;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.model.dto.AttractionPage;
import com.ssafy.enjoytrip.model.dto.BoardCommentDto;
import com.ssafy.enjoytrip.model.dto.BoardDto;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.NewsDto;
import com.ssafy.enjoytrip.model.dto.PageNavigation;
import com.ssafy.enjoytrip.model.dto.PlanDto;
import com.ssafy.enjoytrip.model.dto.PlanPlaceDto;
import com.ssafy.enjoytrip.model.dto.RegionDto;
import com.ssafy.enjoytrip.model.dto.RouteChargerDto;
import com.ssafy.enjoytrip.model.dto.WeatherDto;
import com.ssafy.enjoytrip.model.service.AttractionService;
import com.ssafy.enjoytrip.model.service.BoardService;
import com.ssafy.enjoytrip.model.service.ChargerService;
import com.ssafy.enjoytrip.model.service.MemberService;
import com.ssafy.enjoytrip.model.service.NewsService;
import com.ssafy.enjoytrip.model.service.PlanService;
import com.ssafy.enjoytrip.model.service.WeatherService;

/**
 * EnjoyTrip 콘솔 실행 (Service 를 직접 호출해 DB 연동 결과 확인)
 *
 *   App(main) → Spring 컨테이너(웹 서버 없이) → Service 빈 → DAO(MyBatis 매퍼) → MySQL
 *
 * 실행: IDE 에서 이 파일의 main 실행, 또는 mvnw -q compile exec:java
 * 준비: db/enjoytrip.sql 로 DB 생성, config.properties 에 DB 접속 정보 (날씨·충전소는 공공데이터 인증키 필요)
 */
public class EnjoyTripApp {

	private final MemberService memberService;
	private final AttractionService attractionService;
	private final BoardService boardService;
	private final PlanService planService;
	private final ChargerService chargerService;
	private final WeatherService weatherService;
	private final NewsService newsService;

	private EnjoyTripApp(ApplicationContext ctx) {
		this.memberService = ctx.getBean(MemberService.class);
		this.attractionService = ctx.getBean(AttractionService.class);
		this.boardService = ctx.getBean(BoardService.class);
		this.planService = ctx.getBean(PlanService.class);
		this.newsService = ctx.getBean(NewsService.class);
		this.weatherService = ctx.getBean(WeatherService.class);
		this.chargerService = ctx.getBean(ChargerService.class);
	}

	public static void main(String[] args) {
		// 웹 서버 없이 Spring 컨테이너만 띄워 Service 빈을 꺼내 씁니다.
		// 로그 설정은 명령줄 인자로 넘겨야 application.properties 보다 우선합니다.
		String[] quiet = { "--spring.main.banner-mode=off", "--logging.level.root=warn", "--logging.level.com.ssafy=warn" };
		try (ConfigurableApplicationContext ctx = new SpringApplicationBuilder(EnjoyTripApplication.class)
				.web(WebApplicationType.NONE)
				.run(Stream.concat(Stream.of(quiet), Stream.of(args)).toArray(String[]::new))) {
			new EnjoyTripApp(ctx).run();
		}
	}

	private void run() {
		System.out.println("==================== EnjoyTrip DB PJT 실행 결과 ====================");
		step("1. 지역 (sido · gugun)", this::regions);
		step("2. 지역별 관광지 조회 (F101~F103) - 부산 해운대구 · 관광지", this::attractionsByRegion);
		step("3. 관광지 상세 + 사진 (F112) - 해운대해수욕장", this::attractionDetail);
		step("4. 로그인 (F108) - ssafy / ssafy1234", this::login);
		step("5. 여행정보공유 게시판 목록 (F110) - v_board (작성자 이름 + 댓글 수)", this::boardList);
		step("6. 댓글 등록 → 조회 → 삭제 (board_comment)", this::commentCrud);
		step("7. 내 여행계획 (F104) - trip_plan + v_trip_plan_place", this::myPlans);
		step("8. 여행지 주변 전기차 충전소 (F114) - 부산 바다 1박 2일", this::routeChargers);
		step("9. 날씨 예보 · 일출일몰 (F111, F113) - 해운대", this::weather);
		step("10. 지역별 관광지 뉴스 (F106) - news → sido", this::news);
		step("11. 잘못된 입력은 Service 가 막음 (DB CHECK 와 같은 규칙)", this::validation);
		System.out.println("\n========================= 끝 =========================");
	}

	private MemberDto user;

	private void regions() throws Exception {
		List<RegionDto> sidos = attractionService.listSido();
		System.out.printf("시도 %d개: %s%n", sidos.size(), String.join(", ", sidos.stream().map(RegionDto::getName).toList()));
		List<RegionDto> guguns = attractionService.listGugun("12");
		System.out.printf("전남광주(12) 구군 %d개: %s ...%n", guguns.size(),
				String.join(", ", guguns.stream().limit(8).map(RegionDto::getName).toList()));
	}

	private void attractionsByRegion() throws Exception {
		AttractionPage page = attractionService.findByRegion("26", "350", "12", 5);
		System.out.printf("전체 %d건 중 이름순 %d건%n", page.totalCount(), page.items().size());
		for (AttractionDto a : page.items()) {
			System.out.printf("  [%s] %s - %s%n", a.getContentId(), a.getTitle(), a.getAddr());
		}
	}

	private void attractionDetail() throws Exception {
		AttractionDto d = attractionService.getDetail("126081");
		System.out.printf("%s (%s)%n  주소: %s%n  사진 %d장 · 소개 %d자%n  소개: %s...%n", d.getTitle(), d.getContentId(),
				d.getAddr(), d.getImages().size(), d.getOverview().length(), cut(d.getOverview(), 60));
	}

	private void login() throws Exception {
		user = memberService.login("ssafy", "ssafy1234");
		System.out.printf("로그인 성공: %s (%s), 권한 %s, 지역 %s %s%n", user.getMemberName(), user.getMemberId(),
				user.getRole(), user.getSidoName(), user.getGugunName());
		System.out.println("틀린 비밀번호: " + (memberService.login("ssafy", "wrong1234") == null ? "로그인 실패 (null)" : "?"));
	}

	private void boardList() throws Exception {
		PageNavigation<BoardDto> page = boardService.listArticle("board", "title", "", 1);
		System.out.printf("전체 %d건, %d페이지 중 1페이지%n", page.getTotalCount(), page.getTotalPage());
		for (BoardDto b : page.getList().subList(0, 5)) {
			System.out.printf("  %3d | %s | %s | 댓글 %d | 조회 %d%n", b.getArticleNo(), b.getSubject(), b.getMemberName(),
					b.getCommentCount(), b.getHit());
		}
	}

	private void commentCrud() throws Exception {
		int articleNo = 19;
		boardService.writeComment(articleNo, "콘솔(EnjoyTripApp)에서 단 댓글입니다.", user);
		List<BoardCommentDto> comments = boardService.listComments(articleNo);
		for (BoardCommentDto c : comments) {
			System.out.printf("  #%d %s: %s%n", c.getCommentId(), c.getMemberName(), c.getContent());
		}
		BoardCommentDto mine = comments.get(comments.size() - 1);
		boardService.deleteComment(mine.getCommentId(), user);
		System.out.printf("방금 단 댓글 #%d 삭제 → 남은 댓글 %d개%n", mine.getCommentId(), boardService.listComments(articleNo).size());
	}

	private void myPlans() throws Exception {
		for (PlanDto plan : planService.listPlan(user.getMemberId())) {
			System.out.printf("  [%d] %s (%s ~ %s) 경비 %,d원 · 총 %.1fkm%n", plan.getId(), plan.getTitle(), plan.getStartDate(),
					plan.getEndDate(), plan.getBudget(), plan.getTotalDistance() / 1000.0);
			int seq = 1;
			for (PlanPlaceDto p : plan.getPlaces()) {
				System.out.printf("      %d. (%d일차) %s%n", seq++, p.getDay(), p.getTitle());
			}
		}
	}

	private void routeChargers() throws Exception {
		List<RouteChargerDto> list = chargerService.listRouteChargers(1, user.getMemberId());
		int lastSeq = 0;
		for (RouteChargerDto c : list) {
			if (c.seq() != lastSeq) System.out.printf("  %d. %s%n", lastSeq = c.seq(), c.placeTitle());
			System.out.printf("      - %s (%dm) 충전 가능 %d/%d, 최대 %skW%n", c.statNm(), c.distance(), c.available(), c.total(),
					c.maxOutput() == null ? "-" : c.maxOutput());
		}
	}

	private void weather() throws Exception {
		Map<String, WeatherDto.Daily> forecast = weatherService.getForecast(35.1591, 129.1603);
		forecast.forEach((date, d) -> System.out.printf("  %s  최저 %s° / 최고 %s°  하늘 %s  강수형태 %d  강수확률 %d%%%n", date,
				d.min(), d.max(), d.sky(), d.pty(), d.pop()));
		String today = forecast.keySet().stream().findFirst().orElse("2026-11-06");
		WeatherDto.Sun sun = weatherService.getSunTime(35.1591, 129.1603, today);
		System.out.printf("  %s 일출 %s · 일몰 %s (%s 기준)%n", today, sun.sunrise(), sun.sunset(), sun.location());
	}

	private void news() throws Exception {
		for (NewsDto n : newsService.listNews("전남광주").subList(0, 3)) {
			System.out.printf("  [%s] %s (%s)%n", n.getRegion(), n.getTitle(), n.getPublishDate());
		}
	}

	private void validation() {
		PlanDto bad = new PlanDto();
		bad.setTitle("기간이 거꾸로 된 계획");
		bad.setStartDate("2026-12-02");
		bad.setEndDate("2026-12-01");
		try {
			planService.savePlan(bad, user.getMemberId());
		} catch (Exception e) {
			System.out.println("  여행계획 저장 → " + e.getMessage());
		}
		try {
			boardService.writeComment(1, "공지에 댓글", user);
		} catch (Exception e) {
			System.out.println("  공지사항 댓글 → " + e.getMessage());
		}
	}

	/* ---------- 출력 도우미 ---------- */

	@FunctionalInterface
	private interface Step {
		void run() throws Exception;
	}

	// 한 단계가 실패해도(예: 공공데이터 인증키 없음) 나머지는 계속 실행
	private static void step(String title, Step step) {
		System.out.println("\n▶ " + title);
		try {
			step.run();
		} catch (ServiceException e) {
			System.out.println("  (건너뜀) " + e.getMessage());
		} catch (Exception e) {
			System.out.println("  (오류) " + e);
		}
	}

	private static String cut(String text, int max) {
		String oneLine = text.replaceAll("\\s+", " ").trim();
		return oneLine.length() > max ? oneLine.substring(0, max) : oneLine;
	}
}
