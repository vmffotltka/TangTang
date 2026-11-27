<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<c:set var="useMap" value="true" />
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>EnjoyTrip - 전기차 충전소</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
</head>
<body data-page="charger">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>

  <!-- 지도 앱 레이아웃: 왼쪽 패널(지역 · 충전소 목록) + 오른쪽 지도 -->
  <main class="map-app map-app-2col">
    <aside class="app-panel" aria-labelledby="page-title">
      <div class="app-panel-head">
        <h2 id="page-title" class="app-title">전기차 충전소</h2>
        <p class="app-desc">여행지 주변 충전소의 위치와 지금 충전할 수 있는 충전기를 확인하세요.</p>

        <form id="charger-form" class="row g-2" novalidate>
          <div class="col">
            <label for="charger-sido" class="visually-hidden">시도</label>
            <select id="charger-sido" class="form-select form-select-sm"></select>
          </div>
          <div class="col">
            <label for="charger-gugun" class="visually-hidden">구군</label>
            <select id="charger-gugun" class="form-select form-select-sm" disabled></select>
          </div>
          <div class="col-auto">
            <button type="submit" id="btn-charger-search" class="btn btn-primary btn-sm px-3">조회</button>
          </div>
        </form>
        <div class="form-check form-switch mt-2">
          <input class="form-check-input" type="checkbox" role="switch" id="only-available" />
          <label class="form-check-label small" for="only-available">지금 충전할 수 있는 곳만</label>
        </div>
        <p id="charger-summary" class="small text-secondary mt-2 mb-0" role="status" aria-live="polite">지도 중심 지역의 충전소를 불러오는 중...</p>
      </div>

      <div class="app-panel-body">
        <h3 class="h6 fw-bold px-3 pt-2 mb-1">충전소 목록 <span id="charger-count" class="badge rounded-pill text-bg-light border">0</span></h3>
        <div id="charger-list" class="list-group list-group-flush result-list">
          <p class="small text-secondary text-center p-4 mb-0">충전소를 불러오면 여기에 목록이 나와요.<br />지도를 옮기거나 시도·구군을 골라 다른 지역도 찾아보세요.</p>
        </div>
      </div>
    </aside>

    <div class="app-map">
      <div class="map-top">
        <button type="button" id="btn-search-here" class="map-float-btn" hidden>
          <span aria-hidden="true">↻</span> 이 지도에서 다시 찾기
        </button>
      </div>
      <div id="map"></div>
      <ul class="map-legend-float map-legend list-unstyled small" aria-label="지도 표시 설명">
        <li><span class="type-icon" style="--type-color:#2e7d32;--type-size:18px" aria-hidden="true"></span><span>충전 가능한 충전기가 있는 곳</span></li>
        <li><span class="type-icon" style="--type-color:#78909c;--type-size:18px" aria-hidden="true"></span><span>모두 사용 중·점검 중</span></li>
        <li><span class="legend-cluster" style="background:rgba(46,125,50,.88)" aria-hidden="true">12</span><span>가까운 충전소 묶음 (누르면 확대)</span></li>
      </ul>
    </div>
  </main>

  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
  <script src="${root}/assets/js/tourapi.js"></script>
  <script src="${root}/assets/js/charger-layer.js"></script>
  <script src="${root}/assets/js/charger.js"></script>
</body>
</html>
