package com.ssafy.court.dao;

import java.util.List;
import java.util.Map;

import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

/** 판례 벡터 (알고리즘 #3 TF-IDF) */
@Mapper
public interface PrecedentDao {

	/** 판례 문서: 제목 + 요약 + 판결 주문 + 이유 (선고된 사건) */
	@Select("""
			SELECT c.case_id AS caseId, c.category, CONCAT_WS(' ', c.title, c.summary, vd.order_text, vd.reason) AS text
			FROM trial_case c JOIN verdict vd ON vd.case_id = c.case_id AND vd.instance = 1
			WHERE c.status = 'SENTENCED' AND c.blinded = 0 AND c.type = 'PUBLIC'""")
	List<Map<String, Object>> findDocuments();

	@Insert("""
			INSERT INTO precedent_vector (case_id, category, tfidf_json, norm) VALUES (#{caseId}, #{category}, #{json}, #{norm})
			ON DUPLICATE KEY UPDATE category = VALUES(category), tfidf_json = VALUES(tfidf_json), norm = VALUES(norm)""")
	int upsertVector(@Param("caseId") long caseId, @Param("category") String category, @Param("json") String json,
			@Param("norm") double norm);

	@Delete("DELETE FROM precedent_idf")
	int clearIdf();

	@Insert("INSERT INTO precedent_idf (term, idf) VALUES (#{term}, #{idf})")
	int insertIdf(@Param("term") String term, @Param("idf") double idf);

	@Select("SELECT term, idf FROM precedent_idf")
	List<Map<String, Object>> findIdf();

	/** 벡터를 만든 뒤 신고 등으로 가려진 사건은 판례로 인용하지 않도록 검색 때 다시 거릅니다. */
	@Select("<script>SELECT pv.case_id AS caseId, pv.category, pv.tfidf_json AS json, pv.norm FROM precedent_vector pv"
			+ " JOIN trial_case c ON c.case_id = pv.case_id AND c.blinded = 0 AND c.type = 'PUBLIC'"
			+ "<if test='category != null and category != \"\"'> WHERE pv.category = #{category}</if></script>")
	List<Map<String, Object>> findVectors(@Param("category") String category);

	@Select("SELECT COUNT(*) FROM precedent_vector")
	long countVectors();
}
