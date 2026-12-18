package com.ssafy.court.tool;

import java.util.Map;

import org.springframework.ai.chat.model.ToolContext;
import org.springframework.ai.tool.annotation.Tool;
import org.springframework.ai.tool.annotation.ToolParam;
import org.springframework.stereotype.Component;

import com.ssafy.court.service.FactSlotService;
import com.ssafy.court.service.TrialRecordService;

import lombok.RequiredArgsConstructor;

/** 상담 변호사가 쓰는 Tool - getCaseSummary, saveFact */
@Component
@RequiredArgsConstructor
public class ConsultTools {

	private final TrialRecordService recordService;
	private final FactSlotService factSlotService;

	@Tool(description = "지금 상담 중인 사건의 사건번호, 제목, 카테고리, 한 줄 요약, 상태를 조회합니다.")
	public Map<String, Object> getCaseSummary(ToolContext ctx) {
		return recordService.caseSummary(ToolContexts.caseId(ctx));
	}

	@Tool(description = """
			의뢰인이 답해서 확인된 사실 한 가지를 진술서 초안에 저장합니다. 의뢰인이 말하지 않은 내용은 저장하지 않습니다.
			slot 은 WHEN(언제), WHO(누가), WHAT(무엇을 했는지 - 의뢰인 본인이 한 말 포함), QUOTE(상대방이 의뢰인에게 한 말만), WANT(의뢰인이 원하는 결과) 중 하나입니다.
			의뢰인이 지금 상담에서 하는 말 · 바람은 QUOTE 가 아닙니다.
			같은 slot 에 다시 저장하면 앞 내용과 합치거나 덮어씁니다. 결과로 아직 모르는 사실을 돌려줍니다.""")
	public String saveFact(@ToolParam(description = "WHEN, WHO, WHAT, QUOTE, WANT 중 하나") String slot,
			@ToolParam(description = "의뢰인이 말한 사실을 한두 문장으로 정리한 내용") String content, ToolContext ctx) {
		return factSlotService.saveFact(ToolContexts.caseId(ctx), ToolContexts.side(ctx), slot, content);
	}
}
