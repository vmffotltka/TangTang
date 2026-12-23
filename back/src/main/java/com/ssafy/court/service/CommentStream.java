package com.ssafy.court.service;

import java.util.Map;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionalEventListener;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.CommentDao;
import com.ssafy.court.domain.TrialCase;

import jakarta.annotation.PreDestroy;

/** 라이브 투표와 같은 전송 방식을 쓰되, 공개 댓글과 투표 상태의 구독자는 분리합니다. */
@Component
public class CommentStream {
	public record Changed(long caseId) {}

	private final LiveHub hub;
	private final TrialRecordService records;

	public CommentStream(TrialRecordService records, CommentDao comments, @Value("${court.live.tick-ms:300}") long tickMs,
			@Value("${court.live.max-listeners:2000}") int maxListeners) {
		this.records = records;
		hub = new LiveHub(tickMs, maxListeners);
		hub.source(key -> {
			long id = Long.parseLong(key);
			requirePublic(id);
			return Map.of("comments", comments.findByTarget("CASE", id));
		});
		hub.keepAlive();
	}

	private void requirePublic(long id) {
		TrialCase trial = records.requireAccess(id, null);
		if (trial.isFinished()) throw ApiException.notFound("진행 중인 공개 재판");
	}

	public SseEmitter subscribe(long id) {
		requirePublic(id);
		return hub.subscribeShared(Long.toString(id));
	}

	@TransactionalEventListener(fallbackExecution = true)
	public void changed(Changed event) {
		hub.touch(Long.toString(event.caseId()));
	}

	@PreDestroy
	void stop() {
		hub.stop();
	}
}
