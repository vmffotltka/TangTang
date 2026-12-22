package com.ssafy.court.dao;

import java.util.List;

import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Options;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import com.ssafy.court.domain.Comment;

/** 댓글 - 사건 방청석(CASE) · 자유게시판(BOARD) (F20) */
@Mapper
public interface CommentDao {

	@Select("""
			SELECT cm.*, UNIX_TIMESTAMP(cm.created_at) * 1000 AS created_at_millis, m.nickname, m.elo FROM comment cm LEFT JOIN member m ON m.member_id = cm.member_id
			WHERE cm.target_type = #{type} AND cm.target_id = #{id} AND cm.blinded = 0 ORDER BY cm.comment_id""")
	List<Comment> findByTarget(@Param("type") String type, @Param("id") long id);

	@Select("SELECT * FROM comment WHERE comment_id = #{id}")
	Comment findById(long id);

	@Insert("INSERT INTO comment (target_type, target_id, member_id, content) VALUES (#{targetType}, #{targetId}, #{memberId}, #{content})")
	@Options(useGeneratedKeys = true, keyProperty = "commentId")
	int insert(Comment comment);

	@Update("UPDATE comment SET content = #{content} WHERE comment_id = #{id}")
	int updateContent(@Param("id") long id, @Param("content") String content);

	@Delete("DELETE FROM comment WHERE comment_id = #{id}")
	int delete(long id);

	@Update("UPDATE comment SET blinded = #{blinded} WHERE comment_id = #{id}")
	int updateBlinded(@Param("id") long id, @Param("blinded") boolean blinded);
}
