package com.ssafy.court.ai;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;
import org.springframework.ai.openai.OpenAiChatOptions;

/** 추론 모델(gpt-5 · gpt-6 · o 계열)은 temperature 1 과 max_completion_tokens 만 받습니다. */
class AiGatewayOptionsTest {

	@Test
	void 추론_모델을_가린다() {
		assertTrue(AiGateway.isReasoningModel("gpt-6.1-terra"));
		assertTrue(AiGateway.isReasoningModel("gpt-5.4-mini"));
		assertTrue(AiGateway.isReasoningModel("o3"));
		assertFalse(AiGateway.isReasoningModel("gpt-4.1"));
		assertFalse(AiGateway.isReasoningModel("gpt-4o-mini"));
		assertFalse(AiGateway.isReasoningModel(""));
		assertFalse(AiGateway.isReasoningModel(null));
	}

	@Test
	void 추론_모델은_temperature_1과_max_completion_tokens() {
		OpenAiChatOptions o = AiGateway.options("gpt-6.1-terra", 0.2, 1200).build();
		assertEquals("gpt-6.1-terra", o.getModel());
		assertEquals(1.0, o.getTemperature());
		assertEquals(4000, o.getMaxCompletionTokens());
		assertNull(o.getMaxTokens());
	}

	@Test
	void 일반_모델은_그대로() {
		OpenAiChatOptions o = AiGateway.options("gpt-4.1", 0.2, 1200).build();
		assertEquals(0.2, o.getTemperature());
		assertEquals(1200, o.getMaxTokens());
		assertNull(o.getMaxCompletionTokens());
	}
}
