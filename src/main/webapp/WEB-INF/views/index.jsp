<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>EnjoyTrip</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
  <link rel="stylesheet" href="${root}/assets/css/home.css?v=20261127-1" />
</head>
<body data-page="index">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>

  <main class="home">
    <%-- 1. 첫 화면: 여행지 월드컵 일러스트가 화면을 채우는 히어로 --%>
    <section class="home-hero" aria-labelledby="home-title">
      <div class="home-hero-bg" aria-hidden="true"><img src="${root}/assets/images/worldcup-journey.png" alt="" fetchpriority="high" /></div>
      <div class="container home-hero-inner">
        <div class="home-hero-copy">
          <span class="home-pill"><span aria-hidden="true">✦</span> AI 여행지 월드컵</span>
          <h1 id="home-title">어디 갈지 고민될 땐,<br /><em>둘 중 하나</em>만 고르세요</h1>
          <p>취향 질문에 답하고 여행지 대결을 하다 보면 <br />내 취향에 맞는 여행지와 일차별 여행 코스가 완성돼요.</p>
          <div class="home-cta">
            <a class="home-btn-primary" href="${root}/worldcup?start=1">여행지 월드컵 시작하기 <span aria-hidden="true">→</span></a>
            <a class="home-btn-ghost" href="${root}/attraction">관광지 둘러보기</a>
          </div>
          <ul class="home-stats">
            <li><strong>12</strong><span>취향 질문</span></li>
            <li><strong>16·32</strong><span>강 대진</span></li>
            <li><strong>1~3일</strong><span>코스 추천</span></li>
          </ul>
        </div>

        <%-- 오른쪽: 실제 질문처럼 둘 중 하나를 고르는 모습을 미리 보여 주는 카드 (장식) --%>
        <a class="home-vs" href="${root}/worldcup?start=1" aria-label="여행지 월드컵 미리보기 - 시작하기">
          <span class="home-vs-top"><span class="home-vs-step" id="home-vs-step">QUESTION 01</span><span class="home-vs-live"><i></i>미리보기</span></span>
          <strong class="home-vs-q" id="home-vs-q">더 좋아하는 풍경</strong>
          <span class="home-vs-pair" id="home-vs-pair">
            <span class="home-vs-opt"><b>⛰️</b>산</span>
            <span class="home-vs-mid">VS</span>
            <span class="home-vs-opt"><b>🌊</b>바다</span>
          </span>
          <span class="home-vs-foot">이렇게 12번 고르면 대결이 시작돼요 <span aria-hidden="true">→</span></span>
        </a>
      </div>
      <a class="home-scroll" href="#home-how" aria-label="아래로 이동"><span></span></a>
    </section>

    <%-- 2. 진행 방법 --%>
    <section id="home-how" class="container home-section home-how" aria-labelledby="home-how-title">
      <span class="home-eyebrow">HOW IT WORKS</span>
      <h2 id="home-how-title">세 단계면 여행지가 정해져요</h2>
      <ol class="home-steps">
        <li class="home-reveal">
          <span class="home-step-num">01</span>
          <span class="home-step-icon" aria-hidden="true">🧭</span>
          <h3>취향 고르기</h3>
          <p>산과 바다, 도보와 자전거처럼 둘 중 끌리는 쪽을 12번 골라요.</p>
        </li>
        <li class="home-reveal">
          <span class="home-step-num">02</span>
          <span class="home-step-icon" aria-hidden="true">⚔️</span>
          <h3>여행지 대결</h3>
          <p>AI가 취향에 맞춰 고른 관광지 16곳·32곳이 1:1로 맞붙어요.</p>
        </li>
        <li class="home-reveal">
          <span class="home-step-num">03</span>
          <span class="home-step-icon" aria-hidden="true">🗺️</span>
          <h3>리포트와 코스</h3>
          <p>우승지와 취향 리포트, 일차별 동선까지 한 번에 받아 저장해요.</p>
        </li>
      </ol>
      <div class="text-center"><a class="home-btn-dark" href="${root}/worldcup?start=1">지금 해 보기 <span aria-hidden="true">→</span></a></div>
    </section>

    <%-- 3. 다른 기능 --%>
    <section class="container home-section" aria-labelledby="features-title">
      <span class="home-eyebrow">MORE</span>
      <h2 id="features-title">여행 준비는 여기서 이어서</h2>
      <div id="features" class="home-features">
        <c:forEach var="f" items="${[
            ['/attraction', '지역별 관광지', '지도에서 관광지를 찾고, 궁금한 점은 AI 여행 안내에 물어보세요.', '🗺️'],
            ['/plan', '나의 여행계획', '가고 싶은 곳을 담고 순서를 바꿔 동선과 일정을 저장하세요.', '📍'],
            ['/hotplace', '핫플 자랑하기', '여행지에서 찍은 사진으로 나만 아는 장소를 남겨 보세요.', '📸'],
            ['/charger', '전기차 충전소', '여행지 근처 충전소 위치와 지금 충전할 수 있는지 확인하세요.', '⚡']]}">
          <a class="home-feature home-reveal" href="${root}${f[0]}">
            <span class="home-feature-icon" aria-hidden="true">${f[3]}</span>
            <strong>${f[1]}</strong>
            <span>${f[2]}</span>
            <span class="home-feature-go" aria-hidden="true">→</span>
          </a>
        </c:forEach>
      </div>
    </section>

    <%-- 4. 게시판 --%>
    <section class="container home-section home-boards">
      <div class="home-board home-reveal">
        <div class="home-board-head"><h2>공지사항</h2><a href="${root}/board/list?type=notice">더보기 →</a></div>
        <ul id="latest-notices">
          <c:forEach var="a" items="${latestNotices}">
            <li><a href="${root}/board/view?no=${a.articleNo}"><c:out value="${a.subject}" /></a><span>${a.registerDate}</span></li>
          </c:forEach>
          <c:if test="${empty latestNotices}"><li class="home-board-empty">아직 등록된 글이 없어요.</li></c:if>
        </ul>
      </div>
      <div class="home-board home-reveal">
        <div class="home-board-head"><h2>여행정보공유 최신글</h2><a href="${root}/board/list">더보기 →</a></div>
        <ul id="latest-boards">
          <c:forEach var="a" items="${latestBoards}">
            <li><a href="${root}/board/view?no=${a.articleNo}"><c:out value="${a.subject}" /></a><span>${a.registerDate}</span></li>
          </c:forEach>
          <c:if test="${empty latestBoards}"><li class="home-board-empty">아직 등록된 글이 없어요.</li></c:if>
        </ul>
      </div>
    </section>
  </main>

  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
  <script>
    // 첫 화면: 취향 질문 미리보기 카드가 몇 초마다 다음 질문으로 넘어가고, 한쪽이 선택되는 모습을 보여 줍니다.
    (() => {
      const pairs = [
        ['더 좋아하는 풍경', '⛰️', '산', '🌊', '바다'],
        ['여행지에서 다닐 때', '🚲', '자전거', '👟', '도보'],
        ['머물고 싶은 곳', '🌿', '자연', '🏙️', '도시'],
        ['관심 가는 쪽', '🏯', '역사', '🖼️', '현대문화'],
        ['하루를 보낼 곳', '🏛️', '실내', '☀️', '야외'],
      ];
      const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
      const q = document.getElementById('home-vs-q');
      const step = document.getElementById('home-vs-step');
      const pair = document.getElementById('home-vs-pair');
      let i = 0;
      const render = () => {
        const [label, e1, o1, e2, o2] = pairs[i % pairs.length];
        step.textContent = 'QUESTION ' + String((i % 12) + 1).padStart(2, '0');
        q.textContent = label;
        pair.innerHTML = '<span class="home-vs-opt"><b>' + e1 + '</b>' + o1 + '</span><span class="home-vs-mid">VS</span><span class="home-vs-opt"><b>' + e2 + '</b>' + o2 + '</span>';
        pair.classList.remove('is-in');
        void pair.offsetWidth;
        pair.classList.add('is-in');
        if (!reduce) setTimeout(() => pair.children[i % 2 === 0 ? 2 : 0]?.classList.add('is-picked'), 1300);
      };
      render();
      if (!reduce) setInterval(() => { i += 1; render(); }, 2800);

      // 아래 구획은 스크롤해서 보일 때 차례로 나타납니다.
      const items = document.querySelectorAll('.home-reveal');
      if (reduce || !('IntersectionObserver' in window)) { items.forEach((el) => el.classList.add('is-in')); return; }
      const io = new IntersectionObserver((entries) => entries.forEach((entry) => {
        if (entry.isIntersecting) { entry.target.classList.add('is-in'); io.unobserve(entry.target); }
      }), { threshold: 0.15 });
      items.forEach((el) => io.observe(el));
    })();
  </script>
</body>
</html>
