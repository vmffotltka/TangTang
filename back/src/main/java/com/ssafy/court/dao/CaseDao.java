package com.ssafy.court.dao;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Options;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import com.ssafy.court.domain.TrialCase;

@Mapper
public interface CaseDao {

	String COLUMNS = """
			c.*, p.nickname AS plaintiff_nickname, d.nickname AS defendant_nickname,
			(SELECT COUNT(*) FROM jury_vote v WHERE v.case_id = c.case_id) AS vote_count,
			(SELECT vd.ruling FROM verdict vd WHERE vd.case_id = c.case_id ORDER BY vd.instance DESC LIMIT 1) AS ruling,
			(SELECT vd.is_matched FROM verdict vd WHERE vd.case_id = c.case_id ORDER BY vd.instance DESC LIMIT 1) AS matched
			FROM trial_case c
			LEFT JOIN member p ON p.member_id = c.plaintiff_id
			LEFT JOIN member d ON d.member_id = c.defendant_id
			""";

	String FILTER = """
			<where>
			  c.blinded = 0 AND c.deleted_at IS NULL
			  <choose>
			    <when test="status == 'ACTIVE'">AND c.status IN ('FILED','CONSULTING','ARGUING','DELIBERATING','JUDGING','RECESS')</when>
			    <when test="status == 'ENDED'">AND c.status IN ('SENTENCED','CLOSED')</when>
			    <when test='status != null and status != ""'>AND c.status = #{status}</when>
			  </choose>
			  <if test='category != null and category != ""'> AND c.category = #{category}</if>
			  <if test='type != null and type != ""'> AND c.type = #{type}</if>
			  <if test='q != null and q != ""'> AND (c.title LIKE CONCAT('%', #{q}, '%') OR c.summary LIKE CONCAT('%', #{q}, '%'))</if>
			  <if test='memberId != null'> AND (c.plaintiff_id = #{memberId} OR c.defendant_id = #{memberId})</if>
			</where>
			""";

	@Insert("""
			INSERT INTO trial_case (title, category, summary, relation, type, status, plaintiff_id, invite_code, response_deadline,
			  vote_deadline, source_news_id, current_round)
			VALUES (#{title}, #{category}, #{summary}, #{relation}, #{type}, #{status}, #{plaintiffId}, #{inviteCode}, #{responseDeadline},
			  #{voteDeadline}, #{sourceNewsId}, #{currentRound})""")
	@Options(useGeneratedKeys = true, keyProperty = "caseId")
	int insert(TrialCase c);

	@Update("UPDATE trial_case SET case_no = #{caseNo} WHERE case_id = #{caseId}")
	int updateCaseNo(@Param("caseId") long caseId, @Param("caseNo") String caseNo);

	@Select("SELECT " + COLUMNS + " WHERE c.case_id = #{id} AND c.deleted_at IS NULL")
	TrialCase findById(long id);

	/** 투표·댓글 조회 권한 확인에는 판결 집계, 회원 조인, 사건 본문이 필요하지 않습니다. */
	@Select("SELECT case_id, type, status, plaintiff_id, defendant_id, blinded, vote_deadline, up_count, down_count FROM trial_case WHERE case_id = #{id} AND deleted_at IS NULL")
	TrialCase findAccess(long id);

	@Select("SELECT * FROM trial_case WHERE case_id = #{id} AND deleted_at IS NULL FOR UPDATE")
	TrialCase lockById(long id);

	@Select("SELECT " + COLUMNS + " WHERE c.invite_code = #{code} AND c.deleted_at IS NULL AND c.status != 'CLOSED'")
	TrialCase findByInviteCode(String code);

	@Select("<script>SELECT " + COLUMNS + FILTER + """
			<choose>
			  <when test='sort == "popular"'> ORDER BY c.wilson_score DESC, c.case_id DESC</when>
			  <when test='sort == "activeFirst"'>
			    <bind name="now" value="@java.time.LocalDateTime@now()" />
			    ORDER BY CASE
			      WHEN c.status = 'DELIBERATING' AND c.vote_deadline > #{now} THEN 0
			      WHEN c.status IN ('FILED','CONSULTING','ARGUING','DELIBERATING','JUDGING','RECESS') THEN 1
			      ELSE 2 END, c.case_id DESC
			  </when>
			  <otherwise> ORDER BY c.case_id DESC</otherwise>
			</choose>
			LIMIT #{size} OFFSET #{offset}</script>""")
	List<TrialCase> search(@Param("status") String status, @Param("category") String category, @Param("type") String type,
			@Param("q") String q, @Param("memberId") Long memberId, @Param("sort") String sort,
			@Param("size") int size, @Param("offset") int offset);

	@Select("<script>SELECT COUNT(*) FROM trial_case c" + FILTER + "</script>")
	long count(@Param("status") String status, @Param("category") String category, @Param("type") String type,
			@Param("q") String q, @Param("memberId") Long memberId);

	/** 진술서 확정 전 정보 수정. 서비스에서 사건 행을 잠근 뒤 확인합니다. */
	@Update("""
			UPDATE trial_case SET title = #{title}, category = #{category}, summary = #{summary}, relation = #{relation}
			WHERE case_id = #{id} AND status IN ('FILED', 'CONSULTING') AND deleted_at IS NULL""")
	int updateInfo(@Param("id") long id, @Param("title") String title, @Param("category") String category,
			@Param("summary") String summary, @Param("relation") String relation);

	/** 삭제·합의 종료·선고된 기록은 탈퇴를 막지 않습니다. */
	@Select("SELECT COUNT(*) FROM trial_case WHERE (plaintiff_id = #{memberId} OR defendant_id = #{memberId}) AND deleted_at IS NULL AND status NOT IN ('SENTENCED', 'CLOSED', 'DELETED')")
	int countOpenAsParty(long memberId);

	@Update("UPDATE trial_case SET status = #{status} WHERE case_id = #{id} AND status NOT IN ('CLOSED', 'DELETED')")
	int updateStatus(@Param("id") long id, @Param("status") String status);

	/** 상태 전이를 원자적으로: 기대한 상태일 때만 바꿉니다 (중복 실행 방지) */
	@Update("UPDATE trial_case SET status = #{to} WHERE case_id = #{id} AND status = #{from}")
	int transition(@Param("id") long id, @Param("from") String from, @Param("to") String to);

	@Update("UPDATE trial_case SET defendant_id = #{defendantId}, status = IF(status = 'FILED', 'CONSULTING', status) WHERE case_id = #{id} AND type = 'PRIVATE' AND defendant_id IS NULL AND deleted_at IS NULL AND status IN ('FILED', 'CONSULTING')")
	int acceptInvite(@Param("id") long id, @Param("defendantId") long defendantId);

	@Update("UPDATE trial_case SET status = 'CLOSED', closed_at = NOW() WHERE case_id = #{id} AND type = 'CONSULT' AND status = 'CONSULTING' AND deleted_at IS NULL")
	int finishConsultation(long id);

	/** 변론 근거 (EvidenceDesk) - 재판마다 한 번 고르고 저장합니다. */
	@Select("SELECT evidence FROM trial_case WHERE case_id = #{id}")
	String findEvidence(long id);

	@Update("UPDATE trial_case SET evidence = #{json} WHERE case_id = #{id}")
	int saveEvidence(@Param("id") long id, @Param("json") String json);

	/** 라운드 선점: 직전 라운드가 prev 일 때만 next 로 (스케줄러 · 당사자 요청이 겹쳐도 한 번만 진행) */
	@Update("UPDATE trial_case SET current_round = #{next} WHERE case_id = #{id} AND current_round = #{prev} AND status = 'ARGUING'")
	int claimRound(@Param("id") long id, @Param("prev") int prev, @Param("next") int next);

	@Update("UPDATE trial_case SET current_round = #{round} WHERE case_id = #{id} AND status NOT IN ('CLOSED', 'DELETED')")
	int updateRound(@Param("id") long id, @Param("round") int round);

	@Update("UPDATE trial_case SET status = 'DELIBERATING', vote_deadline = #{deadline} WHERE case_id = #{id} AND status NOT IN ('CLOSED', 'DELETED')")
	int startDeliberation(@Param("id") long id, @Param("deadline") LocalDateTime deadline);

	/** 양측이 동의한 당사자 사건을 공개합니다. 쓰임이 끝난 초대 코드는 함께 지웁니다. */
	@Update("UPDATE trial_case SET type = 'PUBLIC', invite_code = NULL WHERE case_id = #{id} AND type = 'PRIVATE' AND status NOT IN ('CLOSED', 'DELETED')")
	int publish(long id);

	@Update("UPDATE trial_case SET type = 'PRIVATE' WHERE case_id = #{id} AND type = 'PUBLIC' AND plaintiff_id IS NOT NULL")
	int unpublish(long id);

	@Update("UPDATE trial_case SET vote_deadline = #{deadline} WHERE case_id = #{id} AND status NOT IN ('CLOSED', 'DELETED')")
	int updateVoteDeadline(@Param("id") long id, @Param("deadline") LocalDateTime deadline);

	@Update("UPDATE trial_case SET status = 'SENTENCED', sentenced_at = NOW(), closure_request_id = NULL, closure_requested_by = NULL, closure_requested_at = NULL WHERE case_id = #{id} AND status = 'JUDGING'")
	int sentence(long id);

	@Update("UPDATE trial_case SET status = 'RECESS', recess_count = recess_count + 1 WHERE case_id = #{id} AND status = 'JUDGING'")
	int recess(long id);

	@Update("UPDATE trial_case SET view_count = view_count + 1 WHERE case_id = #{id}")
	int increaseView(long id);

	@Update("UPDATE trial_case SET up_count = #{up}, down_count = #{down}, wilson_score = #{score} WHERE case_id = #{id}")
	int updateReaction(@Param("id") long id, @Param("up") int up, @Param("down") int down, @Param("score") double score);

	@Update("UPDATE trial_case SET blinded = #{blinded} WHERE case_id = #{id}")
	int updateBlinded(@Param("id") long id, @Param("blinded") boolean blinded);

	/** 메인 "심리 중인 사건" 후보 (층화 추출 전 전체) - 당사자인 사건은 제외 */
	@Select("<script>SELECT " + COLUMNS + """
			WHERE c.type = 'PUBLIC' AND c.status = 'DELIBERATING' AND c.blinded = 0
			<if test='memberId != null'> AND NOT (c.plaintiff_id &lt;=&gt; #{memberId}) AND NOT (c.defendant_id &lt;=&gt; #{memberId})</if>
			</script>""")
	List<TrialCase> deliberating(@Param("memberId") Long memberId);

	/** 오늘의 사건 (최근 등록된 공개 사건) */
	@Select("SELECT " + COLUMNS + " WHERE c.type = 'PUBLIC' AND c.blinded = 0 AND c.deleted_at IS NULL AND c.status != 'CLOSED' ORDER BY c.case_id DESC LIMIT #{limit}")
	List<TrialCase> latestPublic(int limit);

	@Select("SELECT " + COLUMNS + " WHERE c.type = 'PUBLIC' AND c.status = 'SENTENCED' AND c.blinded = 0 ORDER BY c.wilson_score DESC, c.case_id DESC LIMIT #{limit}")
	List<TrialCase> popularSentenced(int limit);

	@Select("SELECT status, COUNT(*) AS cnt FROM trial_case WHERE deleted_at IS NULL GROUP BY status")
	List<Map<String, Object>> countByStatus();

	// ------------------------------------------------------------ 배치용 조회
	/** 국선변호인 배정 대상: 응답 기한이 지났고 원고 진술서는 확정, 피고 진술서는 미확정 */
	@Select("""
			SELECT c.* FROM trial_case c
			JOIN statement sp ON sp.case_id = c.case_id AND sp.side = 'P' AND sp.confirmed = 1
			LEFT JOIN statement sd ON sd.case_id = c.case_id AND sd.side = 'D'
			WHERE c.status IN ('FILED', 'CONSULTING') AND c.response_deadline < #{now}
			  AND (sd.statement_id IS NULL OR sd.confirmed = 0)
			ORDER BY c.case_id""")
	List<TrialCase> findDefenderTargets(LocalDateTime now);

	/** 다음 라운드를 진행할 변론 중 사건: 마지막 변론(없으면 접수 시각)이 interval 이전. 생성하다 멈춘 사건(0라운드, 한쪽만 있는 라운드)도 다시 시도합니다. */
	@Select("""
			SELECT c.* FROM trial_case c
			WHERE c.status = 'ARGUING' AND c.current_round BETWEEN 0 AND 3
			  AND COALESCE((SELECT MAX(a.created_at) FROM argument a WHERE a.case_id = c.case_id), c.created_at) < #{before}
			ORDER BY c.case_id""")
	List<TrialCase> findStaleDebates(LocalDateTime before);

	/** 판결 대상: 투표 마감된 심리 중 사건 + 휴정(재시도) */
	@Select("""
			SELECT c.* FROM trial_case c
			WHERE (c.status = 'DELIBERATING' AND c.vote_deadline < #{now}) OR (c.status = 'RECESS' AND c.recess_count < 5)
			ORDER BY c.case_id""")
	List<TrialCase> findVerdictTargets(LocalDateTime now);

	@Select("SELECT * FROM trial_case WHERE type = 'PUBLIC' AND status = 'SENTENCED' AND sentenced_at >= #{from} AND sentenced_at < #{to} AND blinded = 0")
	List<TrialCase> findSentencedBetween(@Param("from") LocalDateTime from, @Param("to") LocalDateTime to);

	@Select("SELECT * FROM trial_case WHERE type = 'PUBLIC' AND status = 'SENTENCED'")
	List<TrialCase> findAllSentenced();

	@Select("""
			SELECT c.* FROM trial_case c WHERE c.status = 'SENTENCED'
			  AND NOT EXISTS (SELECT 1 FROM elo_history h WHERE h.case_id = c.case_id)
			  AND EXISTS (SELECT 1 FROM jury_vote v WHERE v.case_id = c.case_id)
			ORDER BY c.sentenced_at""")
	List<TrialCase> findSentencedWithoutElo();

	@Select("SELECT case_id, up_count, down_count FROM trial_case")
	List<TrialCase> findAllReactionCounts();

	@Update("UPDATE trial_case SET status = 'DELETED', deleted_at = NOW(), invite_code = NULL WHERE case_id = #{id} AND plaintiff_id = #{memberId} AND defendant_id IS NULL AND status NOT IN ('SENTENCED', 'CLOSED', 'DELETED')")
	int deleteUnjoined(@Param("id") long id, @Param("memberId") long memberId);

	@Update("UPDATE trial_case SET closure_request_id = #{requestId}, closure_requested_by = #{memberId}, closure_requested_at = NOW() WHERE case_id = #{id}")
	int requestClosure(@Param("id") long id, @Param("requestId") String requestId, @Param("memberId") long memberId);

	@Update("UPDATE trial_case SET closure_request_id = NULL, closure_requested_by = NULL, closure_requested_at = NULL WHERE case_id = #{id} AND closure_request_id = #{requestId}")
	int clearClosure(@Param("id") long id, @Param("requestId") String requestId);

	@Update("UPDATE trial_case SET status = 'CLOSED', type = 'PRIVATE', closed_at = NOW(), invite_code = NULL, closure_request_id = NULL, closure_requested_by = NULL, closure_requested_at = NULL WHERE case_id = #{id} AND closure_request_id = #{requestId} AND status NOT IN ('SENTENCED', 'CLOSED', 'DELETED')")
	int closeByAgreement(@Param("id") long id, @Param("requestId") String requestId);
}
