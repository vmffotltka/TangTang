package com.ssafy.court.batch.tasklet;

/** JobParameter 이름과 Step 간 전달 키 (ExecutionContextPromotionListener 가 Job ExecutionContext 로 올림) */
public final class BatchKeys {

	// JobParameters
	public static final String RUN_DATE = "runDate"; // 일 단위 Job - 같은 날 두 번 돌지 않도록 identifying
	public static final String SLOT = "slot"; // 10분 · 1시간 주기 Job 의 실행 슬롯
	public static final String WEEK_START = "weekStart"; // 주간 판례집 대상 주의 월요일
	public static final String TRIGGER = "trigger"; // schedule / manual

	// Step → Step 전달 (Job ExecutionContext)
	public static final String COLLECTED_COUNT = "collectedCount";
	public static final String FILTERED_IDS = "filteredIds";
	public static final String CONVERTED_COUNT = "convertedCount";
	public static final String REGISTERED_CASE_ID = "registeredCaseId";
	public static final String DATASET_FILE = "datasetFile";
	public static final String WEEKLY_CASE_IDS = "weeklyCaseIds";
	public static final String WEEKLY_JSON = "weeklyJson";
	public static final String WEEKLY_PDF = "weeklyPdf";
	public static final String TARGET_CASE_IDS = "targetCaseIds";
	public static final String FAIL_COUNT = "failCount";
	public static final String LEGAL_DOCS = "legalDocs";
	public static final String LEGAL_EMBEDDED = "legalEmbedded";
	public static final String LEGAL_GLOSSED = "legalGlossed";
	public static final String LEGAL_FILE = "legalFile";

	public static final String[] PROMOTED = { COLLECTED_COUNT, FILTERED_IDS, CONVERTED_COUNT, REGISTERED_CASE_ID, DATASET_FILE,
			WEEKLY_CASE_IDS, WEEKLY_JSON, WEEKLY_PDF, TARGET_CASE_IDS, LEGAL_DOCS, LEGAL_GLOSSED, LEGAL_EMBEDDED, LEGAL_FILE };

	private BatchKeys() {
	}
}
