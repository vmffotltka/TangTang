<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>EnjoyTrip - 관광지 뉴스</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
</head>
<body data-page="news">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>

  <main class="container py-4">
    <h2 class="page-title">관광지 뉴스</h2>
    <p id="news-updated" class="text-center small text-secondary">
      <c:if test="${not empty lastCollectedAt}">${lastCollectedAt} 수집 · </c:if>원문은 각 언론사 사이트에서 열립니다.
    </p>

    <c:if test="${loginUser.admin}">
      <form action="${root}/news/collect" method="post" class="text-center mb-3"
        onsubmit="const b = this.querySelector('button'); b.disabled = true; b.textContent = '수집 중... (최대 1분)';">
        <button type="submit" class="btn btn-sm btn-outline-secondary">
          뉴스 새로 수집하기 (관리자)
        </button>
      </form>
    </c:if>

    <div id="news-filter" class="d-flex flex-wrap gap-2 justify-content-center mb-4" role="group" aria-label="지역 필터">
      <%-- data-region: 지역마다 색 (theme.css), aria-current: 지금 보고 있는 지역 --%>
      <a href="${root}/news" class="btn btn-sm ${empty region ? 'btn-primary' : 'btn-outline-primary'}" data-region="전체" ${empty region ? 'aria-current="true"' : ''}>전체</a>
      <c:forEach var="r" items="${regions}">
        <c:url var="regionLink" value="/news"><c:param name="region" value="${r}" /></c:url>
        <a href="${regionLink}" class="btn btn-sm ${r == region ? 'btn-primary' : 'btn-outline-primary'}" data-region="${fn:escapeXml(r)}" ${r == region ? 'aria-current="true"' : ''}><c:out value="${r}" /></a>
      </c:forEach>
    </div>

    <div id="news-list" class="row g-3">
      <c:forEach var="news" items="${newsList}">
        <div class="col-md-6 col-lg-4">
          <article class="card h-100 news-card" data-region="${fn:escapeXml(news.region)}">
            <div class="card-body d-flex flex-column">
              <span class="badge text-bg-light border align-self-start mb-2"><c:out value="${news.region}" /></span>
              <h3 class="h6 card-title fw-bold"><c:out value="${news.title}" /></h3>
              <p class="card-text small text-secondary news-summary"><c:out value="${news.summary}" /></p>
              <div class="d-flex justify-content-between align-items-center mt-auto small">
                <span class="text-secondary"><c:out value="${news.source}" /> · ${news.publishDate}</span>
                <c:if test="${fn:startsWith(news.url, 'http://') or fn:startsWith(news.url, 'https://')}">
                  <a href="${fn:escapeXml(news.url)}" class="stretched-link" target="_blank" rel="noopener">원문 보기</a>
                </c:if>
              </div>
            </div>
          </article>
        </div>
      </c:forEach>
      <c:if test="${empty newsList}">
        <div class="col-12"><p class="text-secondary text-center border rounded p-4 mb-0">표시할 뉴스가 없습니다.</p></div>
      </c:if>
    </div>
  </main>

  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
</body>
</html>
