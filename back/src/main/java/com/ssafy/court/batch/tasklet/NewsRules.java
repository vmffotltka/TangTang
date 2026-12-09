package com.ssafy.court.batch.tasklet;

import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * 뉴스 가공 규칙 (F902) - 불필요한 정보 제거와 구조화.
 * 정치 · 사건사고 · 광고성 기사를 거르고, 생활 논쟁 키워드 적합도를 매기며, 제목이 거의 같은 기사는 중복으로 봅니다.
 */
public final class NewsRules {

	/** 생활 논쟁이 잘 나오는 키워드 - 많이 걸릴수록 적합도가 높음 */
	public static final List<String> LIFE_KEYWORDS = List.of("층간소음", "소음", "주차", "이웃", "아파트", "엘리베이터", "흡연", "반려견", "반려동물", "강아지",
			"쓰레기", "택배", "배달", "식당", "카페", "카공", "손님", "노키즈", "예절", "매너", "민폐", "에티켓", "더치페이", "축의금", "결혼식", "회식",
			"직장인", "상사", "연차", "퇴근", "알바", "갑질", "시댁", "명절", "데이트", "연인", "커플", "룸메이트", "자리", "좌석", "줄서기", "팁", "환불",
			"갈등", "분쟁", "논란", "갑론을박", "누리꾼", "네티즌", "온라인 커뮤니티", "공분", "황당", "vs");
	private static final List<String> POLITICS = List.of("대통령", "국회", "의원", "여당", "야당", "민주당", "국민의힘", "정당", "선거", "총리", "장관",
			"검찰총장", "탄핵", "외교", "북한", "대법원장");
	private static final List<String> CRIME = List.of("살인", "사망", "숨져", "숨진", "폭행", "성범죄", "성폭행", "마약", "화재", "추락", "구속", "기소", "징역",
			"실형", "체포", "흉기", "참사", "유출", "사기");
	private static final List<String> ADS = List.of("[광고]", "[AD]", "협찬", "출시", "분양", "성료", "개최", "기부", "수여", "할인", "이벤트", "MOU", "업무협약",
			"캠페인", "성금", "포상", "공모");

	private NewsRules() {
	}

	/** 거를 이유, 통과면 null */
	public static String rejectReason(String title, String summary) {
		String text = title + " " + (summary == null ? "" : summary);
		if (containsAny(title, ADS)) return "광고·홍보";
		if (containsAny(text, POLITICS)) return "정치";
		if (containsAny(text, CRIME)) return "사건사고";
		if (relevance(text) == 0) return "주제 무관";
		return null;
	}

	public static int relevance(String text) {
		int score = 0;
		for (String k : LIFE_KEYWORDS) if (text.contains(k)) score++;
		return score;
	}

	/** 가장 먼저 걸린 생활 키워드 (분류 · 데이터셋용) */
	public static String mainKeyword(String text) {
		return LIFE_KEYWORDS.stream().filter(text::contains).findFirst().orElse("-");
	}

	/** 제목 글자 2-gram 자카드 유사도 0.6 이상이면 같은 기사로 봅니다. */
	public static boolean isDuplicate(String title, Iterable<String> seen) {
		Set<String> a = bigrams(title);
		for (String other : seen) {
			Set<String> b = bigrams(other);
			Set<String> inter = new HashSet<>(a);
			inter.retainAll(b);
			Set<String> union = new HashSet<>(a);
			union.addAll(b);
			if (!union.isEmpty() && inter.size() / (double) union.size() >= 0.6) return true;
		}
		return false;
	}

	/** 본문 정제: 기자 바이라인 · 이메일 · 저작권 문구 제거 */
	public static String cleanBody(String body) {
		if (body == null) return "";
		String s = body.replaceAll("\\([가-힣]+=[^)]*\\)\\s*[가-힣]{2,4}\\s*기자\\s*=", "")
				.replaceAll("[가-힣]{2,4}\\s*기자\\s*[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+", "")
				.replaceAll("[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}", "")
				.replaceAll("(?i)(무단\\s*전재.*|재배포\\s*금지.*|copyright.*|ⓒ.*)$", "")
				.replaceAll("\\s+", " ").strip();
		return s.length() > 1500 ? s.substring(0, 1500) : s;
	}

	private static Set<String> bigrams(String s) {
		String t = s.replaceAll("[^0-9A-Za-z가-힣]", "");
		Set<String> set = new HashSet<>();
		for (int i = 0; i + 1 < t.length(); i++) set.add(t.substring(i, i + 2));
		return set;
	}

	private static boolean containsAny(String text, List<String> words) {
		return words.stream().anyMatch(text::contains);
	}
}
