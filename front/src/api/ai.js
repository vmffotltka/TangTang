import http, { API_ROOT } from './http'

/**
 * 관광지 AI 안내 (Spring AI, Planner 방식)
 * 스트리밍(SSE): plan → delta… → done 순서로 오고, 실패하면 error.
 * 스트리밍을 쓸 수 없는 환경이면 일반 요청(/planned)으로 대신 받음.
 */
async function stream(body, { onPlan, onDelta }) {
  let response
  try {
    response = await fetch(`${API_ROOT}/api/ai/trips/planned/stream`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Accept: 'text/event-stream' },
      body: JSON.stringify(body),
    })
  } catch {
    throw new Error('서버에 연결하지 못했습니다. 잠시 후 다시 시도해주세요.')
  }
  if (!response.ok || !response.body || typeof TextDecoder === 'undefined') {
    throw Object.assign(new Error('stream unsupported'), { unsupported: true })
  }

  const reader = response.body.getReader()
  const decoder = new TextDecoder()
  let buffer = ''
  for (;;) {
    const { value, done } = await reader.read()
    if (done) break
    buffer += decoder.decode(value, { stream: true })
    let boundary
    while ((boundary = buffer.search(/\r?\n\r?\n/)) >= 0) {
      const frame = buffer.slice(0, boundary)
      buffer = buffer.slice(boundary).replace(/^\r?\n\r?\n/, '')
      let event = 'message'
      const data = []
      frame.split(/\r?\n/).forEach((line) => {
        if (line.startsWith('event:')) event = line.slice(6).trim()
        else if (line.startsWith('data:')) data.push(line.slice(5).replace(/^ /, ''))
      })
      if (!data.length) continue
      const payload = JSON.parse(data.join('\n'))
      if (event === 'plan') onPlan(payload)
      else if (event === 'delta') onDelta(payload.text)
      else if (event === 'done') return payload
      else if (event === 'error') throw new Error(payload.message || 'AI 안내를 받지 못했습니다.')
    }
  }
  throw new Error('AI 응답이 중간에 끊겼어요. 다시 시도해주세요.')
}

/** { contentId, question } → 최종 응답 { answer, plan, resource } (중간 과정은 onPlan · onDelta 로) */
export async function askAiGuide(body, handlers) {
  try {
    return await stream(body, handlers)
  } catch (e) {
    if (!e.unsupported) throw e
    const { data } = await http.post('/api/ai/trips/planned', body)
    handlers.onPlan(data)
    return data
  }
}

/** 서버가 붙인 마지막 '출처:' 줄을 본문과 분리 → [본문, 출처] */
export function splitAiSource(answer) {
  const match = /\n*출처:\s*([^\n]+)\s*$/.exec(answer || '')
  return match ? [answer.slice(0, match.index).trim(), match[1].trim()] : [(answer || '').trim(), '']
}
