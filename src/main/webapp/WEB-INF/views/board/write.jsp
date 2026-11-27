<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<%-- 작성/수정 공용: article 이 있으면 수정 --%>
<c:set var="isModify" value="${not empty article}" />
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>EnjoyTrip - ${boardTitle} ${isModify ? '수정' : '글쓰기'}</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
</head>
<body data-page="board-write">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>

  <main class="container py-4" style="max-width: 800px">
    <h2 class="page-title" id="board-title">${boardTitle}${isModify ? ' 수정' : ''}</h2>

    <form id="write-form" action="${root}/board/${isModify ? 'modify' : 'write'}" method="post">
      <c:choose>
        <c:when test="${isModify}"><input type="hidden" name="no" value="${article.articleNo}" /></c:when>
        <c:otherwise><input type="hidden" name="type" value="${boardType}" /></c:otherwise>
      </c:choose>
      <div class="mb-3">
        <label for="writer" class="form-label">작성자 ID</label>
        <input type="text" id="writer" class="form-control" value="${fn:escapeXml(loginUser.memberId)}" readonly />
      </div>
      <div class="mb-3">
        <label for="title" class="form-label">제목</label>
        <input type="text" id="title" name="subject" class="form-control" maxlength="100" required
          value="${fn:escapeXml(article.subject)}" />
      </div>
      <div class="mb-3">
        <label for="content" class="form-label">내용</label>
        <textarea id="content" name="content" class="form-control" rows="10" maxlength="10000" required><c:out value="${article.content}" /></textarea>
      </div>
      <div class="d-flex gap-2 justify-content-center">
        <button type="submit" id="btn-submit" class="btn btn-outline-primary">${isModify ? '글수정' : '글작성'}</button>
        <button type="reset" class="btn btn-outline-danger">초기화</button>
      </div>
    </form>
  </main>

  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
  <script src="${root}/assets/js/board.js"></script>
</body>
</html>
