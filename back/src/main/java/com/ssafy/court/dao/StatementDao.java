package com.ssafy.court.dao;

import java.util.List;

import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Options;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.StatementItem;

@Mapper
public interface StatementDao {

	@Insert("INSERT INTO statement (case_id, side, is_public_defender) VALUES (#{caseId}, #{side}, #{publicDefender})")
	@Options(useGeneratedKeys = true, keyProperty = "statementId")
	int insert(Statement statement);

	@Select("SELECT s.*, s.is_public_defender AS public_defender FROM statement s WHERE s.case_id = #{caseId} AND s.side = #{side}")
	Statement find(@Param("caseId") long caseId, @Param("side") String side);

	@Select("SELECT s.*, s.is_public_defender AS public_defender FROM statement s WHERE s.case_id = #{caseId} ORDER BY s.side DESC")
	List<Statement> findByCase(long caseId);

	@Select("SELECT * FROM statement_item WHERE statement_id = #{statementId} ORDER BY order_no, item_id")
	List<StatementItem> findItems(long statementId);

	@Select("""
			SELECT i.* FROM statement_item i JOIN statement s ON s.statement_id = i.statement_id
			WHERE s.case_id = #{caseId} ORDER BY i.statement_id, i.order_no, i.item_id""")
	List<StatementItem> findCaseItems(long caseId);

	@Insert("INSERT INTO statement_item (statement_id, item_type, slot, content, order_no) VALUES (#{statementId}, #{itemType}, #{slot}, #{content}, #{orderNo})")
	@Options(useGeneratedKeys = true, keyProperty = "itemId")
	int insertItem(StatementItem item);

	@Delete("DELETE FROM statement_item WHERE statement_id = #{statementId}")
	int deleteItems(long statementId);

	@Delete("DELETE FROM statement_item WHERE statement_id = #{statementId} AND slot = #{slot}")
	int deleteSlot(@Param("statementId") long statementId, @Param("slot") String slot);

	@Update("UPDATE statement SET confirmed = 1, confirmed_at = NOW() WHERE statement_id = #{id}")
	int confirm(long id);

	@Update("UPDATE statement SET open_to_jury = #{open} WHERE case_id = #{caseId} AND side = #{side}")
	int updateOpenToJury(@Param("caseId") long caseId, @Param("side") String side, @Param("open") boolean open);

	@Update("UPDATE statement SET is_public_defender = 1 WHERE statement_id = #{id}")
	int markPublicDefender(long id);

	/** 작전 회의를 마칩니다. instruction 이 있으면 다음 라운드에 반영할 작전으로 저장합니다. 라운드마다 한 번. */
	@Update("""
			UPDATE statement SET ready_round = #{round},
			  instruction = IF(#{instruction} IS NULL, instruction, #{instruction}),
			  instruction_used = IF(#{instruction} IS NULL, instruction_used, 0)
			WHERE statement_id = #{id} AND ready_round < #{round}""")
	int finishHuddle(@Param("id") long id, @Param("round") int round, @Param("instruction") String instruction);

	@Update("UPDATE statement SET instruction_used = 1 WHERE statement_id = #{id}")
	int useInstruction(long id);

	@Update("UPDATE statement SET huddle = #{json} WHERE statement_id = #{id}")
	int saveHuddle(@Param("id") long id, @Param("json") String json);
}
