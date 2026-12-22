package com.ssafy.court.dao;

import java.util.List;

import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Options;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import com.ssafy.court.domain.Member;

@Mapper
public interface MemberDao {

	@Insert("INSERT INTO member (email, password, nickname, bio) VALUES (#{email}, #{password}, #{nickname}, #{bio})")
	@Options(useGeneratedKeys = true, keyProperty = "memberId")
	int insert(Member member);

	@Insert("INSERT INTO member (email, password, nickname, account_type) VALUES (NULL, #{password}, #{nickname}, 'GUEST')")
	@Options(useGeneratedKeys = true, keyProperty = "memberId")
	int insertGuest(Member member);

	@Select("SELECT * FROM member WHERE member_id = #{id}")
	Member findById(long id);

	@Select("SELECT * FROM member WHERE email = #{email}")
	Member findByEmail(String email);

	@Update("UPDATE member SET nickname = #{nickname} WHERE member_id = #{id}")
	int updateNickname(@Param("id") long id, @Param("nickname") String nickname);

	@Update("UPDATE member SET bio = #{bio} WHERE member_id = #{id}")
	int updateBio(@Param("id") long id, @Param("bio") String bio);

	@Update("UPDATE member SET password = #{password} WHERE member_id = #{id}")
	int updatePassword(@Param("id") long id, @Param("password") String password);

	@Update("UPDATE member SET elo = #{elo} WHERE member_id = #{id}")
	int updateElo(@Param("id") long id, @Param("elo") int elo);

	/**
	 * 탈퇴 (F1308) - 행을 지우지 않고 비활성화합니다. 이메일 · 닉네임은 익명 값으로 바꿔 같은 이메일로 다시 가입할 수 있게 하고,
	 * 비밀번호는 쓸 수 없는 값으로 덮어 로그인을 막습니다. 사건 · 투표 · 글은 "탈퇴한 회원"으로 남습니다.
	 */
	@Update("""
			UPDATE member SET status = 'WITHDRAWN', withdrawn_at = NOW(), password = #{password},
			  email = CONCAT('withdrawn-', member_id, '@deleted.local'), nickname = CONCAT('탈퇴회원', member_id), bio = NULL
			WHERE member_id = #{id} AND status = 'ACTIVE'""")
	int withdraw(@Param("id") long id, @Param("password") String unusablePassword);

	@Select("SELECT COUNT(*) FROM member WHERE member_id = #{id} AND status = 'ACTIVE'")
	boolean isActive(long id);

	@Select("SELECT COUNT(*) FROM member WHERE status = 'ACTIVE'")
	long countAll();

	@Select("""
			SELECT h.before_elo AS beforeElo, h.after_elo AS afterElo, h.created_at AS createdAt, c.case_id AS caseId, c.case_no AS caseNo, c.title
			FROM elo_history h JOIN trial_case c ON c.case_id = h.case_id WHERE h.member_id = #{memberId} ORDER BY h.history_id DESC LIMIT 10""")
	List<java.util.Map<String, Object>> eloHistory(long memberId);

	/** 랭킹에 오르는 배심원 - 투표 3회 이상인 일반 회원 */
	String RANKED = "m.role = 'USER' AND m.status = 'ACTIVE' AND m.account_type <> 'GUEST' AND (SELECT COUNT(*) FROM jury_vote v WHERE v.member_id = m.member_id) >= 3";
	/** 배심원 전적 - 투표 수, 판결이 난 투표 수, 다수 의견과 같았던 수, 최근 7일 점수 변동 */
	String JUROR_COLUMNS = """
			m.member_id AS memberId, m.nickname, m.elo,
			  (SELECT COUNT(*) FROM jury_vote v WHERE v.member_id = m.member_id) AS votes,
			  (SELECT COUNT(*) FROM jury_vote v JOIN verdict vd ON vd.case_id = v.case_id AND vd.instance = 1
			    WHERE v.member_id = m.member_id AND vd.jury_result IS NOT NULL) AS settled,
			  (SELECT COUNT(*) FROM jury_vote v JOIN verdict vd ON vd.case_id = v.case_id AND vd.instance = 1
			    WHERE v.member_id = m.member_id AND v.choice = vd.jury_result) AS hits,
			  (SELECT COALESCE(SUM(h.after_elo - h.before_elo), 0) FROM elo_history h
			    WHERE h.member_id = m.member_id AND h.created_at >= DATE_SUB(NOW(), INTERVAL 7 DAY)) AS weekDelta""";

	/** 배심원 논리력 순위 (Elo) */
	@Select("SELECT " + JUROR_COLUMNS + " FROM member m WHERE " + RANKED + " ORDER BY m.elo DESC, m.member_id LIMIT #{limit}")
	List<java.util.Map<String, Object>> topJurors(int limit);

	@Select("SELECT " + JUROR_COLUMNS + ", m.account_type AS accountType FROM member m WHERE m.member_id = #{id}")
	java.util.Map<String, Object> jurorStats(long id);

	/** 점수가 elo 일 때의 순위 (본인 제외, 동점이면 먼저 가입한 회원이 앞) */
	@Select("SELECT COUNT(*) + 1 FROM member m WHERE " + RANKED
			+ " AND m.member_id <> #{memberId} AND (m.elo > #{elo} OR (m.elo = #{elo} AND m.member_id < #{memberId}))")
	int rankAt(@Param("memberId") long memberId, @Param("elo") int elo);

	@Select("SELECT COUNT(*) FROM member m WHERE " + RANKED)
	int countRanked();

	@Select("SELECT before_elo AS beforeElo, after_elo AS afterElo FROM elo_history WHERE member_id = #{memberId} AND case_id = #{caseId}")
	java.util.Map<String, Object> eloChange(@Param("memberId") long memberId, @Param("caseId") long caseId);
}
