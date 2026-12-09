package com.ssafy.court.tool;

import java.util.Map;

import org.springframework.ai.chat.model.ToolContext;

/** ToolContext 에서 사건 번호 · 당사자 측 · 익명 별칭을 꺼냅니다. LLM 이 다른 사건을 조회하지 못하도록 인자로 받지 않습니다. */
final class ToolContexts {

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

	static String category(ToolContext ctx) {
		Object c = ctx.getContext().get("category");
		return c == null ? null : c.toString();
	}
}
