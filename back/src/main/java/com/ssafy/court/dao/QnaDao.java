package com.ssafy.court.dao;

import java.util.List;

import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Options;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import com.ssafy.court.domain.Qna;

/** QnA (F28) */
@Mapper
public interface QnaDao {

	String SELECT = """
			SELECT q.*, m.nickname, a.nickname AS answerer_nickname FROM qna q
			LEFT JOIN member m ON m.member_id = q.member_id LEFT JOIN member a ON a.member_id = q.answered_by
			""";

	@Select("<script>" + SELECT + "<if test='status != null and status != \"\"'> WHERE q.status = #{status}</if>"
			+ " ORDER BY q.qna_id DESC LIMIT #{size} OFFSET #{offset}</script>")
	List<Qna> findPage(@Param("status") String status, @Param("size") int size, @Param("offset") int offset);

	@Select("<script>SELECT COUNT(*) FROM qna q<if test='status != null and status != \"\"'> WHERE q.status = #{status}</if></script>")
	long count(@Param("status") String status);

	@Select(SELECT + "WHERE q.qna_id = #{id}")
	Qna findById(long id);

	@Insert("INSERT INTO qna (member_id, title, content) VALUES (#{memberId}, #{title}, #{content})")
	@Options(useGeneratedKeys = true, keyProperty = "qnaId")
	int insert(Qna qna);

	@Update("UPDATE qna SET title = #{title}, content = #{content} WHERE qna_id = #{qnaId}")
	int update(Qna qna);

	@Delete("DELETE FROM qna WHERE qna_id = #{id}")
	int delete(long id);

	@Update("UPDATE qna SET answer = #{answer}, answered_by = #{adminId}, status = 'DONE', answered_at = NOW() WHERE qna_id = #{id}")
	int answer(@Param("id") long id, @Param("answer") String answer, @Param("adminId") long adminId);
}
