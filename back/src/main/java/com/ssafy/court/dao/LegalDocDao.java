package com.ssafy.court.dao;

import java.util.List;

import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import com.ssafy.court.domain.LegalDoc;

/** 법령 근거 자료 (legal_doc) - legalCorpusJob 이 채우고, LegalSearchService 가 메모리 색인으로 올립니다. */
@Mapper
public interface LegalDocDao {

	/** 같은 조문을 다시 수집하면 갱신. 본문이 바뀐 경우에만 상황 설명 · 임베딩을 지워 다시 만들게 합니다. */
	@Insert("""
			INSERT INTO legal_doc (source_key, law_name, ref, title, content, url, effective_date)
			VALUES (#{sourceKey}, #{lawName}, #{ref}, #{title}, #{content}, #{url}, #{effectiveDate})
			ON DUPLICATE KEY UPDATE
			  gloss = IF(content = VALUES(content), gloss, NULL),
			  embedding = IF(content = VALUES(content), embedding, NULL),
			  embedding_model = IF(content = VALUES(content), embedding_model, NULL),
			  law_name = VALUES(law_name), ref = VALUES(ref), title = VALUES(title), content = VALUES(content),
			  url = VALUES(url), effective_date = VALUES(effective_date)""")
	int upsert(LegalDoc doc);

	/** 이번 수집에 없던 덩어리 정리 (목록에서 뺀 조문, 나누는 방식이 바뀐 조문) - 법령을 정상 수집했을 때만 부릅니다. */
	@Delete("""
			<script>
			DELETE FROM legal_doc WHERE law_name = #{lawName} AND source_key NOT IN
			<foreach collection="keep" item="k" open="(" separator="," close=")">#{k}</foreach>
			</script>""")
	int deleteStale(@Param("lawName") String lawName, @Param("keep") List<String> keep);

	@Select("SELECT * FROM legal_doc ORDER BY doc_id")
	List<LegalDoc> findAll();

	@Select("SELECT * FROM legal_doc WHERE embedding IS NULL OR embedding_model IS NULL OR embedding_model <> #{model} ORDER BY doc_id")
	List<LegalDoc> findNeedingEmbedding(String model);

	@Select("SELECT * FROM legal_doc WHERE gloss IS NULL ORDER BY doc_id")
	List<LegalDoc> findNeedingGloss();

	/** 상황 설명이 바뀌면 임베딩 입력도 바뀌므로 임베딩을 지웁니다. */
	@Update("UPDATE legal_doc SET gloss = #{gloss}, embedding = NULL, embedding_model = NULL WHERE doc_id = #{docId}")
	int updateGloss(@Param("docId") long docId, @Param("gloss") String gloss);

	@Update("UPDATE legal_doc SET embedding = #{embedding}, embedding_model = #{model} WHERE doc_id = #{docId}")
	int updateEmbedding(@Param("docId") long docId, @Param("embedding") byte[] embedding, @Param("model") String model);

	@Select("SELECT COUNT(*) FROM legal_doc")
	int count();
}
