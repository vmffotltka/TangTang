/*
 * 여행지 월드컵: 시작 → 취향 질문(한 번에 하나) → 고른 취향 확인 → 대결 → 리포트(+ 여행 코스)
 * 대진과 순위는 서버가 관리하고, 완성된 리포트만 브라우저에 보관합니다.
 */
(() => {
  const REPORT_KEY = 'enjoytrip.worldcup.reports.v1';
  const heroImage = pageUrl('/assets/images/worldcup-journey.png');
  const $ = (id) => document.getElementById(id);
  const symbols = {
    mountain: '⛰️', sea: '🌊', cycling: '🚲', walking: '👟', public: '🚆', car: '🚙', nature: '🌿', city: '🏙️',
    experience: '🎨', sightseeing: '🔭', shopping: '🛍️', rest: '☕', indoor: '🏛️', outdoor: '☀️', quiet: '🍃', lively: '🎈',
    heritage: '🏯', modern: '🖼️', photo: '📷', learning: '📚', gentle: '🌱', adventure: '🧗', architecture: '🏘️', garden: '🌷'
  };
  const DAY_COLORS = ['#176958', '#d3784b', '#3b6fb6'];
  const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const wait = (ms) => new Promise((resolve) => setTimeout(resolve, reduceMotion ? 0 : ms));
  const roundName = (size) => (size === 2 ? '결승' : `${size}강`);

  let questions = [];
  const answers = {};
  let quizIndex = 0;
  let editingFromReview = false;
  let state = null;
  let current = null; // 페이지를 열었을 때 서버에 남아 있던 대진
  let busy = false;
  let report = null;
  let course = null;
  let lastRoundSize = 0;
  const SCREENS = ['intro', 'quiz', 'review', 'loading', 'match', 'report'];

  /* ── 공통 ─────────────────────────────────────────── */

  function replay(element, className) {
    element.classList.remove(className);
    void element.offsetWidth;
    element.classList.add(className);
  }

  function message(text = '') {
    $('wc-message').textContent = text;
    $('wc-message').hidden = !text;
    if (text) $('wc-message').focus({ preventScroll: true });
  }

  function show(name) {
    SCREENS.forEach((screen) => { $(`wc-${screen}`).hidden = screen !== name; });
    window.scrollTo({ top: 0, behavior: 'instant' });
  }

  function loading(title, text) {
    $('wc-loading-title').textContent = title;
    $('wc-loading-text').textContent = text;
    show('loading');
  }

  function openSheet(id) {
    $(id).hidden = false;
    $(id).querySelector('.wc-sheet-close')?.focus();
  }

  function closeSheets() {
    document.querySelectorAll('.wc-sheet').forEach((sheet) => { sheet.hidden = true; });
  }

  function reveal(container) {
    const items = container.querySelectorAll('.wc-reveal');
    if (reduceMotion || !('IntersectionObserver' in window)) {
      items.forEach((item) => item.classList.add('is-in'));
      return;
    }
    const observer = new IntersectionObserver((entries) => entries.forEach((entry) => {
      if (!entry.isIntersecting) return;
      entry.target.classList.add('is-in');
      observer.unobserve(entry.target);
    }), { threshold: 0.1, rootMargin: '0px 0px -40px 0px' });
    items.forEach((item) => observer.observe(item));
  }

  const validImage = (url) => (/^https?:\/\/[^\s]+$/.test(url || '') ? url : '');

  function photo(candidate, eager = false) {
    const image = validImage(candidate.image);
    return `<span class="wc-photo"><img src="${escapeHtml(image || heroImage)}" alt="${escapeHtml(image ? candidate.title : '여행 일러스트 · 등록된 사진 없음')}" loading="${eager ? 'eager' : 'lazy'}" data-attraction-photo />
      <span class="wc-photo-label" ${image ? 'hidden' : ''}>등록된 사진 없음</span></span>`;
  }

  function repairPhotos(container) {
    container.querySelectorAll('[data-attraction-photo]').forEach((img) => {
      const fallback = () => {
        img.onerror = null;
        img.src = heroImage;
        img.alt = '여행 일러스트 · 사진을 불러오지 못함';
        if (img.nextElementSibling) img.nextElementSibling.hidden = false;
      };
      img.onerror = fallback;
      if (img.complete && img.naturalWidth === 0) fallback();
    });
  }

  function tags(candidate, chosen) {
    const values = new Set((chosen || state?.preferences || report?.preferences || []).map((p) => p.value));
    const matched = candidate.evidence.filter((e) => values.has(e.value));
    return `<span class="wc-tags">${matched.slice(0, 4).map((e) => `<span class="wc-tag">${escapeHtml(e.label)}</span>`).join('') || '<span class="wc-tag is-new">새로운 취향</span>'}</span>`;
  }

  /** 소개 글 속 문장에서 근거가 된 표현을 강조합니다. */
  function highlight(quote, keyword) {
    const safe = escapeHtml(quote);
    if (!keyword) return safe;
    const key = escapeHtml(keyword);
    return safe.split(key).join(`<mark>${key}</mark>`);
  }

  /** "왜 내 취향과 맞을까?" - 관광지 소개 글에 실제로 나온 표현과 그 표현이 이어진 취향을 보여 줍니다. */
  function whyHtml(candidate, chosen) {
    const values = new Set(chosen.map((p) => p.value));
    const matched = candidate.evidence.filter((e) => values.has(e.value)).slice(0, 4);
    if (!matched.length) return '<p class="wc-why-empty">소개 글에서 고른 취향과 바로 이어지는 표현은 없었어요.</p>';
    return `<details class="wc-why"><summary><span>왜 내 취향과 맞을까?</span><small>${candidate.overview ? '소개 글' : '이름'}에서 찾은 근거 ${matched.length}개</small></summary>
      <ul>${matched.map((e) => `<li><span class="wc-tag">${escapeHtml(e.label)}</span><p>“${highlight(e.quote, e.keyword)}”</p></li>`).join('')}</ul>
      <p class="wc-why-foot">${candidate.overview ? '관광지 소개 글에 표시한 표현이 있어서 고른 취향과 연결했어요.' : '등록된 소개 글이 없어서 관광지 이름에 나온 표현으로 연결했어요.'} · ${escapeHtml(candidate.source)}</p></details>`;
  }

  /* ── 1. 시작 ──────────────────────────────────────── */

  function renderIntro() {
    show('intro');
    const resume = $('wc-resume');
    if (current && !current.winner) {
      resume.textContent = `이어서 하기 · ${roundName(current.roundSize)} ${current.completedMatches}/${current.size - 1}`;
      resume.hidden = false;
    } else if (current?.winner) {
      resume.textContent = '지난 대결 결과 보기';
      resume.hidden = false;
    } else {
      resume.hidden = true;
    }
  }

  /* ── 2. 취향 질문 ─────────────────────────────────── */

  function renderQuiz(direction = 'forward') {
    show('quiz');
    const q = questions[quizIndex];
    const answered = Object.keys(answers).length;
    $('wc-quiz-count').textContent = `${quizIndex + 1} / ${questions.length}`;
    $('wc-quiz-bar').setAttribute('aria-valuenow', String(answered));
    $('wc-quiz-bar').firstElementChild.style.width = `${(quizIndex / questions.length) * 100}%`;
    $('wc-quiz-back').innerHTML = `<span aria-hidden="true">←</span> ${quizIndex === 0 && !editingFromReview ? '처음으로' : editingFromReview ? '확인 화면으로' : '이전'}`;
    $('wc-quiz-card').className = `wc-quiz-card is-${direction}`;
    $('wc-quiz-card').innerHTML = `
      <span class="wc-eyebrow">QUESTION ${String(quizIndex + 1).padStart(2, '0')}</span>
      <h2 id="wc-quiz-title" class="wc-quiz-title" tabindex="-1">${escapeHtml(q.label)}</h2>
      <div class="wc-quiz-options">
        ${[q.left, q.right].map((option, i) => `${i ? '<span class="wc-or" aria-hidden="true">또는</span>' : ''}
          <button type="button" class="wc-option${answers[q.key] === option.value ? ' is-selected' : ''}" data-value="${escapeHtml(option.value)}" aria-pressed="${answers[q.key] === option.value}">
            <span class="wc-option-emoji" aria-hidden="true">${symbols[option.value] || '✦'}</span>
            <strong>${escapeHtml(option.label)}</strong><small>${escapeHtml(option.description)}</small>
          </button>`).join('')}
      </div>`;
    $('wc-quiz-title').focus({ preventScroll: true });
  }

  async function chooseOption(button) {
    if (busy) return;
    const q = questions[quizIndex];
    answers[q.key] = button.dataset.value;
    $('wc-quiz-card').querySelectorAll('.wc-option').forEach((b) => {
      b.classList.toggle('is-selected', b === button);
      b.classList.toggle('is-dimmed', b !== button);
      b.setAttribute('aria-pressed', String(b === button));
    });
    busy = true;
    await wait(320);
    busy = false;
    if (editingFromReview) {
      editingFromReview = false;
      renderReview();
    } else if (quizIndex < questions.length - 1) {
      quizIndex += 1;
      renderQuiz('forward');
    } else {
      renderReview();
    }
  }

  function quizBack() {
    if (editingFromReview) { editingFromReview = false; renderReview(); return; }
    if (quizIndex === 0) { renderIntro(); return; }
    quizIndex -= 1;
    renderQuiz('back');
  }

  /* ── 3. 고른 취향 확인 ────────────────────────────── */

  function renderReview() {
    show('review');
    $('wc-review-list').innerHTML = questions.map((q, i) => {
      const option = [q.left, q.right].find((o) => o.value === answers[q.key]);
      return `<button type="button" class="wc-review-item" data-edit="${i}" style="--i:${i}">
        <span class="wc-review-emoji" aria-hidden="true">${option ? symbols[option.value] || '✦' : '❔'}</span>
        <span class="wc-review-text"><small>${escapeHtml(q.label)}</small><strong>${escapeHtml(option ? option.label : '아직 안 골랐어요')}</strong></span>
        <span class="wc-review-edit">바꾸기</span></button>`;
    }).join('');
  }

  async function startTournament() {
    if (busy) return;
    const missing = questions.findIndex((q) => !answers[q.key]);
    if (missing >= 0) {
      quizIndex = missing;
      renderQuiz('forward');
      message(`'${questions[missing].label}'에서 하나를 골라 주세요.`);
      return;
    }
    const size = Number(document.querySelector('input[name="size"]:checked').value);
    busy = true;
    lastRoundSize = 0;
    message();
    loading(`${size}곳을 고르는 중이에요`, '고른 취향과 관광지 소개를 비교하고 있어요. 조금만 기다려 주세요.');
    try {
      const next = await apiFetch('/api/worldcup', { method: 'POST', body: { preferences: { ...answers }, sidoCode: $('wc-region').value, size } });
      history.replaceState(null, '', pageUrl('/worldcup'));
      current = next;
      renderMatch(next);
    } catch (error) {
      renderReview();
      message(error.message);
    } finally {
      busy = false;
    }
  }

  /* ── 5. 대결 ──────────────────────────────────────── */

  function renderRounds(bracket, currentSize) {
    $('wc-rounds').innerHTML = (bracket || []).map((round, i) => {
      const status = round.size === currentSize ? 'is-current' : round.size > currentSize ? 'is-done' : '';
      return `${i ? '<li class="wc-round-sep" aria-hidden="true">›</li>' : ''}<li class="wc-round ${status}"${status === 'is-current' ? ' aria-current="step"' : ''}>${status === 'is-done' ? '<span aria-hidden="true">✓</span>' : ''}${escapeHtml(round.label)}</li>`;
    }).join('');
  }

  /** 대진표: 라운드별 열에 경기를 쌓습니다. 칸마다 작은 사진과 이름, 승자는 강조, 아직 정해지지 않은 자리는 '미정'. */
  function bracketHtml(bracket) {
    if (!Array.isArray(bracket) || !bracket.length) return '<p class="wc-note">대진표 정보가 없어요.</p>';
    const slot = (entry, winnerId) => {
      if (!entry) return '<span class="wc-slot is-empty"><span class="wc-slot-thumb" aria-hidden="true"></span><span class="wc-slot-name">미정</span></span>';
      const result = winnerId ? (winnerId === entry.contentId ? ' is-win' : ' is-lose') : '';
      return `<span class="wc-slot${result}" title="${escapeHtml(entry.title)}"><img class="wc-slot-thumb" src="${escapeHtml(validImage(entry.image) || heroImage)}" alt="" loading="lazy" /><span class="wc-slot-name">${escapeHtml(entry.title)}</span></span>`;
    };
    const final = bracket[bracket.length - 1].matches[0];
    const champion = final?.winnerId ? [final.left, final.right].find((e) => e?.contentId === final.winnerId) : null;
    return `<div class="wc-bracket" style="--cols:${bracket.length + 1}">${bracket.map((round) => `
        <div class="wc-bracket-round"><h3>${escapeHtml(round.label)}</h3><div class="wc-bracket-games">
          ${round.matches.map((m) => `<div class="wc-bracket-game${m.current ? ' is-current' : ''}">${slot(m.left, m.winnerId)}${slot(m.right, m.winnerId)}</div>`).join('')}
        </div></div>`).join('')}
        <div class="wc-bracket-round wc-bracket-champion"><h3>우승</h3><div class="wc-bracket-games"><div class="wc-bracket-game">
          ${champion ? slot(champion, champion.contentId).replace('wc-slot-name">', 'wc-slot-name">🏆 ') : '<span class="wc-slot is-empty"><span class="wc-slot-thumb" aria-hidden="true"></span><span class="wc-slot-name">?</span></span>'}
        </div></div></div>
      </div>`;
  }

  function renderMatch(next, direction = 'forward') {
    state = next;
    if (state.winner) return finish();
    show('match');
    $('wc-round-title').textContent = state.roundSize === 2 ? '마지막이에요. 어디가 더 가고 싶어요?' : '어디가 더 가고 싶어요?';
    $('wc-round-badge').textContent = state.roundSize === 2 ? '결승' : `${roundName(state.roundSize)} · ${state.matchNumber} / ${state.roundSize / 2}경기`;
    $('wc-progress').setAttribute('aria-valuemax', String(state.size - 1));
    $('wc-progress').setAttribute('aria-valuenow', String(state.completedMatches));
    $('wc-progress').firstElementChild.style.width = `${(state.completedMatches / (state.size - 1)) * 100}%`;
    $('wc-progress-text').textContent = `${state.completedMatches} / ${state.size - 1}`;
    $('wc-selection-notice').textContent = state.notice;
    $('wc-refresh').hidden = true;
    $('wc-undo').disabled = state.completedMatches === 0;
    renderRounds(state.bracket, state.roundSize);
    if (!$('wc-bracket-panel').hidden) $('wc-bracket').innerHTML = bracketHtml(state.bracket);
    if (lastRoundSize !== state.roundSize) {
      if (lastRoundSize) {
        replay($('wc-round-badge'), 'is-new');
        replay($('wc-rounds'), 'is-new');
      }
      lastRoundSize = state.roundSize;
    }
    $('wc-contenders').classList.toggle('is-back', direction === 'back');
    replay($('wc-contenders'), 'is-fresh');
    $('wc-contenders').innerHTML = [state.left, state.right].map((candidate, i) => `
      <button type="button" class="wc-contender" data-choice="${escapeHtml(candidate.contentId)}" aria-label="${escapeHtml(candidate.title)} 선택 (${i ? '→' : '←'} 키)">
        ${photo(candidate, true)}<span class="wc-contender-body">
          <span class="wc-eyebrow">${escapeHtml(candidate.contentType)}</span><strong class="wc-contender-title">${escapeHtml(candidate.title)}</strong>
          <span class="wc-address">${escapeHtml(candidate.addr || '주소 정보 없음')}</span>${tags(candidate)}
          <span class="wc-evidence-preview">${escapeHtml(candidate.overview || '등록된 소개가 없어요.')}</span>
          <span class="wc-pick-label">여기 갈래요 <span aria-hidden="true">→</span></span>
        </span></button>`).join('');
    repairPhotos($('wc-contenders'));
    $('wc-round-title').focus({ preventScroll: true });
  }

  async function vote(choice) {
    if (!choice || busy) return;
    busy = true;
    message();
    const buttons = $('wc-contenders').querySelectorAll('button');
    buttons.forEach((button) => {
      button.disabled = true;
      button.classList.add(button === choice ? 'is-picked' : 'is-dropped');
    });
    try {
      const [next] = await Promise.all([
        apiFetch('/api/worldcup/votes', { method: 'POST', body: { id: state.id, matchIndex: state.completedMatches, winnerId: choice.dataset.choice } }),
        wait(520),
      ]);
      current = next;
      renderMatch(next);
    } catch (error) {
      buttons.forEach((button) => { button.classList.remove('is-picked', 'is-dropped'); button.disabled = false; });
      message(error.message);
      $('wc-refresh').hidden = false;
    } finally {
      busy = false;
    }
  }

  async function undo() {
    if (busy || !state || state.completedMatches === 0) return;
    busy = true;
    message();
    try {
      const previous = await apiFetch('/api/worldcup/undo', { method: 'POST', body: { id: state.id } });
      current = previous;
      renderMatch(previous, 'back');
    } catch (error) {
      message(error.message);
    } finally {
      busy = false;
    }
  }

  /* ── 6. 리포트 ────────────────────────────────────── */

  function candidateCard(candidate, label) {
    return `<article class="wc-saved-card">${photo(candidate)}<div class="wc-saved-body"><span class="wc-rank">${escapeHtml(label)}</span>
      <h3>${escapeHtml(candidate.title)}</h3><span class="wc-address">${escapeHtml(candidate.addr || candidate.contentType)}</span>
      ${tags(candidate, report.preferences)}${whyHtml(candidate, report.preferences)}</div></article>`;
  }

  function reports() {
    const stored = AppStorage.get(REPORT_KEY, []);
    if (!Array.isArray(stored)) return [];
    return stored.filter((r) => r && typeof r.id === 'string' && [16, 32].includes(r.size) && r.winner && Array.isArray(r.standings) && r.standings.length === r.size && Array.isArray(r.preferences) && Array.isArray(r.matches) && Array.isArray(r.traits) && Array.isArray(r.alternatives)).slice(0, 5);
  }

  function saveReport(value) {
    try {
      AppStorage.set(REPORT_KEY, [value, ...reports().filter((r) => r.id !== value.id)].slice(0, 5));
    } catch {
      message('리포트는 만들었지만 브라우저에 저장하지 못했어요. 이 화면에서 확인해 주세요.');
    }
  }

  function dateLabel(value) {
    const date = new Date(value);
    return Number.isNaN(date.getTime()) ? '' : date.toLocaleDateString('ko-KR');
  }

  function renderReport(value) {
    report = value;
    course = null;
    show('report');
    const top = report.standings.filter((s) => s.rank > 1 && s.rank <= 3);
    const transport = report.preferences.find((p) => p.key === 'transport')?.value === 'public' ? 'public' : 'car';
    $('wc-report').innerHTML = `
      <div class="wc-report-hero">
        <article class="wc-winner">${photo(report.winner, true)}
          <div class="wc-winner-copy">
            <span class="wc-eyebrow">🏆 최종 우승 · ${report.size}강</span>
            <h1 id="wc-report-title" tabindex="-1">${escapeHtml(report.winner.title)}</h1>
            <span class="wc-address">${escapeHtml(report.winner.addr)}</span>
            ${tags(report.winner, report.preferences)}
            ${whyHtml(report.winner, report.preferences)}
          </div>
        </article>
        <section class="wc-insight">
          <span class="wc-eyebrow">${report.aiUsed ? 'AI가 본 내 취향' : '고른 기록으로 본 내 취향'} · ${dateLabel(report.createdAt)}</span>
          <h2>${escapeHtml(report.headline)}</h2>
          <p>${escapeHtml(report.summary)}</p>
          <div class="wc-hero-actions">
            <a class="wc-primary" href="#wc-course">여행 코스 짜기 <span aria-hidden="true">↓</span></a>
            <button type="button" class="wc-secondary" data-open-bracket>대진표 보기</button>
          </div>
        </section>
      </div>

      <section id="wc-course" class="wc-report-section wc-course wc-reveal">
        <div class="wc-course-head">
          <div><span class="wc-eyebrow">TRIP COURSE</span><h2>이 여행지들로 코스를 짜 볼까요?</h2>
            <p>우승한 곳에서 출발해 상위 여행지와 근처 관광지를 가까운 순서로 이어 드려요.</p></div>
          <div class="wc-course-controls">
            <div class="wc-segment" role="radiogroup" aria-label="여행 기간">
              ${[[1, '당일치기'], [2, '1박 2일'], [3, '2박 3일']].map(([d, label]) => `<label><input type="radio" name="course-days" value="${d}" ${d === 1 ? 'checked' : ''} /><span><strong>${label}</strong></span></label>`).join('')}
            </div>
            <div class="wc-segment" role="radiogroup" aria-label="이동 수단">
              ${[['car', '🚙 자동차'], ['public', '🚆 대중교통']].map(([v, label]) => `<label><input type="radio" name="course-transport" value="${v}" ${v === transport ? 'checked' : ''} /><span><strong>${label}</strong></span></label>`).join('')}
            </div>
            <button type="button" class="wc-primary" id="wc-course-make">코스 만들기</button>
          </div>
        </div>
        <div id="wc-course-result" class="wc-course-result" aria-live="polite"></div>
      </section>

      <section class="wc-report-section wc-reveal"><h2>처음 고른 취향과 실제로 고른 곳</h2><p>처음에 고른 취향과, 실제로 고른 여행지 소개에 나온 표현을 비교했어요.</p>
        <div class="wc-declared">${report.preferences.map((p, i) => `<span class="wc-tag" style="--i:${i}">${escapeHtml(p.choice)}</span>`).join('')}</div>
        <div class="wc-traits">${report.traits.map((t, i) => {
          const total = t.leftVotes + t.rightVotes;
          return `<article class="wc-trait" style="--i:${i}"><h3>${escapeHtml(t.label)} <span class="text-secondary">· ${escapeHtml(t.declared)}</span></h3>
            <div class="wc-trait-labels"><span>${escapeHtml(t.left)} ${t.leftVotes}회</span><span>${escapeHtml(t.right)} ${t.rightVotes}회</span></div>
            <div class="wc-trait-bar" aria-hidden="true"><span style="width:${total ? t.leftVotes / total * 100 : 0}%"></span><span style="width:${total ? t.rightVotes / total * 100 : 0}%"></span></div><p>${escapeHtml(t.explanation)}</p></article>`;
        }).join('')}</div>
        <p class="wc-note">횟수는 고른 여행지 소개에 해당 표현이 나온 경기 수예요. 같은 곳을 여러 번 고르면 그만큼 더 세고, 한 곳에 양쪽 표현이 다 있을 수도 있어요. 성격 검사 점수는 아니에요.</p></section>

      <section class="wc-report-section wc-reveal"><h2>아깝게 떨어진 곳</h2><p>다음 여행 후보로 괜찮은 곳들이에요. 3·4위전은 없어서 둘 다 공동 3위예요.</p>
        <div class="wc-candidate-grid">${top.map((s) => candidateCard(s.candidate, `${s.rank === 2 ? '준우승' : '공동 3위'} · ${s.wins}번 이김`)).join('')}</div></section>
      ${report.alternatives.length ? `<section class="wc-report-section wc-reveal"><h2>이런 곳도 있어요</h2><p>이번 대진에는 없었지만 처음 고른 취향과 잘 맞는 곳이에요.</p><div class="wc-candidate-grid">${report.alternatives.map((c) => candidateCard(c, '추천 후보')).join('')}</div></section>` : ''}

      <section class="wc-report-section wc-reveal">
        <details class="wc-records"><summary>대진표 펼치기 <small>${report.size}곳 · 라운드별 선택</small></summary><div class="wc-bracket-wrap is-report">${bracketHtml(report.bracket)}</div></details>
        <details class="wc-records"><summary>대진에 나온 ${report.size}곳 모두 보기</summary><div class="wc-candidate-grid">${report.standings.map((s) => candidateCard(s.candidate, `${s.rank === 1 ? '우승' : s.rank === 2 ? '준우승' : `공동 ${s.rank}위`} · ${s.wins}번 이김`)).join('')}</div></details>
      </section>
      <p class="wc-note wc-reveal">${escapeHtml(report.notice)}<br />소개 글을 바탕으로 한 해석이에요. 운영 시간·요금·교통편은 방문 전에 꼭 확인하세요.</p>
      <div class="wc-report-footer wc-reveal"><button type="button" class="wc-primary" id="wc-again">취향 바꿔서 다시 하기 <span aria-hidden="true">→</span></button><p class="wc-note">리포트는 이 브라우저의 ‘지난 리포트’에 저장돼요.</p></div>`;
    repairPhotos($('wc-report'));
    reveal($('wc-report'));
    history.replaceState(null, '', pageUrl(`/worldcup/report?id=${encodeURIComponent(report.id)}`));
    $('wc-report-title').focus({ preventScroll: true });
  }

  /* ── 여행 코스 ─────────────────────────────────────── */

  function courseIds() {
    const ids = [...report.standings.map((s) => s.candidate.contentId), ...report.alternatives.map((c) => c.contentId)];
    return [...new Set(ids)].slice(0, 16);
  }

  const km = (meters) => (meters >= 1000 ? `${(meters / 1000).toFixed(1)}km` : `${meters}m`);

  /** 지도 타일 없이 좌표만으로 그린 동선 미리보기 (일차별 색) */
  function routeSvg(plan) {
    const stops = plan.flatMap((d) => d.stops);
    const lats = stops.map((s) => s.lat), lngs = stops.map((s) => s.lng);
    const midLat = (Math.min(...lats) + Math.max(...lats)) / 2;
    const xs = lngs.map((lng) => lng * Math.cos((midLat * Math.PI) / 180));
    const minX = Math.min(...xs), maxX = Math.max(...xs), minY = Math.min(...lats), maxY = Math.max(...lats);
    const W = 320, H = 240, pad = 26;
    const scale = Math.min((W - pad * 2) / Math.max(maxX - minX, 1e-4), (H - pad * 2) / Math.max(maxY - minY, 1e-4));
    const point = (s) => {
      const x = pad + (s.lng * Math.cos((midLat * Math.PI) / 180) - minX) * scale + ((W - pad * 2) - (maxX - minX) * scale) / 2;
      const y = pad + (maxY - s.lat) * scale + ((H - pad * 2) - (maxY - minY) * scale) / 2;
      return [x.toFixed(1), y.toFixed(1)];
    };
    let n = 0;
    const lines = plan.map((d) => `<polyline points="${d.stops.map((s) => point(s).join(',')).join(' ')}" fill="none" stroke="${DAY_COLORS[(d.day - 1) % 3]}" stroke-width="2.5" stroke-dasharray="${d.stops.length > 1 ? '0' : '0'}" stroke-linecap="round" stroke-linejoin="round" class="wc-route-line" />`).join('');
    const dots = plan.map((d) => d.stops.map((s) => {
      const [x, y] = point(s);
      n += 1;
      return `<g class="wc-route-dot"><circle cx="${x}" cy="${y}" r="11" fill="${DAY_COLORS[(d.day - 1) % 3]}" /><text x="${x}" y="${y}" dy="4" text-anchor="middle">${n}</text></g>`;
    }).join('')).join('');
    return `<svg viewBox="0 0 ${W} ${H}" role="img" aria-label="동선 미리보기: 번호 순서대로 이동">${lines}${dots}</svg>`;
  }

  function renderCourse(result) {
    course = result;
    let n = 0;
    const startDate = toDateString(new Date(Date.now() + 86400000));
    const period = result.days === 1 ? '당일치기' : `${result.days - 1}박 ${result.days}일`;
    const stopCount = result.plan.reduce((sum, day) => sum + day.stops.length, 0);
    $('wc-course-result').innerHTML = `
      <div class="wc-course-done" role="status">
        <span class="wc-course-done-icon" aria-hidden="true">✓</span>
        <div class="wc-course-done-text">
          <strong>${period} 코스를 만들었어요</strong>
          <small>${stopCount}곳${result.totalDistance ? ` · 이동 약 ${km(result.totalDistance)}` : ''} · ${result.transport === 'public' ? '대중교통' : '자동차'} 기준</small>
        </div>
        <button type="button" class="wc-primary" data-scroll-save>나의 여행계획에 저장 <span aria-hidden="true">↓</span></button>
      </div>
      <div class="wc-course-grid">
        <div class="wc-course-days">${result.plan.map((day) => `
          <article class="wc-course-day" style="--day:${DAY_COLORS[(day.day - 1) % 3]}">
            <header><span class="wc-day-badge">${day.day}일차</span><h3>${escapeHtml(day.title)}</h3>
              <small>${day.stops.length}곳${day.distance ? ` · 이동 약 ${km(day.distance)} · ${day.moveMinutes}분` : ''}</small></header>
            ${day.note ? `<p class="wc-day-note">${escapeHtml(day.note)}</p>` : ''}
            <ol class="wc-stops">${day.stops.map((s) => {
              n += 1;
              return `${s.legDistance != null ? `<li class="wc-leg" aria-hidden="true">${result.transport === 'public' ? '🚆' : '🚙'} 약 ${km(s.legDistance)} · ${s.legMinutes}분</li>` : ''}
                <li class="wc-stop"><span class="wc-stop-num">${n}</span>${photo(s)}
                  <span class="wc-stop-text"><strong>${escapeHtml(s.title)}</strong><small>${escapeHtml(s.addr)}</small>
                  <span class="wc-stop-from">${s.fromTournament ? '대진에서 고른 곳' : '근처 추천'}</span></span></li>`;
            }).join('')}</ol>
          </article>`).join('')}
        </div>
        <aside class="wc-course-side">
          <div class="wc-course-map">${routeSvg(result.plan)}<p>동선 미리보기 · 번호 순서대로 이동</p></div>
          <div class="wc-course-save" id="wc-course-save-box">
            <strong class="wc-course-save-title">이 코스를 저장할까요?</strong>
            <label for="wc-course-start">출발일</label>
            <input type="date" id="wc-course-start" class="form-control" value="${startDate}" min="${toDateString()}" />
            <button type="button" class="wc-primary" id="wc-course-save">나의 여행계획에 저장</button>
            <p id="wc-course-saved" class="wc-course-save-msg" hidden></p>
          </div>
        </aside>
      </div>
      <p class="wc-note">${escapeHtml(result.notice)}${result.aiUsed ? ' 일차 제목은 AI가 장소 소개를 보고 붙였어요.' : ''}</p>`;
    repairPhotos($('wc-course-result'));
    // 만든 코스가 바로 눈에 띄도록 결과 위치로 이동합니다. (상단 메뉴 높이만큼 띄워서 배너가 가려지지 않게)
    // 등장 애니메이션(transform)의 영향을 받지 않도록 문서 기준 위치(offsetTop)로 계산합니다.
    $('wc-course').classList.add('is-in');
    requestAnimationFrame(() => {
      const header = document.getElementById('header')?.offsetHeight ?? 64;
      let top = 0;
      for (let el = $('wc-course-result'); el; el = el.offsetParent) top += el.offsetTop;
      window.scrollTo({ top: top - header - 16, behavior: reduceMotion ? 'auto' : 'smooth' });
    });
  }

  async function makeCourse() {
    if (busy || !report) return;
    const button = $('wc-course-make');
    busy = true;
    button.disabled = true;
    button.textContent = '코스 짜는 중…';
    $('wc-course-result').innerHTML = '<div class="wc-course-loading"><div class="wc-route"><span class="wc-route-train" aria-hidden="true">🚙</span></div><p>가까운 순서로 동선을 잇고 있어요.</p></div>';
    try {
      const days = Number(document.querySelector('input[name="course-days"]:checked').value);
      const transport = document.querySelector('input[name="course-transport"]:checked').value;
      renderCourse(await apiFetch('/api/worldcup/course', { method: 'POST', body: { contentIds: courseIds(), days, transport } }));
    } catch (error) {
      $('wc-course-result').innerHTML = `<p class="wc-message">${escapeHtml(error.message)}</p>`;
    } finally {
      busy = false;
      button.disabled = false;
      button.textContent = course ? '다시 만들기' : '코스 만들기';
    }
  }

  async function saveCourse() {
    if (!course || busy) return;
    const start = $('wc-course-start').value;
    const saved = $('wc-course-saved');
    if (!start) { saved.hidden = false; saved.textContent = '출발일을 골라 주세요.'; return; }
    const end = new Date(`${start}T00:00:00`);
    end.setDate(end.getDate() + course.days - 1);
    const title = `${report.winner.title} 여행`.slice(0, 50);
    const memo = [course.notice, ...course.plan.map((d) => `${d.day}일차: ${d.title}${d.note ? ` - ${d.note}` : ''}`)].join('\n').slice(0, 1000);
    const places = course.plan.flatMap((d) => d.stops.map((s) => ({ contentId: s.contentId, day: d.day })));
    busy = true;
    $('wc-course-save').disabled = true;
    try {
      const result = await apiFetch('/api/plans', { method: 'POST', body: { title, startDate: start, endDate: toDateString(end), budget: 0, memo, places } });
      const planId = result?.plan?.id;
      // 저장 칸을 완료 상태로 바꾸고, 여행계획의 저장 목록에서 방금 저장한 계획을 바로 보이게 연결합니다.
      $('wc-course-save-box').classList.add('is-saved');
      $('wc-course-save-box').innerHTML = `
        <span class="wc-course-saved-icon" aria-hidden="true">✓</span>
        <strong class="wc-course-save-title">나의 여행계획에 저장했어요</strong>
        <p class="wc-course-save-msg">“${escapeHtml(title)}” · ${start} 출발 · ${places.length}곳</p>
        <a class="wc-primary" href="${pageUrl(`/plan?saved=${encodeURIComponent(planId ?? '')}`)}">저장 목록에서 보기 <span aria-hidden="true">→</span></a>`;
      document.querySelector('[data-scroll-save]')?.replaceWith(Object.assign(document.createElement('span'), { className: 'wc-course-done-saved', textContent: '저장 완료' }));
      return;
    } catch (error) {
      saved.hidden = false;
      if (error.status === 401) {
        saved.innerHTML = '로그인하면 저장할 수 있어요. <button type="button" class="wc-text-button" data-bs-toggle="modal" data-bs-target="#loginModal">로그인하기</button>';
      } else {
        saved.textContent = error.message;
      }
    } finally {
      busy = false;
      if ($('wc-course-save')) $('wc-course-save').disabled = false;
    }
  }

  /* ── 지난 리포트 ───────────────────────────────────── */

  function renderHistory() {
    const saved = reports();
    $('wc-history-list').innerHTML = saved.length ? saved.map((r) => `<div class="wc-history-row"><button type="button" data-report="${escapeHtml(r.id)}"><strong>${escapeHtml(r.winner.title)}</strong><small>${dateLabel(r.createdAt)} · ${r.size}강 · ${escapeHtml(r.headline)}</small></button><button type="button" class="wc-text-button" data-delete="${escapeHtml(r.id)}" aria-label="${escapeHtml(r.winner.title)} 리포트 삭제">삭제</button></div>`).join('') : '<p class="mb-0">아직 완성한 리포트가 없어요.</p>';
  }

  async function finish() {
    busy = true;
    loading('결과를 정리하고 있어요', '우승한 곳과 고른 기록으로 취향 리포트를 만들고 있어요.');
    try {
      const result = await apiFetch('/api/worldcup/report', { method: 'POST', params: { id: state.id } });
      saveReport(result);
      renderReport(result);
    } catch (error) {
      show('match');
      $('wc-round-badge').textContent = '경기 끝';
      $('wc-round-title').textContent = '우승한 곳이 정해졌어요';
      $('wc-contenders').replaceChildren();
      $('wc-refresh').hidden = false;
      $('wc-refresh').textContent = '리포트 다시 불러오기';
      message(error.message);
    } finally {
      busy = false;
    }
  }

  async function refreshCurrent() {
    if (busy) return;
    try {
      const latest = await apiFetch('/api/worldcup/current');
      if (latest) {
        message();
        current = latest;
        renderMatch(latest);
      } else {
        renderIntro();
        message('진행 중인 월드컵이 만료됐어요. 새로 시작해 주세요.');
      }
    } catch (error) {
      message(error.message);
    }
  }

  /* ── 이벤트 ───────────────────────────────────────── */

  $('wc-begin').addEventListener('click', () => {
    if (!questions.length) return;
    message();
    quizIndex = 0;
    editingFromReview = false;
    renderQuiz('forward');
  });
  $('wc-resume').addEventListener('click', () => { if (current) { message(); renderMatch(current); } });
  $('wc-quiz-card').addEventListener('click', (event) => {
    const option = event.target.closest('.wc-option');
    if (option) chooseOption(option);
  });
  $('wc-quiz-back').addEventListener('click', quizBack);
  $('wc-review-back').addEventListener('click', () => { quizIndex = questions.length - 1; renderQuiz('back'); });
  $('wc-review-list').addEventListener('click', (event) => {
    const item = event.target.closest('[data-edit]');
    if (!item) return;
    quizIndex = Number(item.dataset.edit);
    editingFromReview = true;
    renderQuiz('forward');
  });
  $('wc-restart-quiz').addEventListener('click', () => {
    Object.keys(answers).forEach((key) => delete answers[key]);
    quizIndex = 0;
    editingFromReview = false;
    renderQuiz('back');
  });
  $('wc-start').addEventListener('click', startTournament);
  $('wc-contenders').addEventListener('click', (event) => vote(event.target.closest('[data-choice]')));
  $('wc-undo').addEventListener('click', undo);
  $('wc-refresh').addEventListener('click', refreshCurrent);
  $('wc-bracket-toggle').addEventListener('click', () => {
    $('wc-bracket').innerHTML = bracketHtml(state?.bracket);
    openSheet('wc-bracket-panel');
  });
  $('wc-history-toggle').addEventListener('click', () => { renderHistory(); openSheet('wc-history'); });
  document.querySelectorAll('.wc-sheet').forEach((sheet) => sheet.addEventListener('click', (event) => {
    if (event.target.closest('[data-close]')) closeSheets();
  }));
  $('wc-history-list').addEventListener('click', (event) => {
    if (busy) return;
    const open = event.target.closest('[data-report]');
    const remove = event.target.closest('[data-delete]');
    if (open) {
      const saved = reports().find((r) => r.id === open.dataset.report);
      if (saved) { message(); closeSheets(); renderReport(saved); }
    }
    if (remove) {
      try { AppStorage.set(REPORT_KEY, reports().filter((r) => r.id !== remove.dataset.delete)); renderHistory(); }
      catch { message('브라우저 저장 공간에 접근하지 못했어요.'); }
    }
  });
  $('wc-report').addEventListener('click', (event) => {
    if (event.target.closest('#wc-again')) {
      message();
      history.replaceState(null, '', pageUrl('/worldcup'));
      if (Object.keys(answers).length === questions.length) renderReview();
      else renderIntro();
      return;
    }
    if (event.target.closest('[data-open-bracket]')) {
      $('wc-bracket').innerHTML = bracketHtml(report?.bracket);
      openSheet('wc-bracket-panel');
      return;
    }
    if (event.target.closest('[data-scroll-save]')) {
      $('wc-course-save-box')?.scrollIntoView({ behavior: reduceMotion ? 'auto' : 'smooth', block: 'center' });
      $('wc-course-start')?.focus({ preventScroll: true });
    }
    if (event.target.closest('#wc-course-make')) makeCourse();
    if (event.target.closest('#wc-course-save')) saveCourse();
    const anchor = event.target.closest('a[href="#wc-course"]');
    if (anchor) {
      event.preventDefault();
      $('wc-course').scrollIntoView({ behavior: reduceMotion ? 'auto' : 'smooth', block: 'start' });
    }
  });
  document.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') { closeSheets(); return; }
    if (event.altKey || event.ctrlKey || event.metaKey || /^(INPUT|SELECT|TEXTAREA)$/.test(document.activeElement?.tagName || '')) return;
    if (!['ArrowLeft', 'ArrowRight'].includes(event.key) || !$('wc-bracket-panel').hidden || !$('wc-history').hidden) return;
    const index = event.key === 'ArrowLeft' ? 0 : 1;
    if (!$('wc-quiz').hidden) {
      const option = $('wc-quiz-card').querySelectorAll('.wc-option')[index];
      if (option) { event.preventDefault(); chooseOption(option); }
    } else if (!$('wc-match').hidden) {
      const contender = $('wc-contenders').querySelectorAll('.wc-contender')[index];
      if (contender) { event.preventDefault(); vote(contender); }
    }
  });

  async function init() {
    // 패널은 본문 밖(body 바로 아래)에 두어야 상단 메뉴(sticky)보다 위에 뜹니다.
    document.querySelectorAll('.wc-sheet').forEach((sheet) => document.body.appendChild(sheet));
    const params = new URLSearchParams(location.search);
    const requestedId = params.get('id');
    // 메인의 '시작하기'(?start=1)로 들어오면 시작 화면을 건너뛰고 첫 질문부터 보여 줍니다.
    const startNow = params.has('start') && !requestedId;
    if (startNow) $('wc-intro').hidden = true;
    const saved = reports().find((r) => r.id === requestedId);
    if (saved) renderReport(saved);
    try {
      const [options, regions, latest] = await Promise.all([apiFetch('/api/worldcup/options'), getSidoList().catch(() => []), apiFetch('/api/worldcup/current')]);
      questions = options;
      current = latest;
      regions.forEach((region) => $('wc-region').add(new Option(region.name, region.code)));
      if (saved) return;
      if (startNow) {
        history.replaceState(null, '', pageUrl('/worldcup'));
        quizIndex = 0;
        renderQuiz('forward');
        return;
      }
      // 메뉴로 들어오면 항상 시작 화면부터. 진행 중인 대진은 '이어서 하기'로 고를 수 있게 합니다.
      renderIntro();
      if (requestedId) message('이 리포트를 이 브라우저에서 찾을 수 없어요. 지난 리포트에서 확인하거나 새로 시작해 주세요.');
    } catch (error) {
      renderIntro();
      message(error.message + ' 페이지를 새로고침해 다시 시도해 주세요.');
    }
  }
  init();
})();
