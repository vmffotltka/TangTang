<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>여행지 월드컵 · EnjoyTrip</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
  <link rel="stylesheet" href="${root}/assets/css/worldcup.css?v=20261127-9" />
</head>
<body data-page="worldcup">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>
  <main class="worldcup">
    <div id="wc-message" class="wc-message" role="status" tabindex="-1" hidden></div>

    <%-- 1. 시작: 문구와 그림만 보여 주고 시작하기 --%>
    <section id="wc-intro" class="wc-screen wc-intro" aria-labelledby="wc-title">
      <div class="wc-intro-copy">
        <span class="wc-pill">여행지 월드컵</span>
        <h1 id="wc-title">둘 중에<br /><em>더 가고 싶은 곳</em>을<br />골라 보세요</h1>
        <p>좋아하는 여행 스타일 12가지를 고르면 어울리는 관광지로 대진을 짜 드려요.<br />끝까지 고르면 내 여행 취향과 여행 코스까지 정리해 드려요.</p>
        <div class="wc-intro-actions">
          <button type="button" id="wc-begin" class="wc-primary wc-primary-lg">시작하기 <span aria-hidden="true">→</span></button>
          <button type="button" id="wc-resume" class="wc-secondary" hidden></button>
        </div>
        <div class="wc-intro-meta">
          <span>취향 질문 12개</span><span>16강 · 32강</span><span>여행 코스 추천</span>
          <button type="button" class="wc-text-button" id="wc-history-toggle">지난 리포트 <span aria-hidden="true">↗</span></button>
        </div>
      </div>
      <figure class="wc-intro-art">
        <img src="${root}/assets/images/worldcup-journey.png" width="1536" height="1024" alt="산과 바다, 전통 건축과 도시 사이를 기차와 자전거로 여행하는 일러스트" fetchpriority="high" />
        <figcaption>어디로 갈까요?</figcaption>
      </figure>
    </section>

    <%-- 2. 취향 질문: 한 번에 하나씩 --%>
    <section id="wc-quiz" class="wc-screen wc-quiz" aria-labelledby="wc-quiz-title" hidden>
      <div class="wc-screen-top">
        <button type="button" id="wc-quiz-back" class="wc-back"><span aria-hidden="true">←</span> 이전</button>
        <div class="wc-quiz-progress">
          <span id="wc-quiz-count">1 / 12</span>
          <div id="wc-quiz-bar" class="wc-progress" role="progressbar" aria-label="취향 질문 진행" aria-valuemin="0" aria-valuemax="12" aria-valuenow="0"><span></span></div>
        </div>
        <span class="wc-top-spacer"></span>
      </div>
      <div id="wc-quiz-card" class="wc-quiz-card"></div>
      <p class="wc-hint">키보드 ← → 로도 고를 수 있어요</p>
    </section>

    <%-- 3. 고른 취향 확인 → 수정하거나 시작 --%>
    <section id="wc-review" class="wc-screen wc-review" aria-labelledby="wc-review-title" hidden>
      <div class="wc-screen-top">
        <button type="button" id="wc-review-back" class="wc-back"><span aria-hidden="true">←</span> 이전</button>
        <span class="wc-eyebrow">마지막 확인</span>
        <span class="wc-top-spacer"></span>
      </div>
      <div class="wc-review-body">
        <h2 id="wc-review-title">이렇게 고르셨어요</h2>
        <p>바꾸고 싶은 항목을 누르면 다시 고를 수 있어요.</p>
        <div id="wc-review-list" class="wc-review-list"></div>
        <div class="wc-review-settings">
          <div class="wc-segment" role="radiogroup" aria-label="대진 크기">
            <label><input type="radio" name="size" value="16" checked /><span><strong>16강</strong><small>15번 고르기</small></span></label>
            <label><input type="radio" name="size" value="32" /><span><strong>32강</strong><small>31번 고르기</small></span></label>
          </div>
          <label class="wc-region" for="wc-region"><span>지역</span><select id="wc-region" class="form-select"><option value="">전국</option></select></label>
        </div>
        <div class="wc-review-actions">
          <button type="button" id="wc-restart-quiz" class="wc-secondary">처음부터 다시</button>
          <button type="button" id="wc-start" class="wc-primary wc-primary-lg">이대로 시작하기 <span aria-hidden="true">→</span></button>
        </div>
      </div>
    </section>

    <%-- 4. 불러오는 중 --%>
    <section id="wc-loading" class="wc-screen wc-loading" aria-live="polite" hidden>
      <div class="wc-loading-art"><img src="${root}/assets/images/worldcup-journey.png" alt="" width="1536" height="1024" /></div>
      <div class="wc-route" role="status"><span class="visually-hidden">불러오는 중</span><span class="wc-route-train" aria-hidden="true">🚆</span></div>
      <h1 id="wc-loading-title">여행지를 고르는 중이에요</h1>
      <p id="wc-loading-text">고른 취향과 관광지 소개를 비교하고 있어요. 조금만 기다려 주세요.</p>
    </section>

    <%-- 5. 대결 --%>
    <section id="wc-match" class="wc-screen wc-match" aria-labelledby="wc-round-title" hidden>
      <div class="wc-match-top">
        <button type="button" id="wc-undo" class="wc-back"><span aria-hidden="true">←</span> 이전 경기</button>
        <div class="wc-match-status">
          <span class="wc-pill wc-round-badge" id="wc-round-badge"></span>
          <ol id="wc-rounds" class="wc-rounds" aria-label="라운드 진행"></ol>
        </div>
        <button type="button" id="wc-bracket-toggle" class="wc-text-button" aria-haspopup="dialog">대진표 보기</button>
      </div>
      <div class="wc-match-progress"><div id="wc-progress" class="wc-progress" role="progressbar" aria-label="전체 대결 진행" aria-valuemin="0" aria-valuemax="15" aria-valuenow="0"><span></span></div><span id="wc-progress-text"></span></div>
      <h1 id="wc-round-title" class="wc-match-title" tabindex="-1">어디가 더 가고 싶어요?</h1>
      <div id="wc-contenders" class="wc-contenders"></div>
      <p id="wc-selection-notice" class="wc-note"></p>
      <button type="button" id="wc-refresh" class="btn btn-outline-secondary btn-sm" hidden>현재 대진 다시 불러오기</button>
    </section>

    <%-- 6. 리포트 (여기부터는 스크롤) --%>
    <section id="wc-report" class="wc-report" aria-labelledby="wc-report-title" hidden></section>

    <%-- 대진표 · 지난 리포트: 화면 위에 띄우는 패널 --%>
    <div id="wc-bracket-panel" class="wc-sheet" role="dialog" aria-modal="true" aria-labelledby="wc-bracket-title" hidden>
      <div class="wc-sheet-backdrop" data-close></div>
      <div class="wc-sheet-body">
        <div class="wc-sheet-head"><h2 id="wc-bracket-title">대진표</h2><button type="button" class="wc-sheet-close" data-close aria-label="대진표 닫기">✕</button></div>
        <div id="wc-bracket" class="wc-bracket-wrap"></div>
      </div>
    </div>
    <div id="wc-history" class="wc-sheet" role="dialog" aria-modal="true" aria-labelledby="wc-history-title" hidden>
      <div class="wc-sheet-backdrop" data-close></div>
      <div class="wc-sheet-body wc-sheet-narrow">
        <div class="wc-sheet-head"><h2 id="wc-history-title">지난 리포트</h2><button type="button" class="wc-sheet-close" data-close aria-label="지난 리포트 닫기">✕</button></div>
        <p class="wc-note text-start">이 브라우저에 최근 5개까지 저장돼요. 브라우저 데이터를 지우면 같이 지워져요.</p>
        <div id="wc-history-list"></div>
      </div>
    </div>
    <noscript><p class="alert alert-info">여행지 월드컵은 JavaScript를 켜야 이용할 수 있어요.</p></noscript>
  </main>
  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
  <script src="${root}/assets/js/worldcup.js?v=20261127-9"></script>
</body>
</html>
