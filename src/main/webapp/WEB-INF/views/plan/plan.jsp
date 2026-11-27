<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<c:set var="useMap" value="true" />
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>EnjoyTrip - 나의 여행계획</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
</head>
<body data-page="plan">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>

  <!-- 지도 앱 레이아웃: 왼쪽(검색·여행지 목록) | 지도 | 오른쪽(일정·날씨·저장 목록) -->
  <main class="map-app map-app-3col">
    <aside class="app-panel plan-panel" aria-labelledby="page-title">
      <div class="app-panel-head">
        <h2 id="page-title" class="app-title">나의 여행계획</h2>
        <p class="app-desc">지도 위 검색창이나 주변 관광지에서 여행지를 담고, 순서를 바꿔 동선을 짜보세요.</p>
      </div>

      <!-- 검색 결과: 검색하면 이 패널의 나머지 내용 대신 보임 (map-ui.js) -->
      <section id="search-panel" class="search-panel" aria-label="검색 결과" hidden>
        <div id="map-search-head" class="search-panel-head">
          <button type="button" id="map-search-back" class="btn btn-link btn-sm px-0">← 여행지 목록</button>
          <span id="map-search-count" class="search-panel-count" role="status" aria-live="polite"></span>
          <button type="button" id="map-search-clear" class="btn btn-link btn-sm px-0">검색 지우기</button>
        </div>
        <ul id="map-search-list" class="list-group list-group-flush map-search-list"></ul>
      </section>

      <!-- 여행지 목록 (드래그앤드롭으로 순서 변경) -->
      <div class="app-panel-body app-panel-pad">
        <div class="d-flex justify-content-between align-items-center mb-1">
          <h3 class="h6 fw-bold mb-0">여행지 목록</h3>
          <button type="button" class="btn-ghost btn-ghost-sm" data-action="reset-plan">초기화</button>
        </div>
        <p class="small text-secondary mb-2">끌어서 놓거나 ▲▼ 버튼으로 순서를 바꿀 수 있어요.</p>
        <dl id="route-summary" class="route-summary small mb-2" hidden></dl>
        <div id="plan-empty" class="et-empty">
          <span class="et-empty-icon" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M9 4 3 6v14l6-2 6 2 6-2V4l-6 2-6-2zM9 4v14M15 6v14"/></svg></span>
          <strong>아직 담은 여행지가 없어요</strong>지도 위 검색창에서 관광지를 찾아 담아 보세요.
          <a class="et-empty-cta" href="${root}/worldcup">어디 갈지 모르겠다면? 여행지 월드컵으로 코스 추천받기 →</a>
        </div>
        <ol id="plan-list" class="list-group mb-0"></ol>
      </div>
    </aside>

    <div class="app-map">
      <!-- 지도 위쪽 가운데: 검색창 + '이 지도에서 다시 찾기' (세 페이지 공통) -->
      <div class="map-top">
        <section class="map-search" aria-label="관광지 검색">
          <form id="map-search-form" class="map-search-form" role="search">
            <svg class="map-search-icon" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path d="M11.742 10.344a6.5 6.5 0 1 0-1.397 1.398h-.001q.044.06.098.115l3.85 3.85a1 1 0 0 0 1.415-1.414l-3.85-3.85a1 1 0 0 0-.115-.1zM12 6.5a5.5 5.5 0 1 1-11 0 5.5 5.5 0 0 1 11 0"/></svg>
            <input type="search" id="map-search-input" class="form-control" placeholder="여행지로 담을 관광지 찾기 (예: 해운대)" aria-label="관광지 검색" autocomplete="off" required />
            <button type="submit" class="btn btn-primary btn-sm">검색</button>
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

    <aside class="app-panel app-panel-side" aria-label="일정 정보">
      <ul class="nav nav-tabs app-tabs" role="tablist">
        <li class="nav-item" role="presentation">
          <button class="nav-link active" id="tab-form" data-bs-toggle="tab" data-bs-target="#pane-form" type="button" role="tab" aria-controls="pane-form" aria-selected="true">일정 정보</button>
        </li>
        <li class="nav-item" role="presentation">
          <button class="nav-link" id="tab-weather" data-bs-toggle="tab" data-bs-target="#pane-weather" type="button" role="tab" aria-controls="pane-weather" aria-selected="false">날씨·일출일몰</button>
        </li>
        <li class="nav-item" role="presentation">
          <button class="nav-link" id="tab-chargers" data-bs-toggle="tab" data-bs-target="#pane-chargers" type="button" role="tab" aria-controls="pane-chargers" aria-selected="false">충전소</button>
        </li>
        <li class="nav-item" role="presentation">
          <button class="nav-link" id="tab-saved" data-bs-toggle="tab" data-bs-target="#pane-saved" type="button" role="tab" aria-controls="pane-saved" aria-selected="false">
            저장 목록 <span id="saved-count" class="badge rounded-pill text-bg-light border">0</span>
          </button>
        </li>
      </ul>

      <div class="tab-content app-panel-body">
        <div class="tab-pane fade show active app-panel-pad" id="pane-form" role="tabpanel" aria-labelledby="tab-form" tabindex="0">
          <div id="share-banner" class="et-notice" role="status" hidden>
            공유받은 여행계획을 불러왔어요. 내용을 확인하고 <strong>일정 저장</strong>을 누르면 내 여행계획으로 저장됩니다.
          </div>
          <c:if test="${empty loginUser}">
            <p class="et-notice"><svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 8h.01M11 12h1v4h1"/></svg>여행계획은 로그인한 뒤 저장할 수 있어요. 작성 중인 내용은 이 브라우저에 남아 있어요.</p>
          </c:if>
          <form id="plan-form" class="et-form" novalidate>
            <div class="mb-2">
              <label for="plan-title" class="form-label">여행 제목</label>
              <input type="text" id="plan-title" class="form-control" maxlength="50" placeholder="예: 부산 바다 여행" required />
            </div>
            <div class="row g-2 mb-2">
              <div class="col-6">
                <label for="start-date" class="form-label">출발일</label>
                <input type="date" id="start-date" class="form-control" required />
              </div>
              <div class="col-6">
                <label for="end-date" class="form-label">도착일</label>
                <input type="date" id="end-date" class="form-control" required />
              </div>
            </div>
            <div class="mb-2">
              <label for="budget" class="form-label">예상 경비 (원)</label>
              <input type="number" id="budget" class="form-control" min="0" step="1000" placeholder="0" />
            </div>
            <div class="mb-3">
              <label for="memo" class="form-label">상세 계획</label>
              <textarea id="memo" class="form-control" rows="6" maxlength="1000" placeholder="교통편, 준비물, 일정별 메모 등"></textarea>
            </div>
            <div class="et-actions">
              <button type="button" class="btn-ghost" data-action="reset-plan">초기화</button>
              <button type="submit" id="btn-save-plan" class="btn btn-primary">일정 저장</button>
            </div>
          </form>
        </div>

        <div class="tab-pane fade app-panel-pad" id="pane-weather" role="tabpanel" aria-labelledby="tab-weather" tabindex="0">
          <section id="plan-weather" aria-labelledby="plan-weather-title">
            <h3 id="plan-weather-title" class="visually-hidden">일차별 날씨 · 일출/일몰</h3>
            <div id="plan-weather-empty" class="et-empty">
              <span class="et-empty-icon" aria-hidden="true"><svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/></svg></span>
              여행지를 추가하면 일차별 날씨와 일출·일몰 시각이 보여요.
            </div>
            <div id="plan-weather-list" class="plan-weather-list"></div>
            <p class="small text-secondary mt-2 mb-0">
              각 일차의 첫 여행지 기준입니다. 기상청 단기예보는 오늘부터 3일 뒤까지만 제공되고, 일출·일몰(한국천문연구원)은 모든 날짜를 볼 수 있어요.
            </p>
          </section>
        </div>

        <div class="tab-pane fade app-panel-pad" id="pane-chargers" role="tabpanel" aria-labelledby="tab-chargers" tabindex="0">
          <section id="route-chargers" aria-labelledby="route-chargers-title">
            <h3 id="route-chargers-title" class="visually-hidden">여행지 주변 전기차 충전소</h3>
            <div id="route-charger-list" class="d-grid gap-2"></div>
            <p class="small text-secondary mt-2 mb-0">
              저장한 여행계획의 여행지마다 반경 2km 안 충전소를 가까운 순으로 3곳씩 보여줘요. 지금 충전할 수 있는 곳이 먼저 나와요.
              (한국환경공단 충전소 정보를 DB 에 저장해 두고 조회합니다)
            </p>
          </section>
        </div>

        <div class="tab-pane fade app-panel-pad" id="pane-saved" role="tabpanel" aria-labelledby="tab-saved" tabindex="0">
          <h3 class="visually-hidden">저장한 여행계획</h3>
          <p id="saved-plans-banner" class="et-notice et-notice-success" role="status" hidden>
            <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12l5 5 9-10"/></svg>
            <span>여행지 월드컵에서 만든 코스를 저장했어요. <strong>불러오기</strong>를 누르면 지도에서 동선과 일차별 일정을 볼 수 있어요.</span>
          </p>
          <div id="saved-plans" class="d-grid gap-2"></div>
        </div>
      </div>
    </aside>
  </main>

  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
  <%@ include file="/WEB-INF/views/include/map-scripts.jspf" %>
  <script src="${root}/assets/js/plan.js?v=20261127-2"></script>
</body>
</html>
