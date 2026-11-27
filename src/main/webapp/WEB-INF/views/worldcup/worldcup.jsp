<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>여행지 월드컵 · EnjoyTrip</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
  <link rel="stylesheet" href="${root}/assets/css/worldcup.css?v=20261127-3" />
</head>
<body data-page="worldcup">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>
  <main class="worldcup container">
    <div class="wc-topline">
      <a class="wc-eyebrow" href="${root}/worldcup">ENJOYTRIP / TRAVEL MATCH</a>
      <button type="button" class="wc-text-button" id="wc-history-toggle">지난 리포트 <span aria-hidden="true">↗</span></button>
    </div>
    <div id="wc-message" class="wc-message" role="status" tabindex="-1" hidden></div>
    <section id="wc-history" class="wc-history" aria-labelledby="wc-history-title" hidden>
      <h2 id="wc-history-title">지난 리포트</h2>
      <p>이 브라우저에 최근 5개까지 저장돼요. 브라우저 데이터를 지우면 같이 지워져요.</p>
      <div id="wc-history-list"></div>
    </section>

    <section id="wc-setup" aria-labelledby="wc-title">
      <div class="wc-hero">
        <div class="wc-hero-copy">
          <span class="wc-pill">여행지 월드컵</span>
          <h1 id="wc-title">둘 중에<br /><em>더 가고 싶은 곳</em>을<br />골라 보세요</h1>
          <p>좋아하는 여행 스타일을 고르면 어울리는 관광지로 대진을 짜 드려요.<br />끝까지 고르면 내 여행 취향도 정리해 드려요.</p>
          <div class="wc-hero-facts"><span>취향 질문 12개</span><span>16강 · 32강</span><span>취향 리포트</span></div>
        </div>
        <figure class="wc-hero-art">
          <img src="${root}/assets/images/worldcup-journey.png" width="1536" height="1024" alt="산과 바다, 전통 건축과 도시 사이를 기차와 자전거로 여행하는 일러스트" fetchpriority="high" />
          <figcaption>어디로 갈까요?</figcaption>
        </figure>
      </div>
      <ol class="wc-steps" aria-label="월드컵 진행 순서">
        <li class="is-active"><span>01</span> 취향 고르기</li><li><span>02</span> 여행지 대결</li><li><span>03</span> 취향 리포트</li>
      </ol>
      <form id="wc-form" novalidate>
        <div class="wc-section-heading">
          <div><span class="wc-eyebrow" id="wc-question-step">STEP 01 / 02</span><h2 id="wc-question-title">어떤 여행을 좋아하세요?</h2><p>질문마다 더 마음에 드는 쪽을 고르면 돼요.</p></div>
          <span id="wc-preference-count" class="wc-counter" aria-live="polite">0 / 12 선택</span>
        </div>
        <div id="wc-questions" class="wc-question-grid" aria-busy="true"><p>질문을 불러오고 있어요.</p></div>
        <div id="wc-tournament-settings" class="wc-settings" hidden>
          <fieldset class="wc-size-field"><legend>몇 강으로 할까요?</legend>
            <div class="wc-size-options">
              <label><input type="radio" name="size" value="16" checked /><span><strong>16강</strong><small>16곳 · 15번 고르기</small></span></label>
              <label><input type="radio" name="size" value="32" /><span><strong>32강</strong><small>32곳 · 31번 고르기</small></span></label>
            </div>
          </fieldset>
          <div class="wc-region-field"><label for="wc-region">어느 지역으로 갈까요?</label><select id="wc-region" name="sidoCode" class="form-select"><option value="">전국</option></select><small>EnjoyTrip에 저장된 관광지 중에서 골라요.</small></div>
        </div>
        <div class="wc-form-footer">
          <button type="button" id="wc-prev" class="btn btn-outline-secondary" hidden>이전</button>
          <p id="wc-form-hint">정답은 없어요. 편하게 골라 주세요.</p>
          <button type="button" id="wc-next" class="wc-primary">다음 <span aria-hidden="true">→</span></button>
          <button type="submit" id="wc-start" class="wc-primary" hidden>16강 시작하기 <span aria-hidden="true">→</span></button>
        </div>
      </form>
    </section>

    <section id="wc-loading" class="wc-loading" aria-live="polite" hidden>
      <div class="wc-loading-art"><img src="${root}/assets/images/worldcup-journey.png" alt="" width="1536" height="1024" /></div>
      <div class="wc-route" role="status"><span class="visually-hidden">불러오는 중</span><span class="wc-route-train" aria-hidden="true">🚆</span></div>
      <span class="wc-eyebrow">PLEASE WAIT</span>
      <h1 id="wc-loading-title">여행지를 고르는 중이에요</h1>
      <p id="wc-loading-text">고른 취향과 관광지 소개를 비교하고 있어요. 조금만 기다려 주세요.</p>
    </section>

    <section id="wc-match" aria-labelledby="wc-round-title" hidden>
      <div class="wc-match-heading">
        <span class="wc-pill wc-round-badge" id="wc-round-badge"></span>
        <h1 id="wc-round-title" tabindex="-1">어디가 더 가고 싶어요?</h1>
        <p>가 본 곳이어도 괜찮아요. 지금 더 끌리는 곳을 골라 주세요.</p>
      </div>
      <ol id="wc-rounds" class="wc-rounds" aria-label="라운드 진행"></ol>
      <div class="wc-match-progress"><span id="wc-match-number"></span><div id="wc-progress" class="wc-progress" role="progressbar" aria-label="전체 대결 진행" aria-valuemin="0" aria-valuemax="15" aria-valuenow="0"><span></span></div><span id="wc-progress-text"></span></div>
      <div id="wc-contenders" class="wc-contenders"></div>
      <div class="wc-bracket-toggle"><button type="button" id="wc-bracket-toggle" class="wc-text-button" aria-expanded="false" aria-controls="wc-bracket">대진표 보기 <span aria-hidden="true">▾</span></button></div>
      <div id="wc-bracket" class="wc-bracket-wrap" hidden></div>
      <p id="wc-selection-notice" class="wc-note"></p>
      <p class="wc-note">사진이 없는 곳은 일러스트로 대신 보여 드려요.</p>
      <button type="button" id="wc-refresh" class="btn btn-outline-secondary" hidden>현재 대진 다시 불러오기</button>
    </section>

    <section id="wc-report" aria-labelledby="wc-report-title" hidden></section>
    <noscript><p class="alert alert-info">여행지 월드컵은 JavaScript를 켜야 이용할 수 있어요.</p></noscript>
  </main>
  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
  <script src="${root}/assets/js/worldcup.js?v=20261127-3"></script>
</body>
</html>
