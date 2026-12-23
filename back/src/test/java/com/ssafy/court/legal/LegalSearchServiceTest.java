package com.ssafy.court.legal;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.util.List;

import org.junit.jupiter.api.Test;

import com.ssafy.court.ai.EmbeddingGateway;
import com.ssafy.court.dao.LegalDocDao;
import com.ssafy.court.domain.LegalDoc;

/** 임베딩이 꺼진 환경에서도 키워드 검색으로 동작하고, 같은 조문의 항 · 호는 하나로 모입니다. */
class LegalSearchServiceTest {

	private static LegalSearchService.Hit hit(long id, String ref, double score) {
		return new LegalSearchService.Hit(doc(id, "test:" + id, ref, "본문 " + id, null), score, score, null);
	}

	@Test
	void archiveCanEnterTopThreeEvenWhenDatabaseAlreadyFilledIt() {
		var current = List.of(hit(1, "민법 제1조", 0.1), hit(2, "민법 제2조", 0.09), hit(3, "민법 제3조", 0.08));
		var archived = List.of(hit(-1, "주택임대차보호법 제6조의3", 0.7), hit(-2, "주택임대차보호법 제6조", 0.6));
		var results = LegalSearchService.mergeSources(current, archived, current.stream().map(LegalSearchService.Hit::doc).toList(), 3, 60);
		assertThat(results).hasSize(3).extracting(h -> h.doc().getRef()).contains("주택임대차보호법 제6조의3");
	}

	@Test
	void sharedArticleUsesCurrentTextAndDoesNotOccupyMultipleSlots() {
		var current = List.of(hit(1, "민법 제750조 제1항", 0.1), hit(2, "민법 제759조", 0.09));
		var archived = List.of(hit(-1, "민법 제750조", 0.8), hit(-2, "민법 제750조 제2항", 0.7));
		var results = LegalSearchService.mergeSources(current, archived, current.stream().map(LegalSearchService.Hit::doc).toList(), 5, 60);
		assertThat(results).hasSize(2);
		assertThat(results.get(0).doc().getDocId()).isEqualTo(1);
		assertThat(results.get(0).doc().getContent()).isEqualTo("본문 1");
		assertThat(results.get(0).score()).isEqualTo(1.0 / 61);
	}

	@Test
	void duplicateStorageDoesNotDisplaceTheBestDatabaseResult() {
		var current = List.of(hit(1, "민법 제759조", 0.1), hit(2, "민법 제217조", 0.09));
		var archived = List.of(hit(-2, "민법 제217조", 0.8), hit(-3, "도로교통법 제5조", 0.7));
		var results = LegalSearchService.mergeSources(current, archived, current.stream().map(LegalSearchService.Hit::doc).toList(), 3, 60);
		assertThat(results.get(0).doc().getRef()).isEqualTo("민법 제759조");
		assertThat(results).extracting(h -> h.doc().getRef()).contains("도로교통법 제5조");
	}

	@Test
	void explicitCitationKeepsPriorityAndUsesDatabaseVersionEvenBelowSearchThreshold() {
		var newer = doc(9, "civil:750", "민법 제750조", "DB 최신 본문", null);
		var results = LegalSearchService.mergeSources(List.of(hit(1, "민법 제1조", 0.1)),
				List.of(hit(-1, "민법 제750조", 1)), List.of(newer), 1, 60);
		assertThat(results.get(0).doc()).isSameAs(newer);
		assertThat(results.get(0).score()).isEqualTo(1);
	}

	@Test
	void realArchiveCompetesWithFullDatabaseResults() {
		LegalSearchService s = service();
		s.loadOnStartup();
		s.replaceIndex(List.of(
				doc(1, "test:1", "민법 제9901조", "임대차 계약갱신 요구", null),
				doc(2, "test:2", "민법 제9902조", "임대차 계약갱신 요구", null),
				doc(3, "test:3", "민법 제9903조", "임대차 계약갱신 요구", null)), "none");
		assertThat(s.search("임대차 계약갱신 요구", 3, LegalSearchService.Mode.SPARSE).hits())
				.anyMatch(h -> h.doc().getDocId() < 0);
	}

	private static LegalDoc doc(long id, String key, String ref, String content, String gloss) {
		return LegalDoc.builder().docId(id).sourceKey(key).lawName(ref.substring(0, ref.indexOf(" 제"))).ref(ref).title("")
				.content(content).gloss(gloss).url("https://www.law.go.kr/").build();
	}

	private LegalSearchService service() {
		EmbeddingGateway embeddings = mock(EmbeddingGateway.class);
		when(embeddings.isAvailable()).thenReturn(false);
		when(embeddings.modelName()).thenReturn("none");
		LegalSearchService s = new LegalSearchService(mock(LegalDocDao.class), embeddings, 0.2, 0.02, 60);
		s.replaceIndex(List.of(
				doc(1, "A:20:1", "공동주택관리법 제20조 제1항", "공동주택의 입주자등은 층간소음으로 인하여 다른 입주자등에게 피해를 주지 아니하도록 노력하여야 한다.", null),
				doc(2, "A:20:2", "공동주택관리법 제20조 제2항", "층간소음 피해를 입은 입주자등은 관리주체에게 층간소음 발생 사실을 알릴 수 있다.", null),
				doc(3, "B:609", "민법 제609조", "사용대차는 당사자 일방이 상대방에게 무상으로 사용, 수익하게 하기 위하여 목적물을 인도할 것을 약정하는 계약이다.",
						"친구에게 책을 공짜로 빌려줬는데 돌려주지 않음. 키워드: 빌려준 물건, 안 돌려줌"),
				doc(4, "C:3:1:21", "경범죄 처벌법 제3조 제1항 제21호", "악기 · 라디오 · 텔레비전 등의 소리를 지나치게 크게 내어 이웃을 시끄럽게 한 사람", null)), "none");
		return s;
	}

	@Test
	void chipsOnlyForArticlesThatExistInTheIndex() {
		var laws = service().mentionedIn("참고로 민법 제609조와 공동주택관리법 제20조 제2항, 민법 제9999조가 있어요. 민법 제609조는 다시.");
		assertThat(laws).extracting(m -> m.get("ref")).containsExactly("민법 제609조", "공동주택관리법 제20조");
		assertThat(laws.get(0)).containsEntry("url", "https://www.law.go.kr/").containsKey("plain");
		assertThat(service().mentionedIn("법 얘기는 없어요")).isEmpty();
	}

	@Test
	void fallsBackToKeywordSearchWhenEmbeddingIsOff() {
		LegalSearchService.Result r = service().search("층간소음 때문에 잠을 못 자요", 5, LegalSearchService.Mode.HYBRID);
		assertThat(r.mode()).startsWith("SPARSE");
		assertThat(r.hits()).isNotEmpty();
		assertThat(r.hits().get(0).doc().getRef()).startsWith("공동주택관리법 제20조");
	}

	@Test
	void keepsOnlyBestChunkPerArticle() {
		LegalSearchService.Result r = service().search("층간소음 피해", 5, LegalSearchService.Mode.SPARSE);
		assertThat(r.hits().stream().filter(h -> h.doc().getRef().startsWith("공동주택관리법 제20조"))).hasSize(1);
	}

	@Test
	void glossBridgesEverydayWordsToLegalTerms() {
		// "사용대차" 라는 말을 몰라도 상황 설명("빌려준 물건, 안 돌려줌")으로 닿습니다.
		LegalSearchService.Result r = service().search("빌려준 물건을 안 돌려줘요", 3, LegalSearchService.Mode.SPARSE);
		assertThat(r.hits()).isNotEmpty();
		assertThat(r.hits().get(0).doc().getRef()).isEqualTo("민법 제609조");
	}

	@Test
	void unrelatedQueryFindsNothing() {
		assertThat(service().search("주식 손절", 3, LegalSearchService.Mode.HYBRID).hits()).isEmpty();
	}

	/** 상담 패널(strict): "어떻게 · 고민" 만 겹친 공유물 조문은 빠지고, 내용어가 맞는 조문은 남습니다. */
	private LegalSearchService withCoOwnership() {
		EmbeddingGateway off = mock(EmbeddingGateway.class);
		when(off.isAvailable()).thenReturn(false);
		when(off.modelName()).thenReturn("none");
		LegalSearchService strict = new LegalSearchService(mock(LegalDocDao.class), off, 0.2, 0.02, 60, 0.03);
		strict.replaceIndex(List.of(
				doc(5, "B:263", "민법 제263조", "공유자는 그 지분을 처분할 수 있고 공유물 전부를 지분의 비율로 사용, 수익할 수 있다.",
						"친구와 공동으로 산 물건을 어떻게 나눌지 고민함. 키워드: 공유물, 지분"),
				doc(3, "B:609", "민법 제609조", "사용대차는 당사자 일방이 상대방에게 무상으로 사용, 수익하게 하기 위하여 목적물을 인도할 것을 약정하는 계약이다.",
						"친구에게 우산을 공짜로 빌려줬는데 돌려주지 않음. 키워드: 빌려준 물건, 안 돌려줌, 우산")), "none");
		return strict;
	}

	@Test
	void strictSearchIgnoresFillerWords() {
		LegalSearchService s = withCoOwnership();
		String career = "커리어 고민 앞으로 커리어를 어떻게 정해야 할 지 고민이에요.";
		assertThat(s.search(career, 3, LegalSearchService.Mode.HYBRID).hits()).isNotEmpty(); // 기본 검색은 잡음까지 냄
		LegalSearchService.Result r = s.search(career, 3, LegalSearchService.Mode.HYBRID, true);
		assertThat(r.hits()).isEmpty();
		assertThat(r.mode()).contains("엄격");
		assertThat(s.search("우산 내놔라 룸메가 우산을 빌려 가서 안 돌려주네요", 3, LegalSearchService.Mode.HYBRID, true).hits())
				.extracting(h -> h.doc().getRef()).containsExactly("민법 제609조");
	}

	@Test
	void queryTokensDropFillersOnlyWhenStrict() {
		assertThat(LegalSearchService.queryTokens("어떻게 해야 할지 고민이에요 층간소음", true)).contains("층간소음")
				.noneMatch(t -> t.contains("고민") || t.contains("어떻") || t.equals("해야"));
		assertThat(LegalSearchService.queryTokens("어떻게 고민", false)).contains("어떻게", "고민");
	}

	@Test
	void articleKeyDropsParagraphAndItem() {
		assertThat(LegalSearchService.articleKey("000001:3:1:21")).isEqualTo("000001:3");
		assertThat(LegalSearchService.articleKey("012345:20의2")).isEqualTo("012345:20의2");
	}
}
