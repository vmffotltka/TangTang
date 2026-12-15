package com.ssafy.court.legal;

import java.util.Map;
import java.util.TreeMap;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * 민법 조문이 어떤 상황을 다루는지 - 조문만 떼어 보면 제603조(돈을 빌렸을 때)와 제613조(물건을 빌렸을 때)처럼
 * 제목이 똑같이 "반환시기"인 조문을 AI 가 헷갈립니다. 조문 번호로 민법의 절을 찾아 검색 결과에 붙여 줍니다.
 */
public final class CivilCodeChapters {

	private static final Pattern CIVIL = Pattern.compile("^민법\\s*제\\s*(\\d+)\\s*조");
	/** 절이 시작하는 조문 번호 → 쉬운 말 */
	private static final TreeMap<Integer, String> CHAPTERS = new TreeMap<>(Map.ofEntries(
			Map.entry(1, "민법 전체의 기본 원칙"),
			Map.entry(32, "총칙"),
			Map.entry(192, "점유 · 소유 - 물건의 주인이 가진 권리"),
			Map.entry(262, "공유 - 여럿이 함께 가진 물건"),
			Map.entry(279, "물권"),
			Map.entry(373, "채권 일반 - 약속한 것을 지키지 않았을 때"),
			Map.entry(527, "계약 일반"),
			Map.entry(554, "증여 - 공짜로 주기로 한 것"),
			Map.entry(563, "매매 - 사고파는 것"),
			Map.entry(598, "소비대차 - 돈 · 쌀처럼 써 버리고 같은 종류로 갚는 빌림 (물건을 그대로 돌려주는 경우가 아님)"),
			Map.entry(609, "사용대차 - 물건을 공짜로 빌려 쓰고 바로 그 물건을 돌려주는 것"),
			Map.entry(618, "임대차 - 돈을 내고 빌리는 것"),
			Map.entry(655, "고용 · 도급"),
			Map.entry(680, "위임 - 일을 맡기는 것"),
			Map.entry(693, "그 밖의 계약"),
			Map.entry(734, "사무관리 - 부탁받지 않고 남의 일을 대신 해 준 것"),
			Map.entry(741, "부당이득 - 까닭 없이 남의 것으로 이익을 본 것"),
			Map.entry(750, "불법행위 - 남에게 손해를 입힌 것"),
			Map.entry(767, "가족 관계")));

	private CivilCodeChapters() {
	}

	/** 민법 조문이 아니면 null */
	public static String of(String ref) {
		Matcher m = CIVIL.matcher(ref == null ? "" : ref);
		if (!m.find()) return null;
		Map.Entry<Integer, String> chapter = CHAPTERS.floorEntry(Integer.parseInt(m.group(1)));
		return chapter == null ? null : chapter.getValue();
	}
}
