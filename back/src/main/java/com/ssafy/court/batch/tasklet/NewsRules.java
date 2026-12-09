package com.ssafy.court.batch.tasklet;

import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * 뉴스 가공 규칙 (F902) - 불필요한 정보 제거와 구조화.
 * 광고 · 정치 · 사건사고 · 민감한 법적 사안을 거르고, 생활 장면 + 논쟁 신호 키워드가 모두 있는 기사만 남겨 적합도를 매기며,
 * 제목이 거의 같은 기사는 중복으로 봅니다.
 */
public final class NewsRules {

	/** 생활 장면 키워드 - 사소한 분쟁이 벌어지는 일상의 무대 (하나 이상 있어야 통과) */
	public static final List<String> LIFE_KEYWORDS = List.of("층간소음", "소음", "주차", "이웃", "아파트", "엘리베이터", "흡연", "반려견", "반려동물", "강아지",
			"쓰레기", "택배", "배달", "식당", "카페", "카공", "손님", "노키즈", "더치페이", "축의금", "결혼식", "회식", "직장인", "연차", "알바", "시댁", "명절",
			"데이트", "연인", "커플", "룸메이트", "좌석", "줄서기", "새치기", "환불", "헬스장", "지하철", "버스", "임산부석", "자리 양보", "캠핑", "키오스크", "공공장소");
	/** 논쟁 신호 키워드 - 찬반이 갈릴 만하다는 단서 (하나 이상 있어야 통과, 적합도 가중치 2) */
	public static final List<String> DISPUTE_SIGNALS = List.of("갈등", "분쟁", "논란", "갑론을박", "누리꾼", "네티즌", "커뮤니티", "공분", "민폐", "황당", "갑질",
			"매너", "에티켓", "예절", "불만", "항의", "시비", "다툼", "눈살", "찬반", "vs", "서운", "얌체", "배려",
			// 새 규칙 · 권리 문제도 찬반이 갈리기 쉬움 (규칙은 넓게 거르고, 최종 판단은 AI 또는 관리자 검토)
			"금지", "과태료", "권리", "규제", "의무화", "허용", "찝찝", "불편");
	private static final List<String> POLITICS = List.of("대통령", "국회", "의원", "여당", "야당", "민주당", "국민의힘", "정당", "선거", "총리", "장관",
			"검찰총장", "탄핵", "외교", "북한", "대법원장", "정부", "지자체", "의회", "도지사", "구청장", "군수", "시장실", "공약");
	private static final List<String> CRIME = List.of("살인", "사망", "숨져", "숨진", "폭행", "성범죄", "성폭행", "마약", "화재", "추락", "구속", "기소", "징역",
			"실형", "체포", "흉기", "참사", "유출", "사기", "사고", "부상", "응급", "중상", "경찰 조사", "수사");
	/** 실제 피해자 · 법적 절차가 걸린 무거운 사안 - 사소한 분쟁으로 다루면 안 됨 */
	private static final List<String> SENSITIVE = List.of("유족", "피해자", "학교폭력", "학폭", "법원", "재판", "소송", "선고", "변호사", "자살", "투신",
			"극단적 선택", "장례", "참변", "아동학대", "학대");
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
		if (containsAny(text, SENSITIVE)) return "민감·법적 사안";
		if (count(text, LIFE_KEYWORDS) == 0) return "주제 무관";
		if (count(text, DISPUTE_SIGNALS) == 0) return "논쟁 요소 없음";
		return null;
	}

	/** 적합도 = 생활 장면 키워드 수 + 논쟁 신호 수 x 2 (제목에 있으면 한 번 더) */
	public static int relevance(String text) {
		return count(text, LIFE_KEYWORDS) + count(text, DISPUTE_SIGNALS) * 2;
	}

	public static int relevance(String title, String summary) {
		return relevance(title + " " + (summary == null ? "" : summary)) + relevance(title);
	}

	private static int count(String text, List<String> words) {
		int n = 0;
		for (String k : words) if (text.contains(k)) n++;
		return n;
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
		// 맨 앞 사진 설명 ("○○ 전경. 부산시 제공") · [사진=...] 표기 제거
		String s = body.strip().replaceAll("^[^.]{0,80}\\.\\s*[가-힣A-Za-z0-9 ]{1,20}\\s*제공\\s*", "")
				.replaceAll("\\[[^\\]]{0,60}(사진|제공|그래픽)[^\\]]{0,60}\\]", "")
				.replaceAll("[^.]{0,60}(전경|위치도|모습|조감도|사진)\\.\\s*[가-힣A-Za-z0-9 ]{1,15}\\s*제공\\s*", " ")
				.replaceAll("\\([가-힣]+=[^)]*\\)\\s*[가-힣]{2,4}\\s*기자\\s*=", "")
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
