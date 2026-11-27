<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>EnjoyTrip</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
</head>
<body data-page="index">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>

  <main>
    <section class="hero py-5">
      <div class="container py-lg-5">
        <p class="fw-semibold mb-2 opacity-75">공공데이터로 만나는 우리 지역 관광</p>
        <h1 class="display-5 fw-bold mb-3">지금 EnjoyTrip 과 함께<br />여행을 떠나보세요</h1>
        <p class="lead mb-4 opacity-75">관광지 조회부터 여행 계획, 나만의 핫플 공유까지 한 곳에서.</p>
        <div class="d-flex flex-wrap gap-2">
          <a href="${root}/attraction" class="btn btn-light btn-lg">관광지 둘러보기</a>
          <a href="${root}/plan" class="btn btn-outline-light btn-lg">여행 계획 세우기</a>
          <a href="${root}/worldcup" class="btn btn-outline-light btn-lg">여행지 월드컵</a>
        </div>
      </div>
    </section>

    <section class="container py-5" aria-labelledby="features-title">
      <h2 id="features-title" class="page-title h3">EnjoyTrip 에서 할 수 있는 것</h2>
      <div id="features" class="row g-3">
        <c:forEach var="f" items="${[
            ['/attraction', '지역별 관광지', '시도·구군·콘텐츠 유형으로 관광지, 숙박, 음식점, 문화시설을 지도에서 찾아보세요.'],
            ['/plan', '나의 여행계획', '가고 싶은 곳을 담고 순서를 바꿔 동선을 짜고, 일정과 경비까지 저장하세요.'],
            ['/hotplace', '핫플 자랑하기', '여행지에서 찍은 사진으로 나만 아는 장소를 지도에 남겨보세요.'],
            ['/charger', '전기차 충전소', '여행지 근처 전기차 충전소의 위치와 지금 충전할 수 있는지 확인하세요.']]}">
          <div class="col-sm-6 col-lg-3">
            <article class="card h-100 feature-card">
              <div class="card-body">
                <h3 class="h6 fw-bold card-title">${f[1]}</h3>
                <p class="card-text small text-secondary mb-0">${f[2]}</p>
                <a href="${root}${f[0]}" class="stretched-link" aria-label="${f[1]} 바로가기"></a>
              </div>
            </article>
          </div>
        </c:forEach>
      </div>
    </section>

    <section class="container pb-5">
      <div class="row g-4">
        <div class="col-lg-6">
          <div class="d-flex justify-content-between align-items-center mb-2">
            <h2 class="h5 fw-bold mb-0">공지사항</h2>
            <a href="${root}/board/list?type=notice" class="small">더보기</a>
          </div>
          <ul id="latest-notices" class="list-group">
            <c:forEach var="a" items="${latestNotices}">
              <li class="list-group-item d-flex justify-content-between gap-3">
                <a href="${root}/board/view?no=${a.articleNo}" class="text-truncate link-dark text-decoration-none"><c:out value="${a.subject}" /></a>
                <span class="small text-secondary flex-shrink-0">${a.registerDate}</span>
              </li>
            </c:forEach>
            <c:if test="${empty latestNotices}"><li class="list-group-item text-secondary small">아직 등록된 글이 없습니다.</li></c:if>
          </ul>
        </div>
        <div class="col-lg-6">
          <div class="d-flex justify-content-between align-items-center mb-2">
            <h2 class="h5 fw-bold mb-0">여행정보공유 최신글</h2>
            <a href="${root}/board/list" class="small">더보기</a>
          </div>
          <ul id="latest-boards" class="list-group">
            <c:forEach var="a" items="${latestBoards}">
              <li class="list-group-item d-flex justify-content-between gap-3">
                <a href="${root}/board/view?no=${a.articleNo}" class="text-truncate link-dark text-decoration-none"><c:out value="${a.subject}" /></a>
                <span class="small text-secondary flex-shrink-0">${a.registerDate}</span>
              </li>
            </c:forEach>
            <c:if test="${empty latestBoards}"><li class="list-group-item text-secondary small">아직 등록된 글이 없습니다.</li></c:if>
          </ul>
        </div>
      </div>
    </section>
  </main>

  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
</body>
</html>
