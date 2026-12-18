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

	/** 배심원 논리력 순위 (Elo) - 투표 3회 이상 */
	@Select("""
			SELECT m.member_id, m.nickname, m.elo, m.created_at FROM member m
			WHERE m.role = 'USER' AND m.status = 'ACTIVE' AND m.account_type <> 'GUEST' AND (SELECT COUNT(*) FROM jury_vote v WHERE v.member_id = m.member_id) >= 3
			ORDER BY m.elo DESC, m.member_id LIMIT #{limit}""")
	List<Member> topJurors(int limit);
}
