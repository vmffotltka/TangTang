package com.ssafy.court.legal;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.HashSet;
import java.util.List;
import java.util.stream.Collectors;

import org.junit.jupiter.api.Test;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.domain.LegalDoc;

/** 국가법령정보 API 조문 JSON → 검색 단위. 실제 응답에서 본 모양(가지 조문, 가지 호, 짧은 목록)을 그대로 씁니다. */
class LawChunkerTest {

	@Test
	void shortArticleIsOneChunkWithRefAndUrl() {
		JsonNode a = JsonUtil.tree("""
				{"조문번호":"759","조문제목":"동물의 점유자의 책임","조문내용":"제759조(동물의 점유자의 책임) ① 동물의 점유자는 그 동물이 타인에게 가한 손해를 배상할 책임이 있다. <개정 2014.12.30>",
				 "조문시행일자":"20150101"}""");
		List<LegalDoc> docs = LawChunker.chunk("001706", "민법", a);
		assertThat(docs).hasSize(1);
		LegalDoc d = docs.get(0);
		assertThat(d.getRef()).isEqualTo("민법 제759조");
		assertThat(d.getSourceKey()).isEqualTo("001706:759");
		assertThat(d.getUrl()).isEqualTo("https://www.law.go.kr/법령/민법/제759조");
		assertThat(d.getContent()).doesNotContain("개정");
	}

	@Test
	void branchArticleIsCitedAsArticleUi() {
		JsonNode a = JsonUtil.tree("""
				{"조문번호":"20","조문가지번호":"2","조문제목":"간접흡연의 방지 등","조문내용":"제20조의2(간접흡연의 방지 등) ① 공동주택의 입주자등은 발코니, 화장실 등 세대 내에서의 흡연으로 인하여 다른 입주자등에게 피해를 주지 아니하도록 노력하여야 한다."}""");
		LegalDoc d = LawChunker.chunk("012345", "공동주택관리법", a).get(0);
		assertThat(d.getRef()).isEqualTo("공동주택관리법 제20조의2");
		assertThat(d.getSourceKey()).isEqualTo("012345:20의2");
		assertThat(d.getUrl()).endsWith("/공동주택관리법/제20조의2");
	}

	@Test
	void longParagraphSplitsPerItemAndBranchItemsGetOwnKeys() {
		String filler = "가".repeat(300); // 합쳐서 MAX_CHARS 를 넘도록
		JsonNode a = JsonUtil.tree("""
				{"조문번호":"3","조문제목":"경범죄의 종류","조문내용":"제3조(경범죄의 종류)",
				 "항":[{"항번호":"①","항내용":"① 다음 각 호의 어느 하나에 해당하는 사람은 벌금에 처한다.",
				   "호":[{"호번호":"1.","호내용":"1. (빈집 등에의 침입) %s"},
				         {"호번호":"6.","호내용":"6. (인근소란 등) %s"},
				         {"호번호":"6.","호내용":"6의2. (가지 호) %s"},
				         {"호번호":"7.","호내용":"7. 삭제 <2013.5.22>"}]}]}""".formatted(filler, filler, filler));
		List<LegalDoc> docs = LawChunker.chunk("000001", "경범죄 처벌법", a);
		assertThat(docs).extracting(LegalDoc::getRef).containsExactly(
				"경범죄 처벌법 제3조 제1호", "경범죄 처벌법 제3조 제6호", "경범죄 처벌법 제3조 제6호의2");
		assertThat(docs).extracting(LegalDoc::getSourceKey).doesNotHaveDuplicates();
		assertThat(docs.get(1).getTitle()).isEqualTo("경범죄의 종류 - 인근소란 등");
		// 호만 떼어 내도 "누가 · 무엇을" 문맥이 남도록 항 머리말을 붙입니다.
		assertThat(docs.get(1).getContent()).contains("벌금에 처한다").contains("인근소란");
	}

	@Test
	void shortItemListIsPackedInsteadOfOneChunkPerItem() {
		StringBuilder items = new StringBuilder();
		for (int i = 1; i <= 40; i++) {
			if (i > 1) items.append(',');
			items.append("{\"호번호\":\"").append(i).append(".\",\"호내용\":\"").append(i).append(". 시설 이름 ").append(i).append("번 청사\"}");
		}
		JsonNode a = JsonUtil.tree("""
				{"조문번호":"9","조문제목":"금연을 위한 조치","조문내용":"제9조(금연을 위한 조치)",
				 "항":[{"항번호":"①","항내용":"① 첫째 항 %s"},
				       {"항번호":"④","항내용":"④ 다음 각 호의 시설은 금연구역으로 지정하여야 한다.","호":[%s]}]}""".formatted("나".repeat(700), items));
		List<LegalDoc> docs = LawChunker.chunk("000223", "국민건강증진법", a);
		List<LegalDoc> fourth = docs.stream().filter(d -> d.getSourceKey().startsWith("000223:9:4")).toList();
		assertThat(fourth).hasSizeLessThan(5);
		assertThat(fourth).allSatisfy(d -> {
			assertThat(d.getRef()).isEqualTo("국민건강증진법 제9조 제4항");
			assertThat(d.getContent().length()).isLessThanOrEqualTo(LawChunker.MAX_CHARS + 40);
		});
		assertThat(new HashSet<>(docs.stream().map(LegalDoc::getSourceKey).toList())).hasSameSizeAs(docs);
		String all = fourth.stream().map(LegalDoc::getContent).collect(Collectors.joining(" "));
		assertThat(all).contains("1. 시설 이름 1번").contains("40. 시설 이름 40번");
	}

	@Test
	void paragraphNumberFromCircledDigit() {
		assertThat(LawChunker.paragraphNo("③", 1)).isEqualTo(3);
		assertThat(LawChunker.paragraphNo("", 2)).isEqualTo(2);
	}
}
