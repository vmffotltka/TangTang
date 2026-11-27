<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<%-- 컨트롤러 오류(errorStatus/errorMessage, MvcExceptionHandler) 또는 web.xml error-page(404/500)
     isErrorPage 를 쓰지 않음: Spring 이 넣는 오류 속성을 보고 Jasper 가 상태 코드를 500 으로 바꿔버림 --%>
<c:set var="status" value="${not empty errorStatus ? errorStatus : pageContext.errorData.statusCode}" />
<c:set var="message" value="${not empty errorMessage ? errorMessage : (status == 404 ? '요청한 페이지를 찾을 수 없습니다.' : '요청을 처리하지 못했습니다. 잠시 후 다시 시도해주세요.')}" />
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>EnjoyTrip - 오류</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
</head>
<body data-page="error">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>

  <main class="container py-5 text-center">
    <p class="display-6 fw-bold text-secondary mb-2">${status}</p>
    <p class="lead mb-4"><c:out value="${message}" /></p>
    <div class="d-flex gap-2 justify-content-center">
      <button type="button" class="btn btn-outline-secondary" onclick="history.back()">이전 페이지</button>
      <a href="${root}/" class="btn btn-primary">메인으로</a>
    </div>
  </main>

  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
</body>
</html>
