<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>EnjoyTrip - ${boardTitle}</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
</head>
<body data-page="board-list">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>

  <main class="container py-4">
    <h2 class="page-title" id="board-title">${boardTitle}</h2>

    <div class="d-flex flex-wrap gap-2 justify-content-between mb-3">
      <c:choose>
        <c:when test="${canWrite}">
          <a href="${root}/board/write?type=${boardType}" id="btn-write" class="btn btn-outline-primary">글쓰기</a>
        </c:when>
        <c:when test="${boardType == 'board'}">
          <a href="${root}/board/write" id="btn-write" class="btn btn-outline-primary" data-login-required="로그인 후 글을 쓸 수 있습니다.">글쓰기</a>
        </c:when>
        <c:otherwise><span></span></c:otherwise>
      </c:choose>
      <form id="board-search-form" action="${root}/board/list" method="get" class="d-flex gap-2">
        <c:if test="${boardType == 'notice'}"><input type="hidden" name="type" value="notice" /></c:if>
        <label for="search-key" class="visually-hidden">검색 조건</label>
        <select id="search-key" name="key" class="form-select w-auto">
          <option value="title" ${key == 'title' ? 'selected' : ''}>제목</option>
          <option value="writer" ${key == 'writer' ? 'selected' : ''}>작성자</option>
        </select>
        <input type="search" id="search-word" name="word" class="form-control" placeholder="검색어" aria-label="검색어"
          value="${fn:escapeXml(word)}" maxlength="50" />
        <button type="submit" class="btn btn-dark text-nowrap">검색</button>
      </form>
    </div>

    <div class="table-responsive">
      <table class="table table-hover text-center align-middle">
        <thead>
          <tr>
            <th scope="col" style="width: 5rem">글번호</th>
            <th scope="col">제목</th>
            <th scope="col" style="width: 8rem">작성자</th>
            <th scope="col" class="d-none d-md-table-cell" style="width: 5rem">조회수</th>
            <th scope="col" class="d-none d-md-table-cell" style="width: 8rem">작성일</th>
          </tr>
        </thead>
        <tbody id="board-list">
          <c:forEach var="a" items="${page.list}">
            <tr>
              <td>${a.articleNo}</td>
              <td class="text-start"><a href="${root}/board/view?no=${a.articleNo}" class="link-dark text-decoration-none"><c:out value="${a.subject}" /></a><c:if test="${a.commentCount > 0}"><span class="text-primary small fw-semibold ms-1" title="댓글 ${a.commentCount}개">[${a.commentCount}]</span></c:if></td>
              <td><c:out value="${a.memberName}" /></td>
              <td class="d-none d-md-table-cell">${a.hit}</td>
              <td class="d-none d-md-table-cell">${a.registerDate}</td>
            </tr>
          </c:forEach>
          <c:if test="${empty page.list}">
            <tr><td colspan="5" class="text-secondary py-5">${not empty word ? '검색 결과가 없습니다.' : '등록된 글이 없습니다.'}</td></tr>
          </c:if>
        </tbody>
      </table>
    </div>

    <%-- 페이지 링크에 공지사항 구분(type)과 검색어를 유지 (뒤로 가기 시 같은 목록) --%>
    <nav aria-label="페이지 이동">
      <ul id="pagination" class="pagination justify-content-center">
        <c:forEach var="p" begin="${page.startPage - 1}" end="${page.endPage + 1}">
          <c:url var="pageLink" value="/board/list">
            <c:param name="page" value="${p == page.startPage - 1 ? page.currentPage - 1 : (p == page.endPage + 1 ? page.currentPage + 1 : p)}" />
            <c:if test="${boardType == 'notice'}"><c:param name="type" value="notice" /></c:if>
            <c:if test="${not empty word}"><c:param name="key" value="${key}" /><c:param name="word" value="${word}" /></c:if>
          </c:url>
          <c:choose>
            <c:when test="${p == page.startPage - 1}">
              <li class="page-item${page.first ? ' disabled' : ''}"><a class="page-link" href="${pageLink}" aria-label="이전 페이지">&laquo;</a></li>
            </c:when>
            <c:when test="${p == page.endPage + 1}">
              <li class="page-item${page.last ? ' disabled' : ''}"><a class="page-link" href="${pageLink}" aria-label="다음 페이지">&raquo;</a></li>
            </c:when>
            <c:otherwise>
              <li class="page-item${p == page.currentPage ? ' active' : ''}">
                <a class="page-link" href="${pageLink}" ${p == page.currentPage ? 'aria-current="page"' : ''}>${p}</a>
              </li>
            </c:otherwise>
          </c:choose>
        </c:forEach>
      </ul>
    </nav>
  </main>

  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
  <script src="${root}/assets/js/board.js"></script>
</body>
</html>
