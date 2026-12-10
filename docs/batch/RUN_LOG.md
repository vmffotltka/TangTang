# 배치 실행 기록 (2026-12-09)

이 폴더의 결과물은 아래 실행으로 만든 것입니다.

| 파일 | 만든 Job · Step | 내용 |
|---|---|---|
| [news-dataset-20261209.csv](news-dataset-20261209.csv) | todayCaseJob · exportDatasetStep | 그날 수집한 사회면 기사 369건과 가공 결과(상태 · 제외 사유 · 논쟁 점수). 본문은 바이라인을 지운 200자 발췌와 원문 URL만 둡니다. |
| [weekly-precedents-20261130.pdf](weekly-precedents-20261130.pdf) | weeklyReportJob · renderWeeklyPdfStep | 2026-11-30 ~ 12-06 주간 판례집 (7쪽) |
| [weekly-precedents-20261130.json](weekly-precedents-20261130.json) | weeklyReportJob · summarizeWeeklyStep | PDF 를 만들기 전의 중간 데이터 (사건 5건, 요지, 총평) |

## 실행 환경

- 로컬 MySQL 에 `back/db/schema.sql` 과 `back/db/data.sql`(시연 데이터)을 넣은 뒤 서버를 `--batch.schedule-enabled=false` 로 띄웠습니다.
- 관리자 API `POST /api/admin/batch/{job}/run` 으로 다섯 Job 을 차례로 실행했습니다.
- **AI 키 없이 실행했습니다** (`spring.ai.model.chat=none`). 그래서 AI 를 쓰는 Step 은 모두 규칙 기반 대체 경로로 돌았습니다.
  - convertIssueStep: AI 대신 키워드 규칙으로 후보를 만들어 `REVIEW`(관리자 검토 대기)로 저장
  - summarizeWeeklyStep: 규칙 기반 요지 · 총평 (JSON 의 `aiUsed: false`, PDF 표지의 "요지 작성: 규칙 기반(AI 미사용)")
  - judgeCasesStep: 같은 분야 과거 판결 경향으로 대체 판결
- RSS 수집은 실제 언론사 피드(연합뉴스 · 동아일보 · 경향신문 · SBS · JTBC · 조선일보 사회면)에서 했습니다.

## Job 실행 결과 (BATCH_JOB_EXECUTION)

| # | Job | 상태 | 걸린 시간 | JobParameters (identifying) |
|---|---|---|---|---|
| 1 | todayCaseJob | COMPLETED | 8.9초 | runDate=2026-12-09 |
| 2 | publicDefenderJob | COMPLETED | 0.3초 | slot=2026-12-09T18:00 (10분 단위) |
| 3 | verdictJob | COMPLETED | 0.3초 | slot=2026-12-09T18:00 (1시간 단위) |
| 4 | rankingJob | COMPLETED | 2.0초 | runDate=2026-12-09 |
| 5 | weeklyReportJob | COMPLETED | 1.5초 | weekStart=2026-11-30 |

관리자 수동 실행은 `requestedAt` 을 identifying 파라미터로 더해 매번 새 JobInstance 로 돕니다. 스케줄 실행은 기준일(runDate · slot · weekStart)만 identifying 이라서, 같은 기준일에 두 번 시작하면 `JobInstanceAlreadyCompleteException` 으로 건너뜁니다.

## Step 실행 결과 (BATCH_STEP_EXECUTION)

| Job | Step | read | write | filter | 걸린 시간 |
|---|---|---:|---:|---:|---:|
| todayCaseJob | collectNewsStep | 369 | 369 | 0 | 4.5초 |
| | refineNewsStep | 369 | 2 | 367 | 3.7초 |
| | convertIssueStep | 2 | 0 | 0 | 0.1초 |
| | registerCaseStep | 0 | 0 | 0 | 0.0초 |
| | exportDatasetStep | 0 | 369 | 0 | 0.3초 |
| publicDefenderJob | assignDefenderStep | 1 | 1 | 0 | 0.1초 |
| | advanceDebateStep | 1 | 1 | 0 | 0.1초 |
| verdictJob | findVerdictTargetsStep | 2 | 0 | 0 | 0.1초 |
| | judgeCasesStep | 2 | 2 | 0 | 0.2초 |
| rankingJob | eloSettleStep | 18 | 327 | 0 | 1.1초 |
| | wilsonRecalcStep | 0 | 357 | 0 | 0.3초 |
| | matchRateStep | 0 | 8 | 0 | 0.0초 |
| | precedentVectorStep | 0 | 18 | 0 | 0.4초 |
| weeklyReportJob | selectWeeklyCasesStep | 12 | 5 | 0 | 0.0초 |
| | summarizeWeeklyStep | 5 | 5 | 0 | 0.1초 |
| | renderWeeklyPdfStep | 0 | 1 | 0 | 1.3초 |
| | saveWeeklyReportStep | 0 | 1 | 0 | 0.0초 |

convertIssueStep 의 write 가 0 인 것은 AI 가 꺼져 있어 두 후보를 자동 등록 대상(`CONVERTED`)이 아니라 검토 대기(`REVIEW`)로 저장했기 때문입니다. 그래서 registerCaseStep 도 등록할 후보가 없었습니다.

## 수집 데이터 가공 결과 (news_source)

| 언론사 | 수집 | 검토 대기로 남음 |
|---|---:|---:|
| 연합뉴스 | 120 | 0 |
| 조선일보 | 100 | 0 |
| 동아일보 | 50 | 0 |
| 경향신문 | 50 | 2 |
| SBS | 29 | 0 |
| JTBC | 20 | 0 |
| 합계 | 369 | 2 |

| 제외 사유 | 건수 | 비율 |
|---|---:|---:|
| 주제 무관 (생활 장면 키워드 없음) | 170 | 46.1% |
| 정치 | 93 | 25.2% |
| 사건사고 | 72 | 19.5% |
| 광고 · 홍보 | 12 | 3.3% |
| 민감 · 법적 사안 | 10 | 2.7% |
| 논쟁 요소 없음 | 10 | 2.7% |
| 남은 후보 (REVIEW) | 2 | 0.5% |

남은 후보 2건:

- 경향신문 「이제 마곡역 일대서 담배 못핀다···내년 3월부터 적발 시 과태료 10만원」 → "이제 마곡역 일대서 담배 못핀다 논쟁" (이웃)
- 경향신문 「식당·카페 스며든 AI 음원 "익숙한 듯 찝찝해"…'구분할 권리' 찾는 청취자들」 → "식당·카페 스며든 AI 음원 논쟁" (음식)

## 다른 Job 의 결과

- publicDefenderJob: 응답 기한이 지난 「빌려준 게임기, 석 달째 감감무소식」에 AI 국선변호인 진술서를 배정해 변론을 시작했고, 10분 넘게 멈춰 있던 「회사 탕비실 커피」 사건을 2라운드로 진행했습니다.
- verdictJob: 투표가 마감된 2건(2026가소17 원고 승, 2026가소18 화해 권고)을 선고했습니다.
- rankingJob: 선고된 18건의 배심원 327명분 Elo 를 정산하고, 사건 · 한 줄 의견 357건의 Wilson score, 분야 8개의 일치율, 판례 18건의 TF-IDF 벡터를 다시 계산했습니다.
- weeklyReportJob: 지난주 선고 12건 중 화제 점수(배심원 수 + 흥미 x2 + 댓글 수) 상위 5건으로 판례집을 만들었습니다. 그중 「에어컨 온도, 18도 vs 27도」는 AI 판결(화해 권고)과 민심(원고 승)이 엇갈려 PDF 에 "민심과 법리가 엇갈린 사건"으로 표시됩니다.
