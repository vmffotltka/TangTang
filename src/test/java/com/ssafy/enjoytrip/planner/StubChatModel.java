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

import reactor.core.publisher.Flux;

/** 실제 ChatClient 뒤에 두는 테스트용 모델 - 정해진 답을 차례로 돌려주고 받은 Prompt를 기록합니다. */
public class StubChatModel implements ChatModel {

	private final Deque<String> replies = new ArrayDeque<>();
	public final List<Prompt> prompts = new ArrayList<>();

	public StubChatModel(String... replies) {
		this.replies.addAll(List.of(replies));
	}

	@Override
	public ChatResponse call(Prompt prompt) {
		return response(next(prompt));
	}

	/** 스트리밍: 준비된 답을 네 글자씩 나눠 보냅니다. */
	@Override
	public Flux<ChatResponse> stream(Prompt prompt) {
		String reply = next(prompt);
		List<ChatResponse> chunks = new ArrayList<>();
		for (int i = 0; i < reply.length(); i += 4) chunks.add(response(reply.substring(i, Math.min(reply.length(), i + 4))));
		return Flux.fromIterable(chunks);
	}

	private String next(Prompt prompt) {
		prompts.add(prompt);
		if (replies.isEmpty()) throw new IllegalStateException("준비된 응답이 없습니다.");
		return replies.poll();
	}

	private static ChatResponse response(String text) {
		return new ChatResponse(List.of(new Generation(new AssistantMessage(text))));
	}
}
