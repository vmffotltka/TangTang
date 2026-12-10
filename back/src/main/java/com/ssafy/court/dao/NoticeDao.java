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

/** 공지사항 (F19) */
@Mapper
public interface NoticeDao {

	String SELECT = "SELECT n.notice_id AS id, n.member_id, m.nickname, n.title, n.content, n.pinned, n.view_count, n.created_at, n.updated_at FROM notice n LEFT JOIN member m ON m.member_id = n.member_id ";

	@Select(SELECT + "ORDER BY n.pinned DESC, n.notice_id DESC LIMIT #{size} OFFSET #{offset}")
	List<Post> findPage(@Param("size") int size, @Param("offset") int offset);

	@Select("SELECT COUNT(*) FROM notice")
	long count();

	@Select(SELECT + "WHERE n.notice_id = #{id}")
	Post findById(long id);

	@Insert("INSERT INTO notice (member_id, title, content, pinned) VALUES (#{memberId}, #{title}, #{content}, #{pinned})")
	@Options(useGeneratedKeys = true, keyProperty = "id", keyColumn = "notice_id")
	int insert(Post post);

	@Update("UPDATE notice SET title = #{title}, content = #{content}, pinned = #{pinned} WHERE notice_id = #{id}")
	int update(Post post);

	@Delete("DELETE FROM notice WHERE notice_id = #{id}")
	int delete(long id);

	@Update("UPDATE notice SET view_count = view_count + 1 WHERE notice_id = #{id}")
	int increaseView(long id);
}
