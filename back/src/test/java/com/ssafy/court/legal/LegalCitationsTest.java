package com.ssafy.court.legal;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import java.util.Set;

import org.junit.jupiter.api.Test;

/** 법령 인용 검증 - 검색된 조문만 남기고, 지어낸 조문 번호는 "관련 법령" 으로 바꿉니다. */
class LegalCitationsTest {

	private static final List<String> KNOWN = List.of("민법", "경범죄 처벌법", "공동주택관리법", "형법");

	@Test
	void extractsMultiWordLawNamesAndBranchArticles() {
		List<LegalCitations.Citation> cites = LegalCitations.extract(
				"경범죄 처벌법 제3조 제1항 제21호와 공동주택관리법 제20조의2, 민법 제 759 조를 보면", KNOWN);
		assertThat(cites).extracting(LegalCitations.Citation::key)
				.containsExactly("경범죄처벌법제3조", "공동주택관리법제20의2조", "민법제759조");
	}

	@Test
	void keepsRetrievedCitationAndReplacesUnknownOnesWithTail() {
		Set<String> allowed = LegalCitations.keysOf(List.of("민법 제759조", "경범죄 처벌법 제3조 제1항 제21호"));
		String out = LegalCitations.sanitize(
				"민법 제759조의 취지와 경범죄 처벌법 제3조에 비추어, 민법 제999조 제2항과 도로교통법 제32조 제1항 제3호도 고려한다.", allowed, KNOWN);
		assertThat(out).isEqualTo("민법 제759조의 취지와 경범죄 처벌법 제3조에 비추어, 관련 법령과 관련 법령도 고려한다.");
	}

	@Test
	void keyOfRefIgnoresParagraphAndItem() {
		assertThat(LegalCitations.keyOfRef("경범죄 처벌법 제3조 제1항 제21호")).isEqualTo("경범죄처벌법제3조");
		assertThat(LegalCitations.keyOfRef("공동주택관리법 제20조의2")).isEqualTo("공동주택관리법제20의2조");
	}

	@Test
	void textWithoutCitationsIsUnchanged() {
		String text = "당사자 A의 [사실2] 에 비추어 보면 약속을 어긴 것으로 보인다.";
		assertThat(LegalCitations.sanitize(text, Set.of(), KNOWN)).isEqualTo(text);
	}
}
