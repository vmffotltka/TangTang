package com.ssafy.enjoytrip.model.service;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import org.jsoup.Jsoup;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.*;

/** 선택지와 검색어를 한 곳에서 관리하고, 실제 제목·소개에 등장한 표현만 근거로 남깁니다. */
public final class WorldcupPreferences {

	private static final List<Question> QUESTIONS = List.of(
			new Question("landscape", "더 좋아하는 풍경", new Option("mountain", "산", "숲길이나 계곡"), new Option("sea", "바다", "해변이나 바닷가 산책")),
			new Question("movement", "여행지에서 다닐 때", new Option("cycling", "자전거", "자전거 타고 여기저기"), new Option("walking", "도보", "천천히 걸으면서 구경")),
			new Question("transport", "여행지까지 갈 때", new Option("public", "대중교통", "기차나 버스로"), new Option("car", "자동차", "차 타고 편하게")),
			new Question("setting", "머물고 싶은 곳", new Option("nature", "자연", "조용한 자연 속"), new Option("city", "도시", "볼거리 많은 시내")),
			new Question("activity", "여행에서 더 좋은 것", new Option("experience", "체험", "직접 해 보는 체험"), new Option("sightseeing", "구경", "둘러보며 구경하기")),
			new Question("pace", "여유 시간이 생기면", new Option("shopping", "쇼핑", "시장이나 가게 구경"), new Option("rest", "쉼", "아무것도 안 하고 쉬기")),
			new Question("environment", "하루를 보낼 곳", new Option("indoor", "실내", "박물관이나 전시관"), new Option("outdoor", "야외", "공원이나 바깥 풍경")),
			new Question("atmosphere", "좋아하는 분위기", new Option("quiet", "한적함", "사람 적고 조용한 곳"), new Option("lively", "활기", "사람 많고 북적이는 곳")),
			new Question("culture", "관심 가는 쪽", new Option("heritage", "역사", "궁, 한옥, 옛날 이야기"), new Option("modern", "현대문화", "전시, 디자인, 요즘 문화")),
			new Question("focus", "여행에서 남기고 싶은 것", new Option("photo", "사진", "예쁜 사진 몇 장"), new Option("learning", "배움", "새로 알게 된 이야기")),
			new Question("effort", "활동은 어느 정도로", new Option("gentle", "여유롭게", "가볍게 산책 정도"), new Option("adventure", "도전하기", "등산이나 레포츠")),
			new Question("interest", "더 눈이 가는 것", new Option("architecture", "건축", "멋진 건물이나 공간"), new Option("garden", "정원", "꽃과 나무가 많은 곳")));

	private static final Map<String, List<String>> KEYWORDS = Map.ofEntries(
			Map.entry("mountain", List.of("등산", "산림", "산행", "국립공원", "봉우리", "계곡", "휴양림")),
			Map.entry("sea", List.of("바다", "해변", "해수욕장", "해안", "항구", "방파제", "등대")),
			Map.entry("cycling", List.of("자전거", "라이딩", "사이클", "레일바이크")),
			Map.entry("walking", List.of("산책", "둘레길", "도보", "탐방", "걷기", "트레킹")),
			Map.entry("public", List.of("버스", "지하철", "기차역", "철도역", "대중교통")),
			Map.entry("car", List.of("주차", "드라이브", "자동차")),
			Map.entry("nature", List.of("자연", "숲", "계곡", "호수", "습지", "해변", "수목원")),
			Map.entry("city", List.of("도심", "도시", "거리", "골목", "미술관", "박물관")),
			Map.entry("experience", List.of("체험", "공방", "레포츠", "레저", "만들기", "서핑")),
			Map.entry("sightseeing", List.of("관람", "전시", "전망", "경관", "박물관", "유적")),
			Map.entry("shopping", List.of("쇼핑", "시장", "상점", "백화점", "아울렛", "공예품")),
			Map.entry("rest", List.of("휴식", "휴양", "쉼", "힐링", "공원", "온천", "정원")),
			Map.entry("indoor", List.of("실내", "박물관", "미술관", "전시관", "과학관")),
			Map.entry("outdoor", List.of("야외", "해변", "산책로", "공원", "수목원")),
			Map.entry("quiet", List.of("고요", "한적", "조용", "명상", "휴양림")),
			Map.entry("lively", List.of("번화", "활기", "시장", "상점", "문화거리")),
			Map.entry("heritage", List.of("역사", "전통", "유적", "문화재", "고궁", "한옥")),
			Map.entry("modern", List.of("현대", "디자인", "미디어", "갤러리", "미술관")),
			Map.entry("photo", List.of("사진", "포토", "전망", "일몰", "일출")),
			Map.entry("learning", List.of("교육", "해설", "박물관", "과학관", "학습")),
			Map.entry("gentle", List.of("산책", "감상", "휴식", "정원", "평지")),
			Map.entry("adventure", List.of("등산", "암벽", "래프팅", "서핑", "패러글라이딩", "짚라인")),
			Map.entry("architecture", List.of("건축", "한옥", "건물", "성당", "고궁")),
			Map.entry("garden", List.of("정원", "수목원", "식물원", "꽃", "나무")));

	private WorldcupPreferences() {
	}

	public static List<Question> questions() {
		return QUESTIONS;
	}

	public static List<Preference> parse(Map<String, String> values) {
		if (values == null || values.size() != QUESTIONS.size()) throw ServiceException.badRequest(QUESTIONS.size() + "가지 취향을 모두 선택해주세요.");
		List<Preference> result = new ArrayList<>();
		for (Question question : QUESTIONS) {
			String value = values.get(question.key());
			Option option = question.left().value().equals(value) ? question.left() : question.right().value().equals(value) ? question.right() : null;
			if (option == null) throw ServiceException.badRequest(question.label() + "의 선택값이 올바르지 않습니다.");
			result.add(new Preference(question.key(), question.label(), option.value(), option.label()));
		}
		return List.copyOf(result);
	}

	public static List<String> keywords(List<Preference> preferences) {
		return preferences.stream().flatMap(p -> KEYWORDS.get(p.value()).stream()).distinct().toList();
	}

	public static Candidate candidate(AttractionDto attraction) {
		String overview = plain(attraction.getOverview(), 900);
		String title = plain(attraction.getTitle(), 200);
		String text = title + ". " + overview;
		List<Evidence> evidence = new ArrayList<>();
		for (Question question : QUESTIONS) {
			for (Option option : List.of(question.left(), question.right())) {
				for (String keyword : KEYWORDS.get(option.value())) {
					int index = text.indexOf(keyword);
					if (index < 0) continue;
					String quote = text.substring(Math.max(0, index - 30), Math.min(text.length(), index + keyword.length() + 75));
					evidence.add(new Evidence(option.value(), option.label(), quote, keyword));
					break;
				}
			}
		}
		String image = attraction.getImage();
		if (image == null || !image.matches("^https?://[^\\s]+$")) image = "";
		String source = "ADMIN".equals(attraction.getSource()) ? "EnjoyTrip 등록 관광지" : "한국관광공사 TourAPI · EnjoyTrip 저장 정보";
		return new Candidate(attraction.getContentId(), title, plain(attraction.getAddr(), 300), image, AttractionService.CONTENT_TYPES.getOrDefault(attraction.getContentTypeId(), "관광지"), overview, List.copyOf(evidence), source);
	}

	public static int score(Candidate candidate, List<Preference> preferences) {
		return (int) preferences.stream().filter(p -> candidate.evidence().stream().anyMatch(e -> e.value().equals(p.value()))).count();
	}

	private static String plain(String value, int limit) {
		String text = value == null ? "" : Jsoup.parse(value).text();
		return text.substring(0, Math.min(text.length(), limit));
	}
}
