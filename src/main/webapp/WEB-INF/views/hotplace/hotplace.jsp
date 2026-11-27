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
            <p class="et-notice"><svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 8h.01M11 12h1v4h1"/></svg>핫플은 로그인한 뒤 등록할 수 있어요. 등록된 핫플은 누구나 볼 수 있어요.</p>
          </c:if>
          <form id="hotplace-form" class="et-form" novalidate>
            <section class="et-section">
              <div class="et-section-head"><span class="et-step">1</span><h3>사진</h3></div>
              <label class="et-dropzone" for="photo">
                <input type="file" id="photo" accept="image/*" required />
                <span class="et-dropzone-empty">
                  <span class="et-dropzone-icon" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M4 8h3l2-3h6l2 3h3v11H4V8z"/><circle cx="12" cy="13" r="3.5"/></svg></span>
                  <strong>사진을 끌어다 놓거나 눌러서 고르세요</strong>
                  <small>스마트폰으로 찍은 사진이면 위치와 날짜가 자동으로 채워져요</small>
                </span>
                <img id="photo-preview" alt="선택한 사진 미리보기" hidden />
                <span class="et-dropzone-change" aria-hidden="true">사진 바꾸기</span>
              </label>
            </section>
            <section class="et-section">
              <div class="et-section-head"><span class="et-step">2</span><h3>어떤 곳인가요?</h3></div>
              <div class="mb-3">
                <label for="hp-name" class="form-label">핫플 이름</label>
                <input type="text" id="hp-name" class="form-control" maxlength="50" placeholder="예: 골목 끝 작은 카페" required />
              </div>
              <div class="row g-2 mb-3">
                <div class="col-6">
                  <label for="hp-date" class="form-label">다녀온 날짜</label>
                  <input type="date" id="hp-date" class="form-control" required />
                </div>
                <div class="col-6">
                  <label for="hp-type" class="form-label">장소 유형</label>
                  <select id="hp-type" class="form-select" required>
                    <option value="">선택</option>
                    <c:forEach var="type" items="${hotplaceTypes}"><option value="${type}">${type}</option></c:forEach>
                  </select>
                </div>
              </div>
              <label for="hp-desc" class="form-label">소개</label>
              <textarea id="hp-desc" class="form-control" rows="4" maxlength="500" placeholder="어떤 점이 좋았는지 들려주세요." required></textarea>
            </section>
            <section class="et-section">
              <div class="et-section-head"><span class="et-step">3</span><h3>위치</h3><small>지도를 클릭하거나 위쪽에서 검색</small></div>
              <p id="hp-location" class="et-location" aria-live="polite">지도를 클릭하거나 장소를 검색해 위치를 지정해주세요.</p>
            </section>
            <div class="et-actions">
              <button type="reset" class="btn-ghost">초기화</button>
              <button type="submit" class="btn btn-primary">핫플 등록하기</button>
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
  <script src="${root}/assets/js/hotplace.js?v=20261127-2"></script>
</body>
</html>
