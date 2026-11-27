package com.ssafy.enjoytrip.planner;

import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Deque;
import java.util.List;

import org.springframework.ai.chat.messages.AssistantMessage;
import org.springframework.ai.chat.model.ChatModel;
import org.springframework.ai.chat.model.ChatResponse;
import org.springframework.ai.chat.model.Generation;
import org.springframework.ai.chat.prompt.Prompt;

/** 실제 ChatClient 뒤에 두는 테스트용 모델 - 정해진 답을 차례로 돌려주고 받은 Prompt를 기록합니다. */
public class StubChatModel implements ChatModel {

	private final Deque<String> replies = new ArrayDeque<>();
	public final List<Prompt> prompts = new ArrayList<>();

	public StubChatModel(String... replies) {
		this.replies.addAll(List.of(replies));
	}

	@Override
	public ChatResponse call(Prompt prompt) {
		prompts.add(prompt);
		if (replies.isEmpty()) throw new IllegalStateException("준비된 응답이 없습니다.");
		return new ChatResponse(List.of(new Generation(new AssistantMessage(replies.poll()))));
	}
}
