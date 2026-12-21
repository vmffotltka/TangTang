package com.ssafy.court.dao;

import java.util.List;
import java.util.Map;

import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Options;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import com.ssafy.court.domain.JuryVote;

@Mapper
public interface VoteDao {

	@Insert("INSERT INTO jury_vote (case_id, member_id, choice, opinion) VALUES (#{caseId}, #{memberId}, #{choice}, #{opinion})")
	@Options(useGeneratedKeys = true, keyProperty = "voteId")
	int insert(JuryVote vote);

	@Select("SELECT * FROM jury_vote WHERE vote_id = #{id}")
	JuryVote findById(long id);

	@Select("SELECT * FROM jury_vote WHERE case_id = #{caseId} AND member_id = #{memberId}")
	JuryVote findMine(@Param("caseId") long caseId, @Param("memberId") long memberId);

	/** 한 줄 의견 (Wilson score 순) - 투표 선택은 선고 전까지 가립니다(서비스에서 처리) */
	@Select("""
			SELECT v.*, UNIX_TIMESTAMP(v.created_at) * 1000 AS created_at_millis, m.nickname, m.elo FROM jury_vote v JOIN member m ON m.member_id = v.member_id
			WHERE v.case_id = #{caseId} ORDER BY v.wilson_score DESC, v.vote_id""")
	List<JuryVote> findByCase(long caseId);

	@Select("SELECT choice, COUNT(*) AS cnt FROM jury_vote WHERE case_id = #{caseId} GROUP BY choice")
	List<Map<String, Object>> tally(long caseId);

	@Update("UPDATE jury_vote SET like_count = #{up}, dislike_count = #{down}, wilson_score = #{score} WHERE vote_id = #{id}")
	int updateReaction(@Param("id") long id, @Param("up") int up, @Param("down") int down, @Param("score") double score);

	@Select("SELECT vote_id, like_count, dislike_count FROM jury_vote")
	List<JuryVote> findAllReactionCounts();

	// ---------------------------------------------------- 추천 (reaction)
	@Insert("""
			INSERT INTO reaction (target_type, target_id, member_id, up) VALUES (#{type}, #{id}, #{memberId}, #{up})
			ON DUPLICATE KEY UPDATE up = VALUES(up)""")
	int react(@Param("type") String type, @Param("id") long id, @Param("memberId") long memberId, @Param("up") boolean up);

	@Delete("DELETE FROM reaction WHERE target_type = #{type} AND target_id = #{id} AND member_id = #{memberId}")
	int unreact(@Param("type") String type, @Param("id") long id, @Param("memberId") long memberId);

	@Select("SELECT COALESCE(SUM(up = 1), 0) AS up, COALESCE(SUM(up = 0), 0) AS down FROM reaction WHERE target_type = #{type} AND target_id = #{id}")
	Map<String, Object> reactionCounts(@Param("type") String type, @Param("id") long id);

	@Select("SELECT up FROM reaction WHERE target_type = #{type} AND target_id = #{id} AND member_id = #{memberId}")
	Boolean myReaction(@Param("type") String type, @Param("id") long id, @Param("memberId") long memberId);

	/** 회원 전적: 배심원으로 참여한 판결 중 다수결과 같은 선택 비율 */
	@Select("""
			SELECT COUNT(*) AS total, COALESCE(SUM(v.choice = vd.jury_result), 0) AS matched
			FROM jury_vote v JOIN verdict vd ON vd.case_id = v.case_id AND vd.instance = 1
			WHERE v.member_id = #{memberId}""")
	Map<String, Object> juryRecord(long memberId);
}
