package com.ssafy.enjoytrip.db;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

import javax.sql.DataSource;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

/**
 * DB 제약조건 통합 테스트 - db/enjoytrip.sql 로 만든 DB(더미 데이터 포함)에서 실행합니다.
 * 모든 변경은 트랜잭션 안에서 하고 끝나면 롤백하므로 데이터는 바뀌지 않습니다.
 * DB 에 접속할 수 없거나 더미 데이터가 없으면 건너뜁니다.
 * 매퍼를 거치지 않고 SQL 을 직접 실행해 DB 제약(CHECK · FK · UNIQUE) 자체를 확인합니다. (연결은 Spring 의 DataSource)
 */
@SpringBootTest
class SchemaConstraintTest {

	// MySQL 오류 코드
	private static final int CHECK_VIOLATED = 3819;
	private static final int FK_PARENT_ROW = 1451; // 참조하는 자식 행이 있어 삭제 불가
	private static final int FK_NO_PARENT = 1452; // 참조할 부모 행이 없음
	private static final int DUPLICATE_KEY = 1062;

	@Autowired
	DataSource dataSource;

	private Connection conn;

	@BeforeEach
	void open() throws SQLException {
		try {
			conn = dataSource.getConnection();
		} catch (SQLException e) {
			assumeTrue(false, "DB 에 접속할 수 없어 건너뜁니다: " + e.getMessage());
		}
		assumeTrue(count("select count(*) from trip_plan where plan_id = 1") == 1, "더미 데이터(data-dummy.sql)가 없어 건너뜁니다.");
		conn.setAutoCommit(false);
	}

	@AfterEach
	void rollback() throws SQLException {
		if (conn == null) return;
		conn.rollback();
		conn.close();
	}

	@Test
	void check_planPeriodAndBudget() {
		assertError(CHECK_VIOLATED, "insert into trip_plan (member_id, title, start_date, end_date) values ('ssafy', 't', '2026-12-02', '2026-12-01')");
		assertError(CHECK_VIOLATED, "insert into trip_plan (member_id, title, start_date, end_date) values ('ssafy', 't', '2026-12-01', '2027-01-15')");
		assertError(CHECK_VIOLATED, "insert into trip_plan (member_id, title, start_date, end_date, budget) values ('ssafy', 't', '2026-12-01', '2026-12-01', -1)");
	}

	@Test
	void check_coordinatesInKorea_andHotplaceType() {
		assertError(CHECK_VIOLATED, "insert into attraction (content_id, content_type_id, title, latitude, longitude) values ('999999999', 12, 't', 0, 0)");
		assertError(CHECK_VIOLATED, "insert into hotplace (member_id, name, visit_date, place_type, description, image_file, latitude, longitude) "
				+ "values ('ssafy', 't', '2026-10-01', '공항', 'd', 'x.jpg', 37.5, 127.0)");
	}

	@Test
	void check_memberIdPattern() {
		assertError(CHECK_VIOLATED, "insert into members (member_id, member_name, member_password, email_id, email_domain, sido_code) "
				+ "values ('Bad-Id', 'n', 'p', 'e', 'naver.com', '11')");
	}

	@Test
	void compositeForeignKey_rejectsGugunOfAnotherSido() {
		// 110 은 서울에서는 종로구지만 세종(36)에는 110 만 있고, 부산(26) 999 는 없음
		assertError(FK_NO_PARENT, "insert into members (member_id, member_name, member_password, email_id, email_domain, sido_code, gugun_code) "
				+ "values ('tester01', 'n', 'p', 'e', 'naver.com', '26', '999')");
	}

	@Test
	void restrict_attractionInPlanCannotBeDeleted() {
		assertError(FK_PARENT_ROW, "delete from attraction where content_id = '126081'"); // 해운대해수욕장 (계획 1)
	}

	@Test
	void unique_sameAttractionTwiceInPlan() {
		assertError(DUPLICATE_KEY, "insert into trip_plan_place (plan_id, seq, content_id, day) values (1, 99, '126081', 1)");
	}

	@Test
	void cascade_withdrawRemovesMembersData() throws SQLException {
		assertTrue(count("select count(*) from board where member_id = 'travel01'") > 0);
		assertTrue(count("select count(*) from trip_plan where member_id = 'travel01'") > 0);
		execute("delete from members where member_id = 'travel01'");
		assertEquals(0, count("select count(*) from board where member_id = 'travel01'"));
		assertEquals(0, count("select count(*) from board_comment where member_id = 'travel01'"));
		assertEquals(0, count("select count(*) from trip_plan where member_id = 'travel01'"));
		assertEquals(0, count("select count(*) from trip_plan_place where plan_id = 2"));
	}

	@Test
	void cascade_deleteArticleRemovesComments() throws SQLException {
		assertTrue(count("select count(*) from board_comment where article_no = 19") > 0);
		execute("delete from board where article_no = 19");
		assertEquals(0, count("select count(*) from board_comment where article_no = 19"));
	}

	@Test
	void view_boardCommentCountMatches() throws SQLException {
		assertEquals(count("select count(*) from board_comment where article_no = 3"),
				count("select comment_count from v_board where article_no = 3"));
	}

	@Test
	void view_planPlacesJoinAttraction() throws SQLException {
		assertEquals(count("select count(*) from trip_plan_place where plan_id = 1"),
				count("select count(*) from v_trip_plan_place where plan_id = 1 and title is not null"));
	}

	private void assertError(int expectedCode, String sql) {
		SQLException e = assertThrows(SQLException.class, () -> execute(sql), sql);
		assertEquals(expectedCode, e.getErrorCode(), e.getMessage());
	}

	private void execute(String sql) throws SQLException {
		try (PreparedStatement pstmt = conn.prepareStatement(sql)) {
			pstmt.executeUpdate();
		}
	}

	private int count(String sql) throws SQLException {
		try (PreparedStatement pstmt = conn.prepareStatement(sql); ResultSet rs = pstmt.executeQuery()) {
			return rs.next() ? rs.getInt(1) : 0;
		}
	}
}
