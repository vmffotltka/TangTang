package com.ssafy.court.legal;

import java.util.ArrayList;
import java.util.Collection;
import java.util.Comparator;
import java.util.List;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;

/**
 * 법령 인용 검증 - AI 가 쓴 글의 "민법 제759조" 같은 인용이 검색 결과(근거 자료)에 있는 조문인지 확인합니다.
 * 근거 자료에 없는 조문 번호는 모델이 지어냈을 수 있으므로 "관련 법령"으로 바꿔, 확인된 조문만 화면에 남깁니다.
 */
public final class LegalCitations {

	public record Citation(String law, String article, int start, int end) {
		/** 비교용 키 - 띄어쓰기를 지운 "민법제759조" */
		public String key() {
			return key(law, article);
		}

		public static String key(String law, String article) {
			return (law + "제" + article + "조").replace(" ", "");
		}
	}

	// 색인에 없는 법령을 잡는 일반 패턴 (예: "도로교통법 제32조")
	private static final Pattern GENERIC = Pattern.compile("([가-힣ㆍ]{1,30}(?:법률|법|규칙|령))\\s*제\\s*(\\d+)\\s*조(?:\\s*의\\s*(\\d+))?" + "(?:\\s*제\\s*\\d+\\s*항)?(?:\\s*제\\s*\\d+\\s*호(?:\\s*의\\s*\\d+)?)?");
	/** 조 뒤에 붙는 항 · 호 - 바꿀 때 "관련 법령 제2항" 처럼 꼬리가 남지 않도록 같이 잡습니다. */
	private static final String TAIL = "(?:\\s*제\\s*\\d+\\s*항)?(?:\\s*제\\s*\\d+\\s*호(?:\\s*의\\s*\\d+)?)?";
	public static final String REPLACEMENT = "관련 법령";

	private LegalCitations() {
	}

	/** 아는 법령 이름(여러 어절 포함)을 먼저 찾고, 남은 부분에서 일반 패턴을 찾습니다. */
	public static List<Citation> extract(String text, Collection<String> knownLawNames) {
		List<Citation> out = new ArrayList<>();
		if (text == null || text.isBlank()) return out;
		StringBuilder masked = new StringBuilder(text);
		List<String> names = knownLawNames.stream().sorted(Comparator.comparingInt(String::length).reversed()).toList();
		for (String name : names) {
			String namePattern = Pattern.quote(name).replace(" ", "\\E\\s*\\Q");
			Matcher m = Pattern.compile(namePattern + "\\s*제\\s*(\\d+)\\s*조(?:\\s*의\\s*(\\d+))?" + TAIL).matcher(masked);
			while (m.find()) {
				out.add(new Citation(name, article(m.group(1), m.group(2)), m.start(), m.end()));
				for (int i = m.start(); i < m.end(); i++) masked.setCharAt(i, '_');
			}
		}
		Matcher g = GENERIC.matcher(masked);
		while (g.find()) out.add(new Citation(g.group(1), article(g.group(2), g.group(3)), g.start(), g.end()));
		out.sort(Comparator.comparingInt(Citation::start));
		return out;
	}

	/** 허용되지 않은 인용을 "관련 법령"으로 바꿉니다. allowedKeys 는 Citation.key 형식. */
	public static String sanitize(String text, Set<String> allowedKeys, Collection<String> knownLawNames) {
		if (text == null) return null;
		List<Citation> cites = extract(text, knownLawNames);
		StringBuilder sb = new StringBuilder(text);
		for (int i = cites.size() - 1; i >= 0; i--) {
			Citation c = cites.get(i);
			if (!allowedKeys.contains(c.key())) sb.replace(c.start(), c.end(), REPLACEMENT);
		}
		return sb.toString();
	}

	/** "경범죄 처벌법 제3조 제1항 제21호" → 키 "경범죄처벌법제3조" (항 · 호는 같은 조문으로 봄) */
	public static String keyOfRef(String ref) {
		Matcher m = Pattern.compile("^(.*?)\\s*제\\s*(\\d+)\\s*조(?:\\s*의\\s*(\\d+))?").matcher(ref);
		return m.find() ? Citation.key(m.group(1), article(m.group(2), m.group(3))) : ref.replace(" ", "");
	}

	public static Set<String> keysOf(Collection<String> refs) {
		return refs.stream().map(LegalCitations::keyOfRef).collect(Collectors.toSet());
	}

	private static String article(String no, String branch) {
		return branch == null ? no : no + "의" + branch;
	}
}
