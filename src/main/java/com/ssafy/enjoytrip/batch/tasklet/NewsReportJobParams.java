package com.ssafy.enjoytrip.batch.tasklet;

/** newsReportJob 의 JobParameters 이름 */
public final class NewsReportJobParams {

	/** 리포트 기준일 (LocalDate, 식별 파라미터) */
	public static final String REPORT_DATE = "reportDate";
	/** 실행 요청 시각 (LocalDateTime, 식별 파라미터) - 같은 날 다시 실행할 수 있도록 */
	public static final String REQUESTED_AT = "requestedAt";
	/** schedule | manual (식별하지 않음) */
	public static final String TRIGGER = "trigger";

	public static final String SCHEDULE = "schedule";
	public static final String MANUAL = "manual";

	private NewsReportJobParams() {
	}
}
