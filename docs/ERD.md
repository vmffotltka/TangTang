# 탕탕 ER Diagram

> 명세서 1.2 Database "ER Diagram 및 정규화 결과를 기반으로 테이블을 구성한다", 1.6 산출물 "ER Diagram".
> [back/db/schema.sql](../back/db/schema.sql) 에서 바로 뽑은 그림입니다 (24개 테이블). Spring Batch 메타 테이블(`BATCH_*`)은 서버 시작 때 자동으로 만들어지므로 뺐습니다.
> 기획서 10장의 ERD(19개)는 기획 단계 초안이고, 이 문서가 최종입니다.

![ER Diagram](images/erd.png)

- 실선은 외래 키(FK), 점선은 FK 없이 `target_type + target_id` 처럼 여러 테이블을 가리키는 **논리 참조**입니다.
- `||` 필수 1, `|o` 선택 1, `o{` 0개 이상, `o|` 0 또는 1.

## 테이블 구성

| 영역 | 테이블 | 설명 |
|---|---|---|
| 회원 | `member` | 회원. 이메일 · 닉네임 UK, BCrypt 비밀번호, 배심원 Elo, 탈퇴 상태(`status`, `withdrawn_at`) |
| 사건 (자율 도메인 핵심) | `trial_case` | 사건. 원고 · 피고 FK, 상태, 초대 코드 UK, 응답 · 투표 기한, 인기 점수 |
| 상담 · 진술 | `consult_message`, `statement`, `statement_item` | AI 변호사 상담 채팅, 진술서(사건 × 측 UK), 진술서 항목(사실 · 주장 · 증거) |
| 변론 · 투표 · 판결 | `argument`, `jury_vote`, `reaction`, `verdict`, `appeal` | 라운드별 변론(사건 × 라운드 × 측 UK), 배심원 투표(사건 × 회원 UK), 추천, 판결문(사건 × 심급 UK), 항소(사건당 1건) |
| 알고리즘 결과 | `precedent_vector`, `precedent_idf`, `match_stats`, `elo_history` | TF-IDF 벡터 · IDF, 분야별 AI vs 민심 일치율, Elo 변동 이력 |
| 배치 | `news_source`, `weekly_report`, `batch_log` | 수집 기사와 가공 결과(URL 해시 UK), 주간 판례집(주 UK), 배치 실행 기록 |
| 법령 근거 (RAG) | `legal_doc` | 국가법령정보 현행 조문 덩어리(`source_key` = 법령ID:조문[:항[:호]] UK), AI 상황 설명, float32 임베딩 BLOB. 다른 테이블과 FK 없이 독립 - 판결이 인용한 조문은 `verdict.cited_laws` 에 인용 시점의 본문 발췌 · 링크를 JSON 으로 남겨, 법령이 개정돼 다시 수집돼도 판결문이 바뀌지 않음 |
| 커뮤니티 · 관리 | `notice`, `board`, `comment`, `qna`, `report`, `llm_call_log` | 공지, 자유게시판, 댓글(사건 방청석 · 게시판 공용), QnA, 신고, LLM 호출 기록 |

## 정규화 결과

**1정규형 (원자값)**

- 진술서의 사실 · 주장 · 증거를 한 칸에 몰아 넣지 않고 `statement_item` 한 줄에 하나씩 둡니다.
- 배심원 표도 사건 테이블의 칸이 아니라 `jury_vote` 한 줄에 하나입니다.

**2정규형 (부분 함수 종속 제거)**

- 복합 후보 키가 있는 테이블(`statement` (case_id, side), `argument` (case_id, round, side), `jury_vote` (case_id, member_id), `verdict` (case_id, instance))은 대리 키(AUTO_INCREMENT)를 PK 로 두고, 복합 후보 키는 UNIQUE 로 걸었습니다.
- 사건 제목 · 회원 닉네임처럼 키의 일부에만 딸린 값은 이 테이블에 다시 적지 않고 JOIN 으로 가져옵니다.

**3정규형 (이행 종속 제거)**

- 원고 · 피고의 닉네임은 `trial_case` 에 두지 않고 `member` 를 JOIN 합니다. 그래서 닉네임을 바꾸거나 탈퇴해 익명화하면 지난 사건에도 바로 반영됩니다.
- 판례 벡터 · IDF, 분야별 일치율은 따로 테이블로 뺐습니다.

**일부러 둔 중복 (반정규화)**

조회가 잦은 순위 값은 매번 계산하지 않도록 저장해 두고, 원본이 바뀔 때 함께 갱신합니다.

| 칼럼 | 원본 | 이유 |
|---|---|---|
| `trial_case.up_count / down_count / wilson_score` | `reaction` | 인기 사건 정렬에 인덱스(`idx_case_wilson`)를 쓰기 위해 |
| `jury_vote.like_count / dislike_count / wilson_score` | `reaction` | 한 줄 의견 정렬 |
| `verdict.jury_p / jury_d / jury_settle / jury_result` | `jury_vote` | 선고 시점의 배심원 결과를 고정 (항소 뒤 투표가 늘어도 1심 기록 유지) |
| `member.elo` | `elo_history` | 랭킹 정렬 인덱스(`idx_member_elo`) |

**다형 참조**

`comment`, `reaction`, `report` 는 `target_type + target_id` 로 사건 · 게시글 · 투표 · 댓글을 함께 가리켜 FK 를 걸 수 없습니다. 대신 이렇게 정합성을 지킵니다.

- 쓰기 전에 서비스에서 대상이 있는지 확인합니다.
- 사건을 취하할 때 `CaseService.withdraw` 가 이 행들을 함께 지웁니다.

## 삭제 규칙 (ON DELETE)

| 관계 | 규칙 | 이유 |
|---|---|---|
| 사건 → 상담 · 진술서 · 변론 · 투표 · 판결 · 항소 · 판례 벡터 | CASCADE | 사건 취하(변론 전만 허용) 때 하위 기록을 함께 지움 |
| 회원 → 사건 원고 · 피고, 글 · 댓글 · QnA · 신고 | SET NULL | 기록은 남기고 작성자만 비움 |
| 회원 → 투표 · 추천 · Elo 이력 | CASCADE | 회원 행을 실제로 지울 때만 해당. 탈퇴는 행을 지우지 않고 비활성화하므로 투표 · 판결 통계는 그대로 남습니다 (F1308) |

## Mermaid 원본

GitLab 에서는 아래 코드가 바로 다이어그램으로 보입니다.

```mermaid
erDiagram
  member {
    bigint member_id PK
    varchar email UK
    varchar password
    varchar nickname UK
    varchar bio
    varchar role
    int elo
    varchar status
    datetime withdrawn_at
    datetime created_at
  }
  trial_case {
    bigint case_id PK
    varchar case_no UK
    varchar title
    varchar category
    varchar summary
    varchar relation
    varchar type
    varchar status
    bigint plaintiff_id FK
    bigint defendant_id FK
    varchar invite_code UK
    datetime response_deadline
    datetime vote_deadline
    tinyint current_round
    int up_count
    int down_count
    double wilson_score
    int view_count
    bigint source_news_id
    int recess_count
    json evidence
    tinyint blinded
    datetime sentenced_at
    datetime created_at
  }
  consult_message {
    bigint message_id PK
    bigint case_id FK
    bigint member_id FK
    char side
    varchar role
    text content
    datetime created_at
  }
  statement {
    bigint statement_id PK
    bigint case_id FK
    char side
    tinyint is_public_defender
    tinyint confirmed
    datetime confirmed_at
    tinyint open_to_jury
    varchar instruction
    tinyint instruction_used
    json huddle
    tinyint ready_round
  }
  statement_item {
    bigint item_id PK
    bigint statement_id FK
    varchar item_type
    varchar slot
    varchar content
    int order_no
  }
  argument {
    bigint argument_id PK
    bigint case_id FK
    char side
    tinyint round
    text content
    varchar summary
    json grounds
    varchar instruction
    datetime created_at
  }
  jury_vote {
    bigint vote_id PK
    bigint case_id FK
    bigint member_id FK
    varchar choice
    varchar opinion
    int like_count
    int dislike_count
    double wilson_score
    datetime created_at
  }
  reaction {
    varchar target_type PK
    bigint target_id PK
    bigint member_id PK,FK
    tinyint up
    datetime created_at
  }
  verdict {
    bigint verdict_id PK
    bigint case_id FK
    tinyint instance
    varchar ruling
    varchar order_text
    text reason
    varchar penalty
    varchar cited_precedents
    text cited_laws
    text public_stats
    text planner_trace
    varchar jury_result
    int jury_p
    int jury_d
    int jury_settle
    tinyint is_matched
    datetime created_at
  }
  appeal {
    bigint appeal_id PK
    bigint case_id FK,UK
    bigint appellant_id FK
    varchar reason
    datetime created_at
  }
  precedent_vector {
    bigint case_id PK,FK
    varchar category
    text tfidf_json
    double norm
    datetime updated_at
  }
  precedent_idf {
    varchar term PK
    double idf
  }
  legal_doc {
    bigint doc_id PK
    varchar source_key UK
    varchar law_name
    varchar ref
    varchar title
    text content
    varchar url
    char effective_date
    text gloss
    mediumblob embedding
    varchar embedding_model
    datetime collected_at
  }
  match_stats {
    varchar category PK
    int total
    int matched
    double rate
    datetime updated_at
  }
  elo_history {
    bigint history_id PK
    bigint member_id FK
    bigint case_id FK
    int before_elo
    int after_elo
    datetime created_at
  }
  news_source {
    bigint news_id PK
    date run_date
    varchar keyword
    varchar title
    varchar url
    char url_hash UK
    varchar press
    text summary
    datetime published_at
    varchar status
    varchar reject_reason
    text issue_candidate
    int debate_score
    datetime collected_at
  }
  weekly_report {
    bigint report_id PK
    date week_start UK
    varchar pdf_path
    int case_count
    text overview
    tinyint ai_used
    datetime created_at
  }
  notice {
    bigint notice_id PK
    bigint member_id FK
    varchar title
    text content
    tinyint pinned
    int view_count
    datetime created_at
    datetime updated_at
  }
  board {
    bigint board_id PK
    bigint member_id FK
    varchar title
    text content
    int view_count
    tinyint blinded
    datetime created_at
    datetime updated_at
  }
  comment {
    bigint comment_id PK
    varchar target_type
    bigint target_id
    bigint member_id FK
    varchar content
    tinyint blinded
    datetime created_at
  }
  qna {
    bigint qna_id PK
    bigint member_id FK
    varchar title
    text content
    text answer
    bigint answered_by FK
    varchar status
    datetime created_at
    datetime answered_at
  }
  report {
    bigint report_id PK
    bigint reporter_id FK
    varchar target_type
    bigint target_id
    varchar reason
    varchar status
    datetime created_at
    datetime handled_at
  }
  batch_log {
    bigint log_id PK
    varchar job_name
    varchar step_name
    varchar status
    int read_count
    int write_count
    int fail_count
    varchar message
    datetime started_at
    datetime ended_at
  }
  llm_call_log {
    bigint log_id PK
    varchar agent
    bigint case_id
    tinyint success
    int latency_ms
    varchar error
    datetime created_at
  }
  member |o--o{ trial_case : "plaintiff_id"
  member |o--o{ trial_case : "defendant_id"
  trial_case ||--o{ consult_message : "case_id"
  member |o--o{ consult_message : "member_id"
  trial_case ||--o{ statement : "case_id"
  statement ||--o{ statement_item : "statement_id"
  trial_case ||--o{ argument : "case_id"
  trial_case ||--o{ jury_vote : "case_id"
  member ||--o{ jury_vote : "member_id"
  member ||--o{ reaction : "member_id"
  trial_case ||--o{ verdict : "case_id"
  trial_case ||--o| appeal : "case_id"
  member |o--o{ appeal : "appellant_id"
  trial_case ||--o| precedent_vector : "case_id"
  member ||--o{ elo_history : "member_id"
  trial_case ||--o{ elo_history : "case_id"
  member |o--o{ notice : "member_id"
  member |o--o{ board : "member_id"
  member |o--o{ comment : "member_id"
  member |o--o{ qna : "member_id"
  member |o--o{ qna : "answered_by"
  member |o--o{ report : "reporter_id"
  news_source |o..o| trial_case : "source_news_id (논리 참조)"
  trial_case |o..o{ comment : "target CASE (논리)"
  board |o..o{ comment : "target BOARD (논리)"
  trial_case |o..o{ reaction : "target CASE (논리)"
  jury_vote |o..o{ reaction : "target VOTE (논리)"
  trial_case |o..o{ report : "target (논리)"
  trial_case |o..o{ llm_call_log : "case_id (논리)"
```
