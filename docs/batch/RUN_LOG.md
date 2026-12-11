# 배치 실행 기록

이 폴더의 결과물은 두 번의 실행으로 만들었습니다. 같은 파이프라인을 **AI 를 끄고(1차) / 켜고(2차)** 돌려 결과를 비교할 수 있게 두 결과를 모두 남겼습니다.

| 파일 | 실행 | 만든 Job · Step | 내용 |
|---|---|---|---|
| [news-dataset-20261211.csv](news-dataset-20261211.csv) | 2차 (AI 켬) | todayCaseJob · exportDatasetStep | 사회면 기사 367건과 가공 결과. AI 가 후보 4건을 논쟁으로 변환, 1건을 공개 사건으로 등록 |
| [weekly-precedents-20261130.pdf](weekly-precedents-20261130.pdf) | 2차 (AI 켬) | weeklyReportJob · renderWeeklyPdfStep | 2026-11-30 ~ 12-06 주간 판례집. 요지 · 총평을 AI 가 작성 |
| [weekly-precedents-20261130.json](weekly-precedents-20261130.json) | 2차 (AI 켬) | weeklyReportJob · summarizeWeeklyStep | 위 PDF 의 중간 데이터 (`aiUsed: true`) |
| [news-dataset-20261209.csv](news-dataset-20261209.csv) | 1차 (AI 끔) | todayCaseJob · exportDatasetStep | 사회면 기사 369건과 규칙 가공 결과. 본문은 바이라인을 지운 200자 발췌와 원문 URL만 둡니다 |
| [weekly-precedents-20261130-noai.pdf](weekly-precedents-20261130-noai.pdf) | 1차 (AI 끔) | weeklyReportJob · renderWeeklyPdfStep | 같은 주 판례집, 규칙 기반 요지 (7쪽) |
| [weekly-precedents-20261130-noai.json](weekly-precedents-20261130-noai.json) | 1차 (AI 끔) | weeklyReportJob · summarizeWeeklyStep | 위 PDF 의 중간 데이터 (`aiUsed: false`) |

## 2차 실행 (2026-12-11, AI 켬)

- 모델: SSAFY GMS `gpt-4o-mini` (`spring.ai.model.chat=openai`). 서버는 `--batch.schedule-enabled=false` 로 띄우고 관리자 API `POST /api/admin/batch/{job}/run` 으로 실행했습니다.
- DB 는 `schema.sql` + `data.sql` 로 다시 만든 뒤, 같은 날 AI 재판 E2E(상담 → 진술서 → 변론 3라운드 → 투표 → verdictJob)를 6번 돌린 상태입니다.

| # | Job | 상태 | 걸린 시간 | 비고 |
|---|---|---|---|---|
| 7 | todayCaseJob | COMPLETED | 29.0초 | AI 끔 때 8.9초. 늘어난 20초는 convertIssueStep(AI 변환 4건) 과 registerCaseStep(공개 사건 1라운드 변론, AI 변호사 2회 호출) |
| 8 | weeklyReportJob (2026-11-30 주) | COMPLETED | 10.6초 | summarizeWeeklyStep 5.2초 (AI 요약 5건 + 총평) |

| Job | Step | read | write | filter | 걸린 시간 |
|---|---|---:|---:|---:|---:|
| todayCaseJob | collectNewsStep | 367 | 367 | 0 | 2.6초 |
| | refineNewsStep | 367 | 4 | 363 | 1.8초 |
| | convertIssueStep | 4 | 4 | 0 | 11.4초 |
| | registerCaseStep | 0 | 1 | 0 | 12.6초 |
| | exportDatasetStep | 0 | 367 | 0 | 0.4초 |
| weeklyReportJob | selectWeeklyCasesStep | 12 | 5 | 0 | 0.0초 |
| | summarizeWeeklyStep | 5 | 5 | 0 | 5.2초 |
| | renderWeeklyPdfStep | 0 | 1 | 0 | 5.2초 |
| | saveWeeklyReportStep | 0 | 1 | 0 | 0.0초 |

### AI 가 변환한 후보 4건

| 기사 | AI 제목 · 분야 | 논쟁 점수 | 사람이 본 판단 |
|---|---|---:|---|
| 경향신문 「청담르엘 '라이더 출입금지' 해 넘기나」 | 배달 출입 논란 사건 · 이웃 | 85 | 적합 → **공개 사건 2026가소32 로 등록** |
| 경향신문 「"음식은 환영, 배달원은 기피"… 청담르엘 '배달 오토바이 금지'에 깊어진 갈등」 | 배달 오토바이 출입 논란 · 이웃 | 75 | 적합하지만 위 기사와 **같은 사건** |
| SBS 「"정문 배달" vs "문 앞이 원칙"…배달노조 단체행동 돌입」 | 배달 출입 논란 사건 · 이웃 | 75 | 같은 주제. 위 기사와 **원고 · 피고 입장이 반대로** 배정됨 |
| 동아일보 「"엄마가 쓴 시 좀 찍어주세요"…먼 지방 딸 부탁에 서울 시민들 '너도나도'」 | 시 사진 찍기 논란 · 이웃 | 70 | **부적합** - 미담 기사인데 AI 가 "개인적 부탁을 강요" 라는 반대 입장을 지어냄 |

AI 가 "적합하지 않음"으로 돌려보낸 후보는 0건이었습니다. 자세한 분석은 [배치 고찰 보고서 4.5](../BATCH_REPORT.md#45-ai-를-켜고-측정한-결과-2026-12-11).

### 같은 날 AI 호출 기록 (llm_call_log, 2026-12-11)

| agent | 호출 | 성공 | 평균 | 최대 |
|---|---:|---:|---:|---:|
| LAWYER (변론 · 국선) | 38 | 38 | 5.95초 | 8.50초 |
| CONSULT (상담, 스트리밍 전체) | 30 | 30 | 3.37초 | 6.94초 |
| STATEMENT (진술서) | 12 | 12 | 2.51초 | 3.59초 |
| JUDGE_ISSUE (쟁점 추출) | 8 | 8 | 1.41초 | 1.70초 |
| JUDGE (판결) | 8 | 8 | 3.38초 | 3.90초 |
| TODAY_CASE (뉴스 → 논쟁) | 4 | 4 | 2.84초 | 3.28초 |
| WEEKLY (판례집 요약) | 2 | 2 | 5.81초 | 6.43초 |
| 합계 | 102 | 102 | | |

## 1차 실행 (2026-12-09, AI 끔)

### 실행 환경

- 로컬 MySQL 에 `back/db/schema.sql` 과 `back/db/data.sql`(시연 데이터)을 넣은 뒤 서버를 `--batch.schedule-enabled=false` 로 띄웠습니다.
- 관리자 API `POST /api/admin/batch/{job}/run` 으로 다섯 Job 을 차례로 실행했습니다.
- **AI 키 없이 실행했습니다** (`spring.ai.model.chat=none`). 그래서 AI 를 쓰는 Step 은 모두 규칙 기반 대체 경로로 돌았습니다.
  - convertIssueStep: AI 대신 키워드 규칙으로 후보를 만들어 `REVIEW`(관리자 검토 대기)로 저장
  - summarizeWeeklyStep: 규칙 기반 요지 · 총평 (JSON 의 `aiUsed: false`, PDF 표지의 "요지 작성: 규칙 기반(AI 미사용)")
  - judgeCasesStep: 같은 분야 과거 판결 경향으로 대체 판결
- RSS 수집은 실제 언론사 피드(연합뉴스 · 동아일보 · 경향신문 · SBS · JTBC · 조선일보 사회면)에서 했습니다.

### Job 실행 결과 (BATCH_JOB_EXECUTION)

| # | Job | 상태 | 걸린 시간 | JobParameters (identifying) |
|---|---|---|---|---|
| 1 | todayCaseJob | COMPLETED | 8.9초 | runDate=2026-12-09 |
| 2 | publicDefenderJob | COMPLETED | 0.3초 | slot=2026-12-09T18:00 (10분 단위) |
| 3 | verdictJob | COMPLETED | 0.3초 | slot=2026-12-09T18:00 (1시간 단위) |
| 4 | rankingJob | COMPLETED | 2.0초 | runDate=2026-12-09 |
| 5 | weeklyReportJob | COMPLETED | 1.5초 | weekStart=2026-11-30 |

관리자 수동 실행은 `requestedAt` 을 identifying 파라미터로 더해 매번 새 JobInstance 로 돕니다. 스케줄 실행은 기준일(runDate · slot · weekStart)만 identifying 이라서, 같은 기준일에 두 번 시작하면 `JobInstanceAlreadyCompleteException` 으로 건너뜁니다.

### Step 실행 결과 (BATCH_STEP_EXECUTION)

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

### 수집 데이터 가공 결과 (news_source)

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

### 다른 Job 의 결과

- publicDefenderJob: 응답 기한이 지난 「빌려준 게임기, 석 달째 감감무소식」에 AI 국선변호인 진술서를 배정해 변론을 시작했고, 10분 넘게 멈춰 있던 「회사 탕비실 커피」 사건을 2라운드로 진행했습니다.
- verdictJob: 투표가 마감된 2건(2026가소17 원고 승, 2026가소18 화해 권고)을 선고했습니다.
- rankingJob: 선고된 18건의 배심원 327명분 Elo 를 정산하고, 사건 · 한 줄 의견 357건의 Wilson score, 분야 8개의 일치율, 판례 18건의 TF-IDF 벡터를 다시 계산했습니다.
- weeklyReportJob: 지난주 선고 12건 중 화제 점수(배심원 수 + 흥미 x2 + 댓글 수) 상위 5건으로 판례집을 만들었습니다. 그중 「에어컨 온도, 18도 vs 27도」는 AI 판결(화해 권고)과 민심(원고 승)이 엇갈려 PDF 에 "민심과 법리가 엇갈린 사건"으로 표시됩니다.
