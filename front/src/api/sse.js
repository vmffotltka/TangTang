import { API_BASE_URL, TOKEN_KEY } from "./http";

/**
 * POST 로 여는 SSE (상담 스트리밍). EventSource 는 GET 만 되므로 fetch 스트림을 직접 읽습니다.
 * 서버(SseEmitter)는 "data:" 바로 뒤에 내용을 붙여 보내므로 앞 공백을 지우지 않습니다 (토큰 사이 띄어쓰기 보존).
 */
export async function postStream(url, body, { onEvent, signal } = {}) {
  const token = localStorage.getItem(TOKEN_KEY);
  const res = await fetch(`${API_BASE_URL}${url}`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Accept: "text/event-stream",
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: JSON.stringify(body),
    signal,
  });
  if (res.status === 401) {
    localStorage.removeItem(TOKEN_KEY);
    window.dispatchEvent(new Event("court:unauthorized"));
  }
  if (!res.ok) {
    let message = `요청을 처리하지 못했습니다 (${res.status})`;
    try {
      message = (await res.json()).message || message;
    } catch {
      /* 본문 없음 */
    }
    throw new Error(message);
  }
  if (!res.body) throw new Error("답변 연결을 시작하지 못했습니다.");
  const reader = res.body.getReader();
  const decoder = new TextDecoder();
  let buffer = "";
  for (;;) {
    const { value, done } = await reader.read();
    if (done) break;
    buffer += decoder.decode(value, { stream: true });
    let sep;
    while ((sep = buffer.search(/\r?\n\r?\n/)) >= 0) {
      const raw = buffer.slice(0, sep);
      buffer = buffer.slice(sep).replace(/^\r?\n\r?\n/, "");
      let event = "message";
      const data = [];
      for (const line of raw.split(/\r?\n/)) {
        if (line.startsWith("event:")) event = line.slice(6).trim();
        else if (line.startsWith("data:")) data.push(line.slice(5));
      }
      if (data.length) onEvent?.(event, data.join("\n"));
    }
  }
}
