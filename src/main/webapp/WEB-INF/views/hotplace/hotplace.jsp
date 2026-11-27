<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<c:set var="useMap" value="true" />
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>EnjoyTrip - 핫플 자랑하기</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
</head>
<body data-page="hotplace">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>

  <!-- 지도 앱 레이아웃: 왼쪽 패널(핫플 등록 / 등록된 핫플) + 오른쪽 지도(장소 검색이 지도 위에 떠 있음) -->
  <main class="map-app map-app-2col">
    <aside class="app-panel" aria-labelledby="page-title">
      <div class="app-panel-head">
        <h2 id="page-title" class="app-title">나만의 핫플 자랑하기</h2>
        <p class="app-desc mb-0">사진과 함께 나만 아는 장소를 지도에 남겨보세요.</p>
      </div>

      <!-- 검색 결과: 검색하면 이 패널의 나머지 내용 대신 보임 (map-ui.js) -->
      <section id="search-panel" class="search-panel" aria-label="검색 결과" hidden>
        <div id="map-search-head" class="search-panel-head">
          <button type="button" id="map-search-back" class="btn btn-link btn-sm px-0">← 핫플 등록</button>
          <span id="map-search-count" class="search-panel-count" role="status" aria-live="polite"></span>
          <button type="button" id="map-search-clear" class="btn btn-link btn-sm px-0">검색 지우기</button>
        </div>
        <ul id="map-search-list" class="list-group list-group-flush map-search-list"></ul>
      </section>

      <ul class="nav nav-tabs app-tabs" role="tablist">
        <li class="nav-item" role="presentation">
          <button class="nav-link active" id="tab-form" data-bs-toggle="tab" data-bs-target="#pane-form" type="button" role="tab" aria-controls="pane-form" aria-selected="true">핫플 등록</button>
        </li>
        <li class="nav-item" role="presentation">
          <button class="nav-link" id="tab-list" data-bs-toggle="tab" data-bs-target="#pane-list" type="button" role="tab" aria-controls="pane-list" aria-selected="false">
            등록된 핫플 <span id="hotplace-count" class="badge rounded-pill text-bg-light border">0</span>
          </button>
        </li>
      </ul>

      <div class="tab-content app-panel-body">
        <div class="tab-pane fade show active app-panel-pad" id="pane-form" role="tabpanel" aria-labelledby="tab-form" tabindex="0">
          <c:if test="${empty loginUser}">
            <p class="alert alert-light border small py-2">핫플은 로그인한 뒤 등록할 수 있어요. 등록된 핫플은 누구나 볼 수 있어요.</p>
          </c:if>
          <form id="hotplace-form" novalidate>
            <div class="mb-2">
              <label for="photo" class="form-label small fw-semibold mb-1">사진</label>
              <input type="file" id="photo" class="form-control form-control-sm" accept="image/*" required />
              <div class="form-text text-danger mt-1">스마트폰으로 찍은 사진을 올리면 위치와 날짜가 자동으로 채워져요.</div>
              <img id="photo-preview" class="img-fluid rounded mt-2 w-100" alt="선택한 사진 미리보기" hidden />
            </div>
            <div class="mb-2">
              <label for="hp-name" class="form-label small fw-semibold mb-1">핫플 이름</label>
              <input type="text" id="hp-name" class="form-control form-control-sm" maxlength="50" required />
            </div>
            <div class="row g-2 mb-2">
              <div class="col-6">
                <label for="hp-date" class="form-label small fw-semibold mb-1">다녀온 날짜</label>
                <input type="date" id="hp-date" class="form-control form-control-sm" required />
              </div>
              <div class="col-6">
                <label for="hp-type" class="form-label small fw-semibold mb-1">장소 유형</label>
                <select id="hp-type" class="form-select form-select-sm" required>
                  <option value="">장소 유형 선택</option>
                  <c:forEach var="type" items="${hotplaceTypes}"><option value="${type}">${type}</option></c:forEach>
                </select>
              </div>
            </div>
            <div class="mb-2">
              <span class="form-label small fw-semibold d-block mb-1">위치</span>
              <p id="hp-location" class="hp-location small text-secondary mb-0" aria-live="polite">
                지도를 클릭하거나 장소를 검색해 위치를 지정해주세요.
              </p>
            </div>
            <div class="mb-3">
              <label for="hp-desc" class="form-label small fw-semibold mb-1">핫플 상세 설명</label>
              <textarea id="hp-desc" class="form-control form-control-sm" rows="4" maxlength="500" required></textarea>
            </div>
            <div class="d-flex gap-2 justify-content-end">
              <button type="reset" class="btn btn-outline-secondary btn-sm">초기화</button>
              <button type="submit" class="btn btn-primary btn-sm px-3">등록</button>
            </div>
          </form>
        </div>

        <div class="tab-pane fade" id="pane-list" role="tabpanel" aria-labelledby="tab-list" tabindex="0">
          <h3 class="visually-hidden">등록된 핫플</h3>
          <div id="hotplace-list"></div>
        </div>
      </div>
    </aside>

    <div class="app-map">
      <!-- 지도 위쪽 가운데: 검색창 + '이 지도에서 다시 찾기' (세 페이지 공통) -->
      <div class="map-top">
        <section class="map-search" aria-label="장소 검색">
          <form id="map-search-form" class="map-search-form" role="search">
            <svg class="map-search-icon" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path d="M11.742 10.344a6.5 6.5 0 1 0-1.397 1.398h-.001q.044.06.098.115l3.85 3.85a1 1 0 0 0 1.415-1.414l-3.85-3.85a1 1 0 0 0-.115-.1zM12 6.5a5.5 5.5 0 1 1-11 0 5.5 5.5 0 0 1 11 0"/></svg>
            <input type="search" id="map-search-input" class="form-control" placeholder="핫플 위치 찾기 (가게·장소 이름)" aria-label="장소 검색" autocomplete="off" required />
            <button type="submit" class="btn btn-primary btn-sm">찾기</button>
          </form>
        </section>
        <!-- 검색 결과를 닫아 둔 동안 다시 여는 버튼 -->
        <button type="button" id="map-search-toggle" class="map-results-btn" aria-controls="search-panel" hidden></button>
        <button type="button" id="btn-search-here" class="map-float-btn" hidden>
          <span aria-hidden="true">↻</span> 이 지도에서 다시 찾기
        </button>
      </div>

      <div id="map"></div>

      <!-- 지도에 표시되는 것 설명 (페이지 스크립트에서 채움) -->
      <ul id="map-legend" class="map-legend-float map-legend list-unstyled small" aria-label="지도 표시 설명"></ul>
    </div>
  </main>

  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
  <%@ include file="/WEB-INF/views/include/map-scripts.jspf" %>
  <script src="${root}/assets/js/hotplace.js"></script>
</body>
</html>
