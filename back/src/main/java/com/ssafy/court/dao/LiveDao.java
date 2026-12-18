package com.ssafy.court.dao;

import java.util.List;
import java.util.Map;

import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Options;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import com.ssafy.court.domain.LiveSession;

@Mapper
public interface LiveDao {

	@Insert("INSERT INTO live_session (code, host_id) VALUES (#{code}, #{hostId})")
	@Options(useGeneratedKeys = true, keyProperty = "sessionId")
	int insert(LiveSession session);

	@Select("SELECT * FROM live_session WHERE code = #{code}")
	LiveSession findByCode(String code);

	@Select("SELECT * FROM live_session WHERE code = #{code} FOR UPDATE")
	LiveSession lockByCode(String code);

	@Update("UPDATE live_session SET case_id = #{caseId}, phase = 'VOTING' WHERE session_id = #{sessionId}")
	int open(@Param("sessionId") long sessionId, @Param("caseId") long caseId);

	/** 단계 전환 - from 일 때만 바꿉니다 (마감 버튼을 두 번 눌러도 판결은 한 번). */
	@Update("UPDATE live_session SET phase = #{to} WHERE session_id = #{sessionId} AND phase = #{from}")
	int transition(@Param("sessionId") long sessionId, @Param("from") String from, @Param("to") String to);

	@Insert("INSERT INTO live_round (session_id, case_id) VALUES (#{sessionId}, #{caseId})")
	int insertRound(@Param("sessionId") long sessionId, @Param("caseId") long caseId);

	@Select("SELECT COUNT(*) FROM live_round WHERE session_id = #{sessionId} AND case_id = #{caseId}")
	int roundCount(@Param("sessionId") long sessionId, @Param("caseId") long caseId);

	@Update("UPDATE live_round SET closed_at = NOW() WHERE session_id = #{sessionId} AND case_id = #{caseId} AND closed_at IS NULL")
	int closeRound(@Param("sessionId") long sessionId, @Param("caseId") long caseId);

	@Select("SELECT COUNT(*) FROM live_round WHERE session_id = #{sessionId} AND closed_at IS NOT NULL")
	int closedRounds(long sessionId);

	@Insert("INSERT IGNORE INTO live_juror (session_id, member_id, display_name) VALUES (#{sessionId}, #{memberId}, #{name})")
	int insertJuror(@Param("sessionId") long sessionId, @Param("memberId") long memberId, @Param("name") String name);

	@Select("SELECT display_name FROM live_juror WHERE session_id = #{sessionId} AND member_id = #{memberId}")
	String jurorName(@Param("sessionId") long sessionId, @Param("memberId") long memberId);

	@Select("SELECT COUNT(*) FROM live_juror WHERE session_id = #{sessionId}")
	int jurorCount(long sessionId);

	/** 이번 사건에 이 세션 참가자가 던진 표 - 사건 전체 표(사이트 배심원 포함)와 따로 셉니다. */
	@Select("""
			SELECT COUNT(*) FROM jury_vote v JOIN live_juror j ON j.member_id = v.member_id AND j.session_id = #{sessionId}
			WHERE v.case_id = #{caseId}""")
	int liveVotes(@Param("sessionId") long sessionId, @Param("caseId") long caseId);

	/** 최근 한 줄 의견 (선택은 가림 - 공개 전 블라인드) */
	@Select("""
			SELECT j.display_name AS name, v.opinion FROM jury_vote v
			JOIN live_juror j ON j.member_id = v.member_id AND j.session_id = #{sessionId}
			WHERE v.case_id = #{caseId} ORDER BY v.vote_id DESC LIMIT #{limit}""")
	List<Map<String, Object>> recentOpinions(@Param("sessionId") long sessionId, @Param("caseId") long caseId, @Param("limit") int limit);

	/** 이 세션 참가자의 표만 센 결과 (공개 후) */
	@Select("""
			SELECT v.choice, COUNT(*) AS cnt FROM jury_vote v
			JOIN live_juror j ON j.member_id = v.member_id AND j.session_id = #{sessionId}
			WHERE v.case_id = #{caseId} GROUP BY v.choice""")
	List<Map<String, Object>> liveTally(@Param("sessionId") long sessionId, @Param("caseId") long caseId);

	/**
	 * 족집게 배심원 - 마감된 사건마다 AI 판결(1심)과 같은 쪽을 고른 횟수. 같으면 더 먼저 맞힌 사람이 앞
	 * (사건마다 몇 번째로 들어온 표인지의 합 - 초 단위 시각은 같은 초에 몰리면 가르지 못합니다).
	 * 사건을 띄우기 전에 사이트에서 미리 던진 표는 세지 않습니다.
	 */
	@Select("""
			SELECT j.member_id AS memberId, j.display_name AS name,
			       SUM(v.choice = vd.ruling) AS hits, COUNT(*) AS votes,
			       SUM(CASE WHEN v.choice = vd.ruling THEN v.arrival ELSE 0 END) AS arrivals,
			       (SELECT h.after_elo FROM elo_history h WHERE h.member_id = j.member_id ORDER BY h.history_id DESC LIMIT 1) AS elo
			FROM live_juror j
			JOIN live_round r ON r.session_id = j.session_id AND r.closed_at IS NOT NULL
			JOIN (SELECT x.case_id, x.member_id, x.choice, x.created_at,
			             ROW_NUMBER() OVER (PARTITION BY x.case_id ORDER BY x.vote_id) AS arrival
			      FROM jury_vote x WHERE x.case_id IN (SELECT case_id FROM live_round WHERE session_id = #{sessionId})) v
			  ON v.case_id = r.case_id AND v.member_id = j.member_id AND v.created_at >= r.opened_at
			JOIN verdict vd ON vd.case_id = r.case_id AND vd.instance = 1
			WHERE j.session_id = #{sessionId}
			GROUP BY j.member_id, j.display_name
			HAVING hits > 0
			ORDER BY hits DESC, arrivals ASC, j.member_id
			LIMIT #{limit}""")
	List<Map<String, Object>> sharpshooters(@Param("sessionId") long sessionId, @Param("limit") int limit);

	@Select("SELECT COUNT(*) FROM elo_history WHERE case_id = #{caseId}")
	int eloRows(long caseId);
}
