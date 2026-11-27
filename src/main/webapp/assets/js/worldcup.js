/* 취향 → 서버가 관리하는 대진 → 근거가 남는 리포트. 완성된 리포트만 브라우저에 보관합니다. */
(() => {
  const REPORT_KEY = 'enjoytrip.worldcup.reports.v1';
  const heroImage = pageUrl('/assets/images/worldcup-journey.png');
  const $ = (id) => document.getElementById(id);
  const symbols = {
    mountain: '⛰️', sea: '🌊', cycling: '🚲', walking: '👟', public: '🚆', car: '🚙', nature: '🌿', city: '🏙️',
    experience: '🎨', sightseeing: '🔭', shopping: '🛍️', rest: '☕', indoor: '🏛️', outdoor: '☀️', quiet: '🍃', lively: '🎈',
    heritage: '🏯', modern: '🖼️', photo: '📷', learning: '📚', gentle: '🌱', adventure: '🧗', architecture: '🏘️', garden: '🌷'
  };
  let questions = [];
  let questionPage = 0;
  let state = null;
  let busy = false;
  let report = null;
  let lastRoundSize = 0;
  const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const wait = (ms) => new Promise((resolve) => setTimeout(resolve, reduceMotion ? 0 : ms));
  const roundName = (size) => (size === 2 ? '결승' : `${size}강`);

  /** 같은 요소에 CSS 애니메이션을 다시 실행시킵니다. */
  function replay(element, className) {
    element.classList.remove(className);
    void element.offsetWidth;
    element.classList.add(className);
  }

  /** 스크롤해서 화면에 들어온 리포트 섹션을 차례로 드러냅니다. */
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
    }), { threshold: 0.12, rootMargin: '0px 0px -40px 0px' });
    items.forEach((item) => observer.observe(item));
  }

  function message(text = '') {
    $('wc-message').textContent = text;
    $('wc-message').hidden = !text;
    if (text) $('wc-message').focus({ preventScroll: true });
  }

  function show(section) {
    ['setup', 'loading', 'match', 'report'].forEach((name) => { $(`wc-${name}`).hidden = name !== section; });
  }

  function loading(title, text) {
    $('wc-loading-title').textContent = title;
    $('wc-loading-text').textContent = text;
    show('loading');
    window.scrollTo({ top: 0, behavior: 'instant' });
  }

  function preferences() {
    const data = new FormData($('wc-form'));
    return Object.fromEntries(questions.filter((q) => data.has(q.key)).map((q) => [q.key, data.get(q.key)]));
  }

  function renderQuestions() {
    $('wc-questions').innerHTML = questions.map((q, index) => `
      <fieldset class="wc-question" data-question="${index}" style="--i:${index % 6}" ${Math.floor(index / 6) !== questionPage ? 'hidden' : ''}>
        <legend><small>${String(index + 1).padStart(2, '0')}</small>${escapeHtml(q.label)}</legend>
        <div class="wc-choice-pair">${[q.left, q.right].map((option) => `
          <label class="wc-choice"><input type="radio" name="${escapeHtml(q.key)}" value="${escapeHtml(option.value)}" />
            <span><span class="wc-symbol" aria-hidden="true">${symbols[option.value] || '✦'}</span><strong>${escapeHtml(option.label)}</strong><small>${escapeHtml(option.description)}</small></span>
          </label>`).join('')}</div>
      </fieldset>`).join('');
    $('wc-questions').setAttribute('aria-busy', 'false');
  }

  function setQuestionPage(page) {
    questionPage = page;
    document.querySelectorAll('[data-question]').forEach((field) => { field.hidden = Math.floor(Number(field.dataset.question) / 6) !== page; });
    $('wc-question-step').textContent = `STEP ${page + 1 < 10 ? '0' : ''}${page + 1} / 02`;
    $('wc-question-title').textContent = page === 0 ? '어떤 여행을 좋아하세요?' : '조금만 더 골라 주세요';
    $('wc-prev').hidden = page === 0;
    $('wc-next').hidden = page === 1;
    $('wc-start').hidden = page === 0;
    $('wc-tournament-settings').hidden = page === 0;
  }

  function validateQuestions(list) {
    const values = preferences();
    const missing = list.find((q) => !values[q.key]);
    if (!missing) return true;
    const index = questions.indexOf(missing);
    setQuestionPage(Math.floor(index / 6));
    const field = document.querySelector(`[data-question="${index}"]`);
    field.scrollIntoView({ block: 'center', behavior: 'smooth' });
    field.querySelector('input').focus({ preventScroll: true });
    message(`'${missing.label}'에서 하나를 골라 주세요.`);
    return false;
  }

  function tags(candidate, chosen) {
    const values = new Set((chosen || state?.preferences || report?.preferences || []).map((p) => p.value));
    const matched = candidate.evidence.filter((e) => values.has(e.value));
    return `<span class="wc-tags">${matched.slice(0, 4).map((e) => `<span class="wc-tag">${escapeHtml(e.label)}</span>`).join('') || '<span class="wc-tag">새로운 취향</span>'}</span>`;
  }

  function photo(candidate, eager = false) {
    const image = /^https?:\/\/[^\s]+$/.test(candidate.image || '') ? candidate.image : '';
    return `<span class="wc-photo"><img src="${escapeHtml(image || heroImage)}" alt="${escapeHtml(image ? candidate.title : '여행 일러스트 · 등록된 사진 없음')}" loading="${eager ? 'eager' : 'lazy'}" data-attraction-photo />
      <span class="wc-photo-label" ${image ? 'hidden' : ''}>등록된 사진 없음</span></span>`;
  }

  function repairPhotos(container) {
    container.querySelectorAll('[data-attraction-photo]').forEach((img) => {
      const fallback = () => {
        img.onerror = null;
        img.src = heroImage;
        img.alt = '여행 일러스트 · 사진을 불러오지 못함';
        img.nextElementSibling.hidden = false;
      };
      img.onerror = fallback;
      if (img.complete && img.naturalWidth === 0) fallback();
    });
  }

  /** 라운드 진행 표시: 16강 › 8강 › 4강 › 결승 (끝난 라운드는 ✓, 지금 라운드는 강조) */
  function renderRounds(bracket, currentSize) {
    $('wc-rounds').innerHTML = (bracket || []).map((round, i) => {
      const status = round.size === currentSize ? 'is-current' : round.size > currentSize ? 'is-done' : '';
      return `${i ? '<li class="wc-round-sep" aria-hidden="true">›</li>' : ''}<li class="wc-round ${status}"${status === 'is-current' ? ' aria-current="step"' : ''}>${status === 'is-done' ? '<span aria-hidden="true">✓</span>' : ''}${escapeHtml(round.label)}</li>`;
    }).join('');
  }

  /** 대진표: 라운드별 열에 경기를 쌓고, 승자는 강조·패자는 흐리게, 아직 정해지지 않은 자리는 '미정'으로 표시합니다. */
  function bracketHtml(bracket) {
    if (!Array.isArray(bracket) || !bracket.length) return '';
    const slot = (entry, winnerId) => {
      if (!entry) return '<span class="wc-slot is-empty">미정</span>';
      const result = winnerId ? (winnerId === entry.contentId ? ' is-win' : ' is-lose') : '';
      return `<span class="wc-slot${result}" title="${escapeHtml(entry.title)}">${escapeHtml(entry.title)}</span>`;
    };
    const final = bracket[bracket.length - 1].matches[0];
    const champion = final?.winnerId ? [final.left, final.right].find((e) => e?.contentId === final.winnerId) : null;
    return `<div class="wc-bracket" style="--cols:${bracket.length + 1}">${bracket.map((round) => `
        <div class="wc-bracket-round"><h3>${escapeHtml(round.label)}</h3><div class="wc-bracket-games">
          ${round.matches.map((m) => `<div class="wc-bracket-game${m.current ? ' is-current' : ''}">${slot(m.left, m.winnerId)}${slot(m.right, m.winnerId)}</div>`).join('')}
        </div></div>`).join('')}
        <div class="wc-bracket-round wc-bracket-champion"><h3>우승</h3><div class="wc-bracket-games"><div class="wc-bracket-game">
          ${champion ? `<span class="wc-slot is-win" title="${escapeHtml(champion.title)}">🏆 ${escapeHtml(champion.title)}</span>` : '<span class="wc-slot is-empty">?</span>'}
        </div></div></div>
      </div>`;
  }

  function renderMatch(next) {
    state = next;
    if (state.winner) return finish();
    show('match');
    $('wc-round-title').textContent = state.roundSize === 2 ? '마지막이에요. 어디가 더 가고 싶어요?' : '어디가 더 가고 싶어요?';
    $('wc-round-badge').textContent = state.roundSize === 2 ? '결승' : `${roundName(state.roundSize)} · ${state.matchNumber}경기`;
    $('wc-match-number').textContent = `${roundName(state.roundSize)} ${state.matchNumber} / ${state.roundSize / 2}`;
    $('wc-progress').setAttribute('aria-valuemax', String(state.size - 1));
    $('wc-progress').setAttribute('aria-valuenow', String(state.completedMatches));
    $('wc-progress').firstElementChild.style.width = `${(state.completedMatches / (state.size - 1)) * 100}%`;
    $('wc-progress-text').textContent = `전체 ${state.completedMatches} / ${state.size - 1}`;
    $('wc-selection-notice').textContent = state.notice;
    $('wc-refresh').hidden = true;
    renderRounds(state.bracket, state.roundSize);
    if (!$('wc-bracket').hidden) $('wc-bracket').innerHTML = bracketHtml(state.bracket);
    if (lastRoundSize !== state.roundSize) {
      // 새 라운드(16강 → 8강 …)에 들어가면 배지와 라운드 표시를 강조합니다.
      if (lastRoundSize) {
        replay($('wc-round-badge'), 'is-new');
        replay($('wc-rounds'), 'is-new');
      }
      lastRoundSize = state.roundSize;
    }
    replay($('wc-contenders'), 'is-fresh');
    $('wc-contenders').innerHTML = [state.left, state.right].map((candidate) => `
      <button type="button" class="wc-contender" data-choice="${escapeHtml(candidate.contentId)}" aria-label="${escapeHtml(candidate.title)} 선택">
        ${photo(candidate, true)}<span class="wc-contender-body">
          <span class="wc-eyebrow">${escapeHtml(candidate.contentType)}</span><strong class="wc-contender-title">${escapeHtml(candidate.title)}</strong>
          <span class="wc-address">${escapeHtml(candidate.addr || '주소 정보 없음')}</span>${tags(candidate)}
          <span class="wc-evidence-preview">${escapeHtml(candidate.overview ? candidate.overview.slice(0, 95) + (candidate.overview.length > 95 ? '…' : '') : '등록된 소개가 없어요.')}</span>
          <span class="wc-pick-label">여기 갈래요 <span aria-hidden="true">&nbsp; →</span></span>
        </span></button>`).join('');
    repairPhotos($('wc-contenders'));
    $('wc-round-title').focus({ preventScroll: true });
  }

  function evidence(candidate, chosen) {
    const values = new Set(chosen.map((p) => p.value));
    const matched = candidate.evidence.filter((e) => values.has(e.value));
    return `<details class="wc-evidence"><summary>근거 보기</summary>
      ${matched.length ? matched.slice(0, 4).map((e) => `<blockquote><strong>${escapeHtml(e.label)}</strong> · “${escapeHtml(e.quote)}”</blockquote>`).join('') : '<blockquote>소개 글에서 고른 취향과 이어지는 표현은 찾지 못했어요.</blockquote>'}
      <p class="wc-source">출처: ${escapeHtml(candidate.source)} / 관광지 ID ${escapeHtml(candidate.contentId)}</p></details>`;
  }

  function candidateCard(candidate, label) {
    return `<article class="wc-saved-card">${photo(candidate)}<div class="wc-saved-body"><span class="wc-rank">${escapeHtml(label)}</span>
      <h3>${escapeHtml(candidate.title)}</h3><span class="wc-address">${escapeHtml(candidate.addr || candidate.contentType)}</span>
      ${tags(candidate, report.preferences)}${evidence(candidate, report.preferences)}</div></article>`;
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
    show('report');
    const top = report.standings.filter((s) => s.rank > 1 && s.rank <= 3);
    const bracket = bracketHtml(report.bracket);
    $('wc-report').innerHTML = `
      <div class="wc-report-heading"><span class="wc-pill">MY TRAVEL REPORT</span><h1 id="wc-report-title" tabindex="-1">나의 여행 취향 리포트</h1><p>${dateLabel(report.createdAt)} · ${report.size}강 · ${report.matches.length}번 고름</p></div>
      <article class="wc-winner">${photo(report.winner, true)}<div class="wc-winner-copy"><span class="wc-eyebrow">🏆 최종 우승</span><h2>${escapeHtml(report.winner.title)}</h2>
        <span class="wc-address">${escapeHtml(report.winner.addr)}</span>${tags(report.winner, report.preferences)}
        <p class="mt-3">${escapeHtml(report.winner.overview ? report.winner.overview.slice(0, 220) : '등록된 소개가 없어요.')}</p>${evidence(report.winner, report.preferences)}</div></article>
      <section class="wc-insight"><span class="wc-eyebrow">${report.aiUsed ? 'AI가 본 내 취향' : '고른 기록으로 본 내 취향'}</span><h2>${escapeHtml(report.headline)}</h2><p>${escapeHtml(report.summary)}</p></section>
      ${bracket ? `<section class="wc-report-section wc-reveal"><h2>나의 대진표</h2><p>라운드마다 어떤 곳을 골랐는지 한눈에 볼 수 있어요.</p><div class="wc-bracket-wrap is-report">${bracket}</div></section>` : ''}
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
      <section class="wc-report-section wc-reveal"><details class="wc-records"><summary>대진에 나온 ${report.size}곳 모두 보기</summary><div class="wc-candidate-grid">${report.standings.map((s) => candidateCard(s.candidate, `${s.rank === 1 ? '우승' : s.rank === 2 ? '준우승' : `공동 ${s.rank}위`} · ${s.wins}번 이김`)).join('')}</div></details></section>
      <section class="wc-report-section wc-reveal"><details class="wc-records"><summary>${report.matches.length}번 고른 기록 보기</summary><ol>${report.matches.map((m) => `<li><span class="wc-tag">${roundName(m.roundSize)}</span> ${escapeHtml(m.left.title)} vs ${escapeHtml(m.right.title)}<br /><strong>→ ${escapeHtml(m.winner.title)}</strong></li>`).join('')}</ol></details></section>
      <p class="wc-note wc-reveal">${escapeHtml(report.notice)}<br />소개 글을 바탕으로 한 해석이에요. 운영 시간·요금·교통편은 방문 전에 꼭 확인하세요.</p>
      <div class="wc-report-footer wc-reveal"><button type="button" class="wc-primary" id="wc-again">다른 취향으로 다시 하기 <span aria-hidden="true">→</span></button><p class="wc-note">리포트는 이 브라우저의 ‘지난 리포트’에 저장돼요.</p></div>`;
    repairPhotos($('wc-report'));
    reveal($('wc-report'));
    history.replaceState(null, '', pageUrl(`/worldcup/report?id=${encodeURIComponent(report.id)}`));
    $('wc-report-title').focus({ preventScroll: true });
    window.scrollTo({ top: 0, behavior: 'instant' });
  }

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
      const current = await apiFetch('/api/worldcup/current');
      if (current) {
        message();
        await renderMatch(current);
      } else {
        show('setup');
        message('진행 중인 월드컵이 만료됐어요. 새로 시작해 주세요.');
      }
    } catch (error) {
      message(error.message);
    }
  }

  $('wc-form').addEventListener('change', () => {
    const count = Object.keys(preferences()).length;
    $('wc-preference-count').textContent = `${count} / ${questions.length} 선택`;
    $('wc-preference-count').classList.toggle('is-complete', questions.length > 0 && count === questions.length);
    const size = new FormData($('wc-form')).get('size');
    $('wc-start').textContent = `${size}강 시작하기 →`;
  });
  $('wc-next').addEventListener('click', () => {
    if (questions.length === 0 || !validateQuestions(questions.slice(0, 6))) return;
    message();
    setQuestionPage(1);
    $('wc-question-title').scrollIntoView({ block: 'start', behavior: 'smooth' });
  });
  $('wc-prev').addEventListener('click', () => { message(); setQuestionPage(0); });
  $('wc-form').addEventListener('submit', async (event) => {
    event.preventDefault();
    if (busy || questions.length !== 12 || !validateQuestions(questions)) return;
    const data = new FormData(event.currentTarget);
    busy = true;
    lastRoundSize = 0;
    message();
    $('wc-history').hidden = true;
    loading(`${data.get('size')}곳을 고르는 중이에요`, '고른 취향과 관광지 소개를 비교하고 있어요. 조금만 기다려 주세요.');
    try {
      const next = await apiFetch('/api/worldcup', { method: 'POST', body: { preferences: preferences(), sidoCode: data.get('sidoCode'), size: Number(data.get('size')) } });
      history.replaceState(null, '', pageUrl('/worldcup'));
      await renderMatch(next);
    } catch (error) {
      show('setup');
      message(error.message);
    } finally {
      busy = false;
    }
  });
  $('wc-contenders').addEventListener('click', async (event) => {
    const choice = event.target.closest('[data-choice]');
    if (!choice || busy) return;
    busy = true;
    message();
    const buttons = $('wc-contenders').querySelectorAll('button');
    buttons.forEach((button) => {
      button.disabled = true;
      button.classList.add(button === choice ? 'is-picked' : 'is-dropped');
    });
    try {
      // 고른 카드가 강조되는 동안 서버 응답을 함께 기다립니다.
      const [next] = await Promise.all([
        apiFetch('/api/worldcup/votes', { method: 'POST', body: { id: state.id, matchIndex: state.completedMatches, winnerId: choice.dataset.choice } }),
        wait(520),
      ]);
      await renderMatch(next);
    } catch (error) {
      buttons.forEach((button) => button.classList.remove('is-picked', 'is-dropped'));
      message(error.message);
      $('wc-refresh').textContent = '현재 대진 다시 불러오기';
      $('wc-refresh').hidden = false;
    } finally {
      busy = false;
      $('wc-contenders').querySelectorAll('button').forEach((button) => { button.disabled = false; });
    }
  });
  $('wc-bracket-toggle').addEventListener('click', () => {
    const open = $('wc-bracket').hidden;
    $('wc-bracket').hidden = !open;
    if (open) $('wc-bracket').innerHTML = bracketHtml(state?.bracket);
    $('wc-bracket-toggle').setAttribute('aria-expanded', String(open));
    $('wc-bracket-toggle').firstChild.textContent = open ? '대진표 접기 ' : '대진표 보기 ';
  });
  $('wc-refresh').addEventListener('click', refreshCurrent);
  $('wc-history-toggle').addEventListener('click', () => {
    renderHistory();
    $('wc-history').hidden = !$('wc-history').hidden;
  });
  $('wc-history-list').addEventListener('click', (event) => {
    if (busy) return;
    const open = event.target.closest('[data-report]');
    const remove = event.target.closest('[data-delete]');
    if (open) {
      const saved = reports().find((r) => r.id === open.dataset.report);
      if (saved) { message(); renderReport(saved); $('wc-history').hidden = true; }
    }
    if (remove) {
      try { AppStorage.set(REPORT_KEY, reports().filter((r) => r.id !== remove.dataset.delete)); renderHistory(); }
      catch { message('브라우저 저장 공간에 접근하지 못했어요.'); }
    }
  });
  $('wc-report').addEventListener('click', (event) => {
    if (!event.target.closest('#wc-again')) return;
    message();
    show('setup');
    setQuestionPage(0);
    history.replaceState(null, '', pageUrl('/worldcup'));
    window.scrollTo({ top: 0, behavior: 'instant' });
  });

  async function init() {
    const requestedId = new URLSearchParams(location.search).get('id');
    const saved = reports().find((r) => r.id === requestedId);
    if (saved) renderReport(saved);
    try {
      const [options, regions, current] = await Promise.all([apiFetch('/api/worldcup/options'), getSidoList().catch(() => []), apiFetch('/api/worldcup/current')]);
      questions = options;
      renderQuestions();
      regions.forEach((region) => $('wc-region').add(new Option(region.name, region.code)));
      if (saved) return;
      if (requestedId && current?.id !== requestedId) {
        show('setup');
        message('이 리포트를 이 브라우저에서 찾을 수 없어요. 지난 리포트에서 확인하거나 새로 시작해 주세요.');
      } else if (current) {
        await renderMatch(current);
      }
    } catch (error) {
      message(error.message + ' 페이지를 새로고침해 다시 시도해 주세요.');
    }
  }
  init();
})();
