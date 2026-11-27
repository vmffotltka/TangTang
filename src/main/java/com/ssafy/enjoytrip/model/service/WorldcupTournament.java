package com.ssafy.enjoytrip.model.service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.*;

/** 세션별 16·32강 대진. 클라이언트가 보낸 순위나 관광지 내용을 믿지 않고 서버에서 선택을 누적합니다. */
public class WorldcupTournament {

	private final String id = UUID.randomUUID().toString();
	private final List<Preference> preferences;
	private final Selection selection;
	private final List<Match> matches = new ArrayList<>();
	private List<Candidate> round;
	private final List<Candidate> nextRound = new ArrayList<>();
	private int offset;
	private Report report;

	public WorldcupTournament(List<Preference> preferences, Selection selection) {
		int size = selection.candidates().size();
		if ((size != 16 && size != 32) || selection.candidates().stream().map(Candidate::contentId).distinct().count() != size) throw new IllegalArgumentException("16개 또는 32개의 서로 다른 관광지가 필요합니다.");
		this.preferences = List.copyOf(preferences);
		this.selection = selection;
		this.round = selection.candidates();
	}

	public synchronized State state() {
		boolean complete = round.size() == 1;
		return new State(id, preferences, selection.candidates().size(), matches.size(), round.size(), offset / 2 + 1, complete ? null : round.get(offset), complete ? null : round.get(offset + 1), complete ? round.getFirst() : null, selection.aiUsed(), selection.notice(), bracket());
	}

	/**
	 * 지금까지의 대진표. 끝난 라운드는 실제 경기 기록으로, 진행 중인 라운드는 현재 대진으로 채우고,
	 * 다음 라운드는 이미 정해진 승자만 채워 둡니다. (아직 정해지지 않은 자리는 null)
	 */
	public synchronized List<BracketRound> bracket() {
		List<BracketRound> rounds = new ArrayList<>();
		List<Candidate> winnersOfPrevious = List.of();
		for (int size = selection.candidates().size(); size >= 2; size /= 2) {
			final int roundSize = size;
			List<Match> played = matches.stream().filter(m -> m.roundSize() == roundSize).toList();
			List<Candidate> entrants = new ArrayList<>();
			if (roundSize > round.size()) played.forEach(m -> { entrants.add(m.left()); entrants.add(m.right()); });
			else if (roundSize == round.size()) entrants.addAll(round);
			else entrants.addAll(winnersOfPrevious);
			List<BracketMatch> games = new ArrayList<>();
			List<Candidate> winners = new ArrayList<>();
			for (int i = 0; i < roundSize / 2; i++) {
				Candidate winner = i < played.size() ? played.get(i).winner() : null;
				boolean current = roundSize == round.size() && round.size() > 1 && i == offset / 2;
				games.add(new BracketMatch(slot(entrants, i * 2), slot(entrants, i * 2 + 1), winner == null ? null : winner.contentId(), current));
				winners.add(winner);
			}
			rounds.add(new BracketRound(roundSize, roundLabel(roundSize), List.copyOf(games)));
			winnersOfPrevious = winners;
		}
		return List.copyOf(rounds);
	}

	private static BracketSlot slot(List<Candidate> entrants, int index) {
		Candidate candidate = index < entrants.size() ? entrants.get(index) : null;
		return candidate == null ? null : new BracketSlot(candidate.contentId(), candidate.title(), candidate.image());
	}

	public static String roundLabel(int roundSize) {
		return roundSize == 2 ? "결승" : roundSize + "강";
	}

	public synchronized State choose(VoteRequest request) {
		if (request == null || !id.equals(request.id())) throw conflict("다른 월드컵이 시작되었어요. 현재 대진을 다시 불러와주세요.");
		// 응답 유실 후 동일한 요청을 재전송해도 다음 경기를 건너뛰지 않습니다.
		if (request.matchIndex() >= 0 && request.matchIndex() < matches.size() && matches.get(request.matchIndex()).winner().contentId().equals(request.winnerId())) return state();
		if (request.matchIndex() != matches.size() || round.size() == 1) throw conflict("이미 선택한 경기이거나 대진이 바뀌었어요. 현재 대진을 다시 확인해주세요.");
		Candidate left = round.get(offset);
		Candidate right = round.get(offset + 1);
		Candidate winner = left.contentId().equals(request.winnerId()) ? left : right.contentId().equals(request.winnerId()) ? right : null;
		if (winner == null) throw ServiceException.badRequest("화면에 표시된 두 관광지 중 하나를 선택해주세요.");
		matches.add(new Match(round.size(), left, right, winner));
		nextRound.add(winner);
		offset += 2;
		if (offset == round.size()) {
			round = List.copyOf(nextRound);
			nextRound.clear();
			offset = 0;
		}
		return state();
	}

	/** 마지막 경기 선택을 취소하고 그 경기로 돌아갑니다. 리포트를 만든 뒤에는 결과가 바뀌지 않도록 막습니다. */
	public synchronized State undo(UndoRequest request) {
		if (request == null || !id.equals(request.id())) throw conflict("다른 월드컵이 시작되었어요. 현재 대진을 다시 불러와주세요.");
		if (report != null) throw conflict("리포트를 만든 뒤에는 되돌릴 수 없어요.");
		if (matches.isEmpty()) throw conflict("첫 경기라서 되돌릴 선택이 없어요.");
		Match last = matches.removeLast();
		if (offset == 0) {
			// 마지막 선택으로 라운드가 넘어갔거나 우승이 정해졌으므로, 그 라운드를 경기 기록으로 다시 만듭니다.
			List<Match> sameRound = matches.stream().filter(m -> m.roundSize() == last.roundSize()).toList();
			List<Candidate> entrants = new ArrayList<>();
			sameRound.forEach(m -> { entrants.add(m.left()); entrants.add(m.right()); });
			entrants.add(last.left());
			entrants.add(last.right());
			round = List.copyOf(entrants);
			nextRound.clear();
			sameRound.forEach(m -> nextRound.add(m.winner()));
			offset = sameRound.size() * 2;
		} else {
			nextRound.removeLast();
			offset -= 2;
		}
		return state();
	}

	public synchronized List<Standing> standings() {
		if (round.size() != 1) throw conflict("결승까지 선택하면 취향 리포트가 완성돼요.");
		Map<String, Integer> ranks = new HashMap<>();
		Map<String, Integer> wins = new HashMap<>();
		for (Match match : matches) {
			Candidate loser = match.left().equals(match.winner()) ? match.right() : match.left();
			ranks.put(loser.contentId(), match.roundSize() / 2 + 1);
			wins.merge(match.winner().contentId(), 1, Integer::sum);
		}
		ranks.put(round.getFirst().contentId(), 1);
		return selection.candidates().stream().map(c -> new Standing(ranks.get(c.contentId()), c, wins.getOrDefault(c.contentId(), 0)))
				.sorted(Comparator.comparingInt(Standing::rank)).toList();
	}

	public List<Trait> traits() {
		List<Trait> result = new ArrayList<>();
		for (Question question : WorldcupPreferences.questions()) {
			int left = votesFor(question.left().value());
			int right = votesFor(question.right().value());
			String declared = preferences.stream().filter(p -> p.key().equals(question.key())).findFirst().orElseThrow().choice();
			String explanation;
			if ("transport".equals(question.key())) explanation = "처음에 고른 이동 방식은 '" + declared + "'예요. 횟수는 소개 글에 나온 횟수이고, 실제 교통편이나 주차는 확인하지 않았어요.";
			else if (left + right == 0) explanation = "고른 곳들 소개에서 비교할 만한 표현을 찾지 못했어요. 처음에 고른 '" + declared + "'만 적어 두었어요.";
			else if (left == right) explanation = "양쪽 표현이 같은 횟수로 나왔어요.";
			else explanation = "고른 곳들 소개에 '" + (left > right ? question.left().label() : question.right().label()) + "' 관련 표현이 더 많이 나왔어요.";
			result.add(new Trait(question.label(), declared, question.left().label(), question.right().label(), left, right, explanation));
		}
		return List.copyOf(result);
	}

	private int votesFor(String value) {
		return (int) matches.stream().filter(m -> m.winner().evidence().stream().anyMatch(e -> e.value().equals(value))).count();
	}

	public String id() { return id; }
	public List<Preference> preferences() { return preferences; }
	public Selection selection() { return selection; }
	public List<Match> matches() { return List.copyOf(matches); }
	public Report report() { return report; }
	public void report(Report report) { this.report = report; }

	private static ServiceException conflict(String message) {
		return new ServiceException(409, message);
	}
}
