package com.ssafy.court.batch.dao;

import java.time.LocalDate;
import java.util.List;

import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import com.ssafy.court.batch.domain.NewsSource;

/** 수집 뉴스 저장 · 조회 (F902) */
@Mapper
public interface NewsDao {

	/** 같은 URL 은 다시 넣지 않습니다 (url_hash 유니크) - 반환 1 이면 새로 저장 */
	@Insert("""
			INSERT IGNORE INTO news_source (run_date, keyword, title, url, url_hash, press, summary, published_at, status)
			VALUES (#{runDate}, #{keyword}, #{title}, #{url}, #{urlHash}, #{press}, #{summary}, #{publishedAt}, 'COLLECTED')""")
	int insertIgnore(NewsSource news);

	@Select("SELECT * FROM news_source WHERE run_date = #{runDate} AND status = #{status} ORDER BY news_id")
	List<NewsSource> findByStatus(@Param("runDate") LocalDate runDate, @Param("status") String status);

	@Select("SELECT * FROM news_source WHERE run_date = #{runDate} ORDER BY news_id")
	List<NewsSource> findByRunDate(LocalDate runDate);

	@Select("SELECT title FROM news_source WHERE run_date >= #{since} AND status IN ('FILTERED', 'CONVERTED', 'REGISTERED')")
	List<String> recentAcceptedTitles(LocalDate since);

	@Update("UPDATE news_source SET status = 'REJECTED', reject_reason = #{reason} WHERE news_id = #{id}")
	int reject(@Param("id") long id, @Param("reason") String reason);

	@Update("UPDATE news_source SET status = 'FILTERED', keyword = #{keyword}, summary = #{summary} WHERE news_id = #{id}")
	int markFiltered(@Param("id") long id, @Param("keyword") String keyword, @Param("summary") String summary);

	@Update("UPDATE news_source SET status = #{status}, issue_candidate = #{candidate}, debate_score = #{score} WHERE news_id = #{id}")
	int saveCandidate(@Param("id") long id, @Param("status") String status, @Param("candidate") String candidate, @Param("score") Integer score);

	@Update("UPDATE news_source SET status = 'FAILED', reject_reason = #{reason} WHERE news_id = #{id}")
	int fail(@Param("id") long id, @Param("reason") String reason);

	@Select("SELECT * FROM news_source WHERE news_id = #{id}")
	NewsSource findById(long id);

	/** 관리자 화면: 상태별 최근 후보 */
	@Select("SELECT * FROM news_source WHERE status = #{status} ORDER BY run_date DESC, debate_score DESC LIMIT 50")
	List<NewsSource> findRecentByStatus(String status);

	@Update("UPDATE news_source SET status = 'REGISTERED' WHERE news_id = #{id}")
	int markRegistered(long id);
}
