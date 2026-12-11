package com.ssafy.court.dao;

import java.util.List;
import java.util.Map;

import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Options;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import com.ssafy.court.domain.Verdict;

@Mapper
public interface VerdictDao {

	@Insert("""
			INSERT INTO verdict (case_id, instance, ruling, order_text, reason, penalty, cited_precedents, cited_laws, public_stats,
			  planner_trace, jury_result, jury_p, jury_d, jury_settle, is_matched)
			VALUES (#{caseId}, #{instance}, #{ruling}, #{orderText}, #{reason}, #{penalty}, #{citedPrecedents}, #{citedLaws}, #{publicStats},
			  #{plannerTrace}, #{juryResult}, #{juryP}, #{juryD}, #{jurySettle}, #{isMatched})""")
	@Options(useGeneratedKeys = true, keyProperty = "verdictId")
	int insert(Verdict verdict);

	@Select("SELECT * FROM verdict WHERE case_id = #{caseId} ORDER BY instance")
	List<Verdict> findByCase(long caseId);

	@Select("SELECT * FROM verdict WHERE case_id = #{caseId} AND instance = #{instance}")
	Verdict find(@Param("caseId") long caseId, @Param("instance") int instance);

	/** 카테고리 과거 판결 분포 (getCategoryStats Tool) - 이번 사건 제외 */
	@Select("""
			SELECT vd.ruling, COUNT(*) AS cnt FROM verdict vd JOIN trial_case c ON c.case_id = vd.case_id
			WHERE c.category = #{category} AND c.case_id <> #{excludeCaseId} AND vd.instance = 1
			GROUP BY vd.ruling""")
	List<Map<String, Object>> categoryRulings(@Param("category") String category, @Param("excludeCaseId") long excludeCaseId);

	@Select("""
			SELECT vd.jury_result AS ruling, COUNT(*) AS cnt FROM verdict vd JOIN trial_case c ON c.case_id = vd.case_id
			WHERE c.category = #{category} AND c.case_id <> #{excludeCaseId} AND vd.instance = 1 AND vd.jury_result IS NOT NULL
			GROUP BY vd.jury_result""")
	List<Map<String, Object>> categoryJury(@Param("category") String category, @Param("excludeCaseId") long excludeCaseId);

	/** 카테고리별 AI vs 민심 일치율 집계 (랭킹 정산 Job) */
	@Select("""
			SELECT c.category, COUNT(*) AS total, COALESCE(SUM(vd.is_matched = 1), 0) AS matched
			FROM verdict vd JOIN trial_case c ON c.case_id = vd.case_id
			WHERE vd.is_matched IS NOT NULL AND vd.instance = 1 GROUP BY c.category""")
	List<Map<String, Object>> matchByCategory();

	@Insert("""
			INSERT INTO match_stats (category, total, matched, rate) VALUES (#{category}, #{total}, #{matched}, #{rate})
			ON DUPLICATE KEY UPDATE total = VALUES(total), matched = VALUES(matched), rate = VALUES(rate)""")
	int upsertMatchStats(@Param("category") String category, @Param("total") long total, @Param("matched") long matched,
			@Param("rate") double rate);

	@Select("SELECT category, total, matched, rate, updated_at FROM match_stats ORDER BY total DESC")
	List<Map<String, Object>> matchStats();
}
