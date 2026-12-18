package com.ssafy.court.common;

import java.util.List;
import java.util.regex.Pattern;

/**
 * 안전성 (NF04 개인정보 보호, NF05 유해 표현 차단)
 * - 저장 · 공개 전에 전화번호, 이메일, "홍길동 씨" 같은 실명 호칭 패턴을 마스킹합니다.
 * - 판결문 · 변론 생성 뒤 모욕 · 혐오 표현을 검사하고, 걸리면 호출 쪽이 재생성합니다.
 */
public final class TextSafety {

	private static final Pattern PHONE = Pattern.compile("(01[016789]|0[2-6][0-9]?)[-. ]?\\d{3,4}[-. ]?\\d{4}");
	private static final Pattern EMAIL = Pattern.compile("[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}");
	/** 성 + 이름 1~2글자 + 호칭 (예: 김민지 씨, 박준호님). 호칭 뒤에는 조사 · 공백 · 문장부호만 - "하면서 과장해서"의 "과장"은 호칭이 아닙니다. */
	private static final Pattern NAME_TITLE = Pattern.compile(
			"(?<![가-힣])([김이박최정강조윤장임한오서신권황안송류전홍고문양손배백허유남심노하곽성차주우구민진나지엄채원천방공현함변염여추도소석선설마길연위표명기반왕금옥육인맹제모탁국어은편용])[가-힣]{1,2}(?=\\s?(씨|님|선배|후배|팀장|과장|대리)(?:[이가은는을를의께과와도랑님]|에게|한테|$|[^가-힣]))");
	private static final List<String> TOXIC = List.of("병신", "멍청", "븅신", "등신", "씨발", "시발", "개새", "좆", "꺼져", "미친놈", "미친년",
			"한남", "김치녀", "틀딱", "급식충", "맘충", "장애인같", "죽어", "쓰레기같은");

	private TextSafety() {
	}

	public static String mask(String text) {
		if (text == null) return null;
		String s = PHONE.matcher(text).replaceAll("***-****-****");
		s = EMAIL.matcher(s).replaceAll("***@***");
		s = NAME_TITLE.matcher(s).replaceAll("$1OO");
		return s;
	}

	public static boolean isToxic(String text) {
		if (text == null) return false;
		String compact = text.replaceAll("\\s", "");
		return TOXIC.stream().anyMatch(compact::contains);
	}

	/** 재생성해도 남아 있으면 마지막 방어선으로 가립니다. */
	public static String scrub(String text) {
		if (text == null) return null;
		String s = text;
		for (String word : TOXIC) {
			s = s.replace(word, "○".repeat(word.length()));
		}
		return s;
	}
}
