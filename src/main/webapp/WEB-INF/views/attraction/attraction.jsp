<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<c:set var="useMap" value="true" />
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>EnjoyTrip - 지역별 관광지</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
</head>
<body data-page="attraction">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>

  <!-- 지도 앱 레이아웃: 왼쪽 패널(검색 · 목록/사진) + 오른쪽 지도 -->
  <main class="map-app map-app-2col">
    <aside class="app-panel" aria-labelledby="page-title">
      <div class="app-panel-head">
        <h2 id="page-title" class="app-title">지역별 관광정보</h2>
        <p class="app-desc">지도를 움직이거나 지역을 골라 관광지를 찾아보세요.</p>

        <form id="search-form" class="row g-2" novalidate>
          <div class="col">
            <label for="sido" class="visually-hidden">시도</label>
            <select id="sido" class="form-select form-select-sm" required></select>
          </div>
          <div class="col">
            <label for="gugun" class="visually-hidden">구군</label>
            <select id="gugun" class="form-select form-select-sm" disabled>
              <option value="">구군 전체</option>
            </select>
          </div>
          <div class="col-auto">
            <button type="submit" id="btn-search" class="btn btn-primary btn-sm px-3">지역 조회</button>
          </div>
        </form>

        <!-- 콘텐츠 유형 버튼: 여러 개를 함께 고를 수 있고, 아무것도 고르지 않으면 전체 -->
        <div id="type-filter" class="type-filter mt-2" role="group" aria-label="콘텐츠 유형 골라 보기"></div>

        <p id="result-summary" class="small text-secondary mt-2 mb-0" role="status" aria-live="polite">지도 주변 관광지를 불러오는 중...</p>
      </div>

      <!-- 검색 결과: 검색하면 이 패널의 나머지 내용 대신 보임 (map-ui.js) -->
      <section id="search-panel" class="search-panel" aria-label="검색 결과" hidden>
        <div id="map-search-head" class="search-panel-head">
          <button type="button" id="map-search-back" class="btn btn-link btn-sm px-0">← 관광지 목록</button>
          <span id="map-search-count" class="search-panel-count" role="status" aria-live="polite"></span>
          <button type="button" id="map-search-clear" class="btn btn-link btn-sm px-0">검색 지우기</button>
        </div>
        <ul id="map-search-list" class="list-group list-group-flush map-search-list"></ul>
      </section>

      <ul class="nav nav-tabs app-tabs" role="tablist">
        <li class="nav-item" role="presentation">
          <button class="nav-link active" id="tab-list" data-bs-toggle="tab" data-bs-target="#pane-list" type="button" role="tab" aria-controls="pane-list" aria-selected="true">
            관광지 목록 <span id="list-count" class="badge rounded-pill text-bg-light border"></span>
          </button>
        </li>
        <li class="nav-item" role="presentation">
          <button class="nav-link" id="tab-gallery" data-bs-toggle="tab" data-bs-target="#pane-gallery" type="button" role="tab" aria-controls="pane-gallery" aria-selected="false">
            추천 사진
          </button>
        </li>
      </ul>

      <div class="tab-content app-panel-body">
        <div class="tab-pane fade show active" id="pane-list" role="tabpanel" aria-labelledby="tab-list" tabindex="0">
          <div id="result-list" class="list-group list-group-flush result-list"></div>
        </div>
        <div class="tab-pane fade p-2" id="pane-gallery" role="tabpanel" aria-labelledby="tab-gallery" tabindex="0">
          <section id="gallery" aria-labelledby="gallery-title">
            <h3 id="gallery-title" class="h6 fw-bold mb-2">추천 사진</h3>
            <p id="gallery-empty" class="small text-secondary mb-0">관광지를 조회하면 그 지역의 한국관광공사 추천 사진이 나와요.</p>
            <div id="gallery-list" class="row g-2"></div>
            <p class="small text-secondary mt-2 mb-0">사진 출처: 한국관광공사 관광사진 갤러리 · 사진을 누르면 크게 볼 수 있어요</p>
          </section>
        </div>
      </div>
    </aside>

    <div class="app-map">
      <!-- 지도 위쪽 가운데: 검색창 + '이 지도에서 다시 찾기' (세 페이지 공통) -->
      <div class="map-top">
        <section class="map-search" aria-label="관광지 검색">
          <form id="map-search-form" class="map-search-form" role="search">
            <svg class="map-search-icon" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path d="M11.742 10.344a6.5 6.5 0 1 0-1.397 1.398h-.001q.044.06.098.115l3.85 3.85a1 1 0 0 0 1.415-1.414l-3.85-3.85a1 1 0 0 0-.115-.1zM12 6.5a5.5 5.5 0 1 1-11 0 5.5 5.5 0 0 1 11 0"/></svg>
            <input type="search" id="map-search-input" class="form-control" placeholder="관광지 이름으로 찾기 (예: 경복궁)" aria-label="관광지 검색" autocomplete="off" required />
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
  </main>

  <!-- 여행계획에 담았을 때 알림 -->
  <div class="toast-container position-fixed bottom-0 end-0 p-3">
    <div id="plan-toast" class="toast" role="status" aria-live="polite" aria-atomic="true">
      <div class="d-flex">
        <div class="toast-body">
          <span id="plan-toast-message"></span>
          <a id="plan-toast-link" class="fw-semibold ms-1">여행계획 보기 →</a>
        </div>
        <button type="button" class="btn-close me-2 m-auto" data-bs-dismiss="toast" aria-label="알림 닫기"></button>
      </div>
    </div>
  </div>

  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
  <%@ include file="/WEB-INF/views/include/map-scripts.jspf" %>
  <script src="${root}/assets/js/attraction.js?v=20261127-1"></script>
</body>
</html>
