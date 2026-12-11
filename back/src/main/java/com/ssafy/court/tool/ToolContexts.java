package com.ssafy.court.tool;

import java.util.Collection;
import java.util.List;
import java.util.Map;

import org.springframework.ai.chat.model.ToolContext;

/** ToolContext 에서 사건 번호 · 당사자 측 · 익명 별칭을 꺼냅니다. LLM 이 다른 사건을 조회하지 못하도록 인자로 받지 않습니다. */
public final class ToolContexts {

	private ToolContexts() {
	}

	static long caseId(ToolContext ctx) {
		return ((Number) ctx.getContext().get("caseId")).longValue();
	}

	static String side(ToolContext ctx) {
		return (String) ctx.getContext().get("side");
	}

	@SuppressWarnings("unchecked")
	static Map<String, String> aliases(ToolContext ctx) {
		return (Map<String, String>) ctx.getContext().get("aliases");
	}

	/** 이번 호출에서 검색된 조문 인용 표기를 모읍니다 - 호출 쪽이 넣어 둔 "lawRefs" 집합이 있을 때만 */
	@SuppressWarnings("unchecked")
	static void recordLaws(ToolContext ctx, Map<String, Object> result) {
		if (!(ctx.getContext().get(LAW_REFS) instanceof Collection<?> refs)) return;
		for (Map<String, Object> law : (List<Map<String, Object>>) result.get("laws")) ((Collection<Object>) refs).add(law.get("ref"));
	}

	public static final String LAW_REFS = "lawRefs";

	static String category(ToolContext ctx) {
		Object c = ctx.getContext().get("category");
		return c == null ? null : c.toString();
	}
}
