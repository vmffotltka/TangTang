package com.ssafy.enjoytrip.model.dto;

import java.util.List;
import java.util.Map;

/** 월드컵의 입력, 검색 근거, 대진과 리포트 응답. 관광지 정보는 서버 조회 결과만 사용합니다. */
public final class WorldcupDto {

	private WorldcupDto() {
	}

	public record Option(String value, String label, String description) {
	}

	public record Question(String key, String label, Option left, Option right) {
	}

	public record StartRequest(Map<String, String> preferences, String sidoCode, Integer size) {
	}

	public record Preference(String key, String label, String value, String choice) {
	}

	/** 취향 근거: 관광지 소개(quote)에 실제로 나온 표현(keyword) 때문에 이 취향(label)과 연결했다는 뜻입니다. */
	public record Evidence(String value, String label, String quote, String keyword) {
	}

	public record Candidate(String contentId, String title, String addr, String image, String contentType, String overview, List<Evidence> evidence, String source) {
	}

	public record Selection(List<Candidate> candidates, List<Candidate> alternatives, boolean aiUsed, int retrievedCount, String notice) {
	}

	public record VoteRequest(String id, int matchIndex, String winnerId) {
	}

	public record Match(int roundSize, Candidate left, Candidate right, Candidate winner) {
	}

	public record State(String id, List<Preference> preferences, int size, int completedMatches, int roundSize, int matchNumber, Candidate left, Candidate right, Candidate winner, boolean aiUsed, String notice, List<BracketRound> bracket) {
	}

	/** 대진표 칸. 아직 정해지지 않은 자리는 null입니다. */
	public record BracketSlot(String contentId, String title, String image) {
	}

	/** 되돌리기 요청: 지금 보고 있는 월드컵에서 마지막 경기 선택을 취소합니다. */
	public record UndoRequest(String id) {
	}

	/** 여행 코스 요청. contentIds는 우선순위 순서(우승 → 준우승 → …)이며 서버가 DB의 관광지 정보로 다시 확인합니다. */
	public record CourseRequest(List<String> contentIds, Integer days, String transport) {
	}

	/** 코스의 한 장소. legDistance·legMinutes는 앞 장소에서 오는 직선거리(m)와 예상 이동 시간(분)이며 첫 장소는 null입니다. */
	public record CourseStop(String contentId, String title, String addr, String image, double lat, double lng, int day, boolean fromTournament, Integer legDistance, Integer legMinutes) {
	}

	public record CourseDay(int day, String title, String note, List<CourseStop> stops, int distance, int moveMinutes) {
	}

	public record Course(int days, String transport, List<CourseDay> plan, int totalDistance, boolean aiUsed, String notice) {
	}

	public record BracketMatch(BracketSlot left, BracketSlot right, String winnerId, boolean current) {
	}

	/** 한 라운드(16강, 8강, 4강, 결승)의 경기 목록. */
	public record BracketRound(int size, String label, List<BracketMatch> matches) {
	}

	public record Standing(int rank, Candidate candidate, int wins) {
	}

	public record Trait(String label, String declared, String left, String right, int leftVotes, int rightVotes, String explanation) {
	}

	public record Narrative(String headline, String summary, boolean aiUsed) {
	}

	public record Report(String id, String createdAt, int size, List<Preference> preferences, Candidate winner, List<Standing> standings, List<Candidate> alternatives, List<Match> matches, List<Trait> traits, String headline, String summary, boolean aiUsed, boolean selectionAiUsed, String notice, List<BracketRound> bracket) {
	}
}
