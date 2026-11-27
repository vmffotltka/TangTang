<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<c:set var="useMap" value="true" />
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>EnjoyTrip - 관광지 등록</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
</head>
<body data-page="attraction-regist">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>

  <main class="et-page container">
    <header class="et-page-head">
      <span class="et-eyebrow">관리자 전용</span>
      <h1>관광지 등록</h1>
      <p>등록한 관광지는 지역별 관광지·관광지 검색·여행계획에서 한국관광공사 관광지와 함께 보여요.</p>
    </header>

    <div class="et-regist">
      <form id="regist-form" class="et-card et-form" action="${root}/attraction/regist" method="post">
        <section class="et-section">
          <div class="et-section-head"><span class="et-step">1</span><h3>기본 정보</h3></div>
          <div class="row g-2">
            <div class="col-sm-8">
              <label for="title" class="form-label">관광지 이름</label>
              <input type="text" id="title" name="title" class="form-control" maxlength="200" placeholder="예: 해운대 블루라인파크" required />
            </div>
            <div class="col-sm-4">
              <label for="contentTypeId" class="form-label">유형</label>
              <select id="contentTypeId" name="contentTypeId" class="form-select" required>
                <option value="">선택</option>
                <c:forEach var="t" items="${contentTypes}"><option value="${t.key}">${t.value}</option></c:forEach>
              </select>
            </div>
          </div>
        </section>

        <section class="et-section">
          <div class="et-section-head"><span class="et-step">2</span><h3>위치</h3><small>오른쪽 지도를 클릭하면 주소가 채워져요</small></div>
          <div class="row g-2 mb-3">
            <div class="col">
              <label for="regist-sido" class="form-label">시도</label>
              <select id="regist-sido" name="sido" class="form-select" required></select>
            </div>
            <div class="col">
              <label for="regist-gugun" class="form-label">구군</label>
              <select id="regist-gugun" name="gugun" class="form-select" disabled></select>
            </div>
          </div>
          <label for="addr" class="form-label">주소</label>
          <div class="et-input-action mb-3">
            <input type="text" id="addr" name="addr" class="form-control" maxlength="300" placeholder="지도를 클릭하거나 주소를 입력하세요" />
            <button type="button" id="btn-find-address" class="btn btn-light">주소로 찾기</button>
          </div>
          <p id="position-text" class="et-location">지도를 클릭해 위치를 지정하세요.</p>
          <input type="hidden" name="lat" />
          <input type="hidden" name="lng" />
        </section>

        <section class="et-section">
          <div class="et-section-head"><span class="et-step">3</span><h3>추가 정보</h3><small>선택</small></div>
          <div class="row g-2 mb-3">
            <div class="col-sm-6">
              <label for="tel" class="form-label">전화번호</label>
              <input type="text" id="tel" name="tel" class="form-control" maxlength="100" placeholder="051-000-0000" />
            </div>
            <div class="col-sm-6">
              <label for="homepage" class="form-label">홈페이지</label>
              <input type="url" id="homepage" name="homepage" class="form-control" maxlength="500" placeholder="https://" />
            </div>
          </div>
          <div class="mb-3">
            <label for="image" class="form-label">대표 사진 주소</label>
            <input type="url" id="image" name="image" class="form-control" maxlength="500" placeholder="https://" />
          </div>
          <label for="overview" class="form-label">소개</label>
          <textarea id="overview" name="overview" class="form-control" rows="5" maxlength="5000" placeholder="방문객에게 보여 줄 소개 글을 적어 주세요."></textarea>
        </section>

        <div class="et-actions">
          <button type="reset" class="btn-ghost">초기화</button>
          <button type="submit" class="btn btn-primary">관광지 등록하기</button>
        </div>
      </form>

      <div class="et-card et-map-card">
        <div class="et-map-head"><strong>지도에서 위치 지정</strong><small>클릭한 곳에 핀이 꽂혀요</small></div>
        <div id="map"></div>
      </div>
    </div>

    <section class="et-registered" aria-labelledby="registered-title">
      <h2 id="registered-title">등록한 관광지 <span class="et-count">${fn:length(adminAttractions)}</span></h2>
      <c:choose>
        <c:when test="${empty adminAttractions}">
          <div class="et-empty">
            <span class="et-empty-icon" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M12 21s-7-6.2-7-11.5A7 7 0 0 1 19 9.5C19 14.8 12 21 12 21z"/><circle cx="12" cy="9.5" r="2.5"/></svg></span>
            <strong>아직 등록한 관광지가 없어요</strong>위에서 첫 관광지를 등록해 보세요.
          </div>
        </c:when>
        <c:otherwise>
          <div class="et-registered-grid">
            <c:forEach var="a" items="${adminAttractions}">
              <article class="et-registered-item">
                <span class="et-type-badge">${contentTypes[a.contentTypeId]}</span>
                <h3><c:out value="${a.title}" /></h3>
                <p><c:out value="${a.addr}" /></p>
                <div class="et-registered-foot">
                  <small>#${a.contentId}</small>
                  <form action="${root}/attraction/delete" method="post" class="delete-attraction-form">
                    <input type="hidden" name="contentId" value="${a.contentId}" />
                    <button type="submit" class="btn-ghost btn-ghost-danger">삭제</button>
                  </form>
                </div>
              </article>
            </c:forEach>
          </div>
        </c:otherwise>
      </c:choose>
    </section>
  </main>

  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
  <script src="${root}/assets/js/tourapi.js"></script>
  <script src="${root}/assets/js/attraction-regist.js?v=20261127-2"></script>
</body>
</html>
