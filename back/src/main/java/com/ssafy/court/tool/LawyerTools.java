package com.ssafy.court.tool;

import java.util.List;
import java.util.Map;

import org.springframework.ai.chat.model.ToolContext;
import org.springframework.ai.tool.annotation.Tool;
import org.springframework.ai.tool.annotation.ToolParam;
import org.springframework.stereotype.Component;

import com.ssafy.court.legal.LegalSearchService;
import com.ssafy.court.service.PrecedentService;
import com.ssafy.court.service.TrialRecordService;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/** 변론 변호사(국선변호인 포함)가 쓰는 Tool - getCaseSummary, getStatement(자기 측), getArguments, searchPrecedents, searchLaws */
@Slf4j
@Component
@RequiredArgsConstructor
public class LawyerTools {

	private final TrialRecordService recordService;
	private final PrecedentService precedentService;
	private final LegalSearchService legalSearch;

	@Tool(description = "변론 중인 사건의 사건번호, 제목, 카테고리, 한 줄 요약을 조회합니다.")
	public Map<String, Object> getCaseSummary(ToolContext ctx) {
		return recordService.caseSummaryFor(ToolContexts.caseId(ctx), ToolContexts.side(ctx));
	}

	@Tool(description = "의뢰인(자기 측)의 확정된 진술서를 조회합니다. 각 줄의 [사실1], [주장1] 같은 번호를 변론에 인용하세요. 진술서에 없는 사실은 만들지 마세요.")
	public List<String> getStatement(ToolContext ctx) {
		return recordService.statementLines(ToolContexts.caseId(ctx), ToolContexts.side(ctx));
	}

	@Tool(description = "지금까지 진행된 라운드별 변론 기록(원고 측, 피고 측)을 조회합니다. 상대 측 이전 변론을 반박할 때 사용합니다.")
	public List<Map<String, Object>> getArguments(ToolContext ctx) {
		return recordService.argumentView(ToolContexts.caseId(ctx), null);
	}

	@Tool(description = "이 사건과 비슷한 과거 판례(선고된 사건) 상위 3건을 텍스트 유사도로 찾습니다. 판례를 인용할 때는 사건번호를 쓰세요.")
	public List<Map<String, Object>> searchPrecedents(@ToolParam(description = "찾을 쟁점이나 상황을 짧게 쓴 검색어") String query, ToolContext ctx) {
		return precedentService.search(query, ToolContexts.category(ctx), 3, ToolContexts.caseId(ctx));
	}

	@Tool(description = "의뢰인 주장에 관련된 현행 법령 조문을 국가법령정보센터 자료에서 찾습니다. 인용은 결과에 나온 조문만, '법령명 제N조' 형태로 하세요. laws 가 비면 법령을 인용하지 마세요.")
	public Map<String, Object> searchLaws(@ToolParam(description = "찾을 쟁점이나 상황을 법률 용어와 일상어를 섞어 짧게 쓴 검색어") String query, ToolContext ctx) {
		Map<String, Object> result = legalSearch.toolResult(query, 3);
		ToolContexts.recordLaws(ctx, result); // 변론 본문의 인용을 이 결과로 검증 (LawyerAgent)
		log.info("[변론 Tool] searchLaws({}) \"{}\" → {}", ToolContexts.side(ctx), query,
				((List<?>) result.get("laws")).stream().map(l -> ((Map<?, ?>) l).get("ref")).toList());
		return result;
	}
}
