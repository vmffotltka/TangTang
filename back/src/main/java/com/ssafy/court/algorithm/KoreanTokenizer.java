package com.ssafy.court.algorithm;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Set;

/**
 * 판례 검색용 경량 한국어 토크나이저.
 * 형태소 분석기(KOMORAN)는 Maven Central 에 없어 의존성을 늘리지 않으려고, 어절에서 조사 · 어미를 떼고
 * 2글자 이상 명사형 토큰만 남기는 규칙 기반으로 대신합니다. (고찰 보고서에 한계 정리)
 */
public final class KoreanTokenizer {

	/** 긴 것부터 검사 (예: "에서는" 을 "는" 보다 먼저) */
	private static final List<String> SUFFIXES = List.of(
			"으로부터", "에서부터", "이라고", "라고는", "에게서", "한테서", "까지는", "에서는", "으로는", "이라는", "했는데", "했지만", "하는데",
			"했다", "한다", "하고", "해서", "하면", "에서", "에게", "한테", "으로", "부터", "까지", "처럼", "보다", "이랑", "라는", "인데",
			"이다", "였다", "이고", "이며", "들이", "들은", "들을", "들의",
			"은", "는", "이", "가", "을", "를", "에", "의", "와", "과", "도", "로", "만", "랑", "들");
	private static final Set<String> STOPWORDS = Set.of(
			"사건", "원고", "피고", "주장", "그리고", "하지만", "그래서", "때문", "이번", "정도", "경우", "우리", "자신", "상대", "생각",
			"것은", "것이", "있다", "없다", "했다", "한다", "하는", "합니다", "입니다", "있습니다", "없습니다", "대한", "위해", "통해",
			"판결", "주문", "이유", "형량", "부분", "모두", "아니", "같은", "그런", "이런", "저런", "어떤", "매우", "너무");

	private KoreanTokenizer() {
	}

	public static List<String> tokenize(String text) {
		List<String> tokens = new ArrayList<>();
		if (text == null) return tokens;
		for (String raw : text.toLowerCase(Locale.ROOT).split("[^0-9a-z가-힣]+")) {
			String word = stripSuffix(raw);
			if (word.length() >= 2 && !STOPWORDS.contains(word) && !word.chars().allMatch(Character::isDigit)) {
				tokens.add(word);
			}
		}
		return tokens;
	}

	static String stripSuffix(String word) {
		for (String suffix : SUFFIXES) {
			if (word.length() - suffix.length() >= 2 && word.endsWith(suffix)) {
				return word.substring(0, word.length() - suffix.length());
			}
		}
		return word;
	}
}
