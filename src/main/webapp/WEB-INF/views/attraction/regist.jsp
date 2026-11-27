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

  <main class="container py-4">
    <h2 class="page-title">관광지 등록 <span class="badge text-bg-secondary align-middle fs-6">관리자</span></h2>
    <p class="text-center text-secondary small">등록한 관광지는 지역별 관광지 조회·관광지 검색·여행계획에서 한국관광공사 관광지와 함께 보입니다.</p>

    <div class="row g-4">
      <div class="col-lg-6">
        <form id="regist-form" action="${root}/attraction/regist" method="post">
          <div class="row g-2 mb-2">
            <div class="col-8">
              <label for="title" class="form-label small fw-semibold mb-1">관광지 이름</label>
              <input type="text" id="title" name="title" class="form-control form-control-sm" maxlength="200" required />
            </div>
            <div class="col-4">
              <label for="contentTypeId" class="form-label small fw-semibold mb-1">유형</label>
              <select id="contentTypeId" name="contentTypeId" class="form-select form-select-sm" required>
                <option value="">유형 선택</option>
                <c:forEach var="t" items="${contentTypes}"><option value="${t.key}">${t.value}</option></c:forEach>
              </select>
            </div>
          </div>
          <div class="row g-2 mb-2">
            <div class="col">
              <label for="regist-sido" class="form-label small fw-semibold mb-1">시도</label>
              <select id="regist-sido" name="sido" class="form-select form-select-sm" required></select>
            </div>
            <div class="col">
              <label for="regist-gugun" class="form-label small fw-semibold mb-1">구군</label>
              <select id="regist-gugun" name="gugun" class="form-select form-select-sm" disabled></select>
            </div>
          </div>
          <div class="mb-2">
            <label for="addr" class="form-label small fw-semibold mb-1">주소</label>
            <div class="input-group input-group-sm">
              <input type="text" id="addr" name="addr" class="form-control" maxlength="300" placeholder="지도를 클릭하면 채워져요" />
              <button type="button" id="btn-find-address" class="btn btn-outline-secondary">주소로 위치 찾기</button>
            </div>
          </div>
          <div class="mb-2">
            <span class="form-label small fw-semibold d-block mb-1">위치</span>
            <p id="position-text" class="small text-secondary mb-0">지도를 클릭해 위치를 지정하세요.</p>
            <input type="hidden" name="lat" />
            <input type="hidden" name="lng" />
          </div>
          <div class="row g-2 mb-2">
            <div class="col-6">
              <label for="tel" class="form-label small fw-semibold mb-1">전화번호</label>
              <input type="text" id="tel" name="tel" class="form-control form-control-sm" maxlength="100" />
            </div>
            <div class="col-6">
              <label for="homepage" class="form-label small fw-semibold mb-1">홈페이지</label>
              <input type="url" id="homepage" name="homepage" class="form-control form-control-sm" maxlength="500" placeholder="https://" />
            </div>
          </div>
          <div class="mb-2">
            <label for="image" class="form-label small fw-semibold mb-1">대표 사진 주소</label>
            <input type="url" id="image" name="image" class="form-control form-control-sm" maxlength="500" placeholder="https://" />
          </div>
          <div class="mb-3">
            <label for="overview" class="form-label small fw-semibold mb-1">소개</label>
            <textarea id="overview" name="overview" class="form-control form-control-sm" rows="5" maxlength="5000"></textarea>
          </div>
          <div class="d-flex gap-2 justify-content-end">
            <button type="reset" class="btn btn-outline-secondary btn-sm">초기화</button>
            <button type="submit" class="btn btn-primary btn-sm px-3">등록</button>
          </div>
        </form>
      </div>
      <div class="col-lg-6">
        <div id="map" class="rounded border" style="height: 460px"></div>
      </div>
    </div>

    <h3 class="h5 fw-bold mt-5 mb-3">등록한 관광지 <span class="badge rounded-pill text-bg-light border">${fn:length(adminAttractions)}</span></h3>
    <div class="table-responsive">
      <table class="table table-sm align-middle">
        <thead>
          <tr><th>번호</th><th>이름</th><th>유형</th><th>주소</th><th style="width: 5rem"></th></tr>
        </thead>
        <tbody>
          <c:forEach var="a" items="${adminAttractions}">
            <tr>
              <td>${a.contentId}</td>
              <td><c:out value="${a.title}" /></td>
              <td>${contentTypes[a.contentTypeId]}</td>
              <td class="small text-secondary"><c:out value="${a.addr}" /></td>
              <td>
                <form action="${root}/attraction/delete" method="post" class="delete-attraction-form">
                  <input type="hidden" name="contentId" value="${a.contentId}" />
                  <button type="submit" class="btn btn-sm btn-outline-danger py-0">삭제</button>
                </form>
              </td>
            </tr>
          </c:forEach>
          <c:if test="${empty adminAttractions}">
            <tr><td colspan="5" class="text-secondary text-center py-4">아직 등록한 관광지가 없습니다.</td></tr>
          </c:if>
        </tbody>
      </table>
    </div>
  </main>

  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
  <script src="${root}/assets/js/tourapi.js"></script>
  <script src="${root}/assets/js/attraction-regist.js"></script>
</body>
</html>
