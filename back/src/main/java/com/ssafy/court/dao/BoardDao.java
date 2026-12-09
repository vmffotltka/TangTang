package com.ssafy.court.dao;

import java.util.List;

import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Options;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import com.ssafy.court.domain.Post;

/** 자유게시판 (F20) */
@Mapper
public interface BoardDao {

	String SELECT = """
			SELECT b.board_id AS id, b.member_id, m.nickname, b.title, b.content, b.view_count, b.blinded, b.created_at, b.updated_at,
			  (SELECT COUNT(*) FROM comment cm WHERE cm.target_type = 'BOARD' AND cm.target_id = b.board_id AND cm.blinded = 0) AS comment_count
			FROM board b LEFT JOIN member m ON m.member_id = b.member_id
			""";

	@Select("<script>" + SELECT + """
			WHERE b.blinded = 0
			<if test='q != null and q != ""'> AND (b.title LIKE CONCAT('%', #{q}, '%') OR b.content LIKE CONCAT('%', #{q}, '%'))</if>
			ORDER BY b.board_id DESC LIMIT #{size} OFFSET #{offset}</script>""")
	List<Post> findPage(@Param("q") String q, @Param("size") int size, @Param("offset") int offset);

	@Select("<script>SELECT COUNT(*) FROM board b WHERE b.blinded = 0"
			+ "<if test='q != null and q != \"\"'> AND (b.title LIKE CONCAT('%', #{q}, '%') OR b.content LIKE CONCAT('%', #{q}, '%'))</if></script>")
	long count(@Param("q") String q);

	@Select(SELECT + "WHERE b.board_id = #{id}")
	Post findById(long id);

	@Insert("INSERT INTO board (member_id, title, content) VALUES (#{memberId}, #{title}, #{content})")
	@Options(useGeneratedKeys = true, keyProperty = "id", keyColumn = "board_id")
	int insert(Post post);

	@Update("UPDATE board SET title = #{title}, content = #{content} WHERE board_id = #{id}")
	int update(Post post);

	@Delete("DELETE FROM board WHERE board_id = #{id}")
	int delete(long id);

	@Update("UPDATE board SET view_count = view_count + 1 WHERE board_id = #{id}")
	int increaseView(long id);

	@Update("UPDATE board SET blinded = #{blinded} WHERE board_id = #{id}")
	int updateBlinded(@Param("id") long id, @Param("blinded") boolean blinded);
}
