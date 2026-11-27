<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>EnjoyTrip - ${boardTitle}</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
</head>
<body data-page="board-view">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>

  <main class="container py-4" style="max-width: 800px">
    <h2 class="page-title" id="board-title">${boardTitle}</h2>

    <article id="article">
      <h3 class="h4 fw-bold"><c:out value="${article.subject}" /></h3>
      <div class="d-flex flex-wrap gap-3 small text-secondary border-bottom pb-2 mb-3">
        <span>작성자 <c:out value="${article.memberName}" /> (<c:out value="${article.memberId}" />)</span>
        <span>작성일 ${article.registerTimeText}</span>
        <c:if test="${article.modified}"><span>수정일 ${article.updateTimeText}</span></c:if>
        <span>조회수 ${article.hit}</span>
      </div>
      <div class="article-content"><c:out value="${article.content}" /></div>
    </article>

    <div class="d-flex gap-2 justify-content-end mt-4">
      <a href="${root}/board/list${article.notice ? '?type=notice' : ''}" id="btn-list" class="btn btn-outline-primary">글목록</a>
      <c:if test="${isWriter}">
        <a href="${root}/board/modify?no=${article.articleNo}" id="btn-modify" class="btn btn-outline-success">글수정</a>
      </c:if>
      <c:if test="${canDelete}">
        <form id="delete-form" action="${root}/board/delete" method="post" class="d-inline">
          <input type="hidden" name="no" value="${article.articleNo}" />
          <button type="submit" id="btn-delete" class="btn btn-outline-danger">글삭제</button>
        </form>
      </c:if>
    </div>

    <%-- 댓글 (board_comment) - 여행정보공유 글에만 --%>
    <c:if test="${not article.notice}">
      <section id="comments" class="mt-5" aria-labelledby="comments-title">
        <h3 id="comments-title" class="h6 fw-bold border-bottom pb-2">댓글 <span class="text-primary">${fn:length(comments)}</span></h3>

        <ul class="list-unstyled mb-3" id="comment-list">
          <c:forEach var="cm" items="${comments}">
            <li class="comment-item border-bottom py-2">
              <div class="d-flex justify-content-between align-items-center gap-2 small">
                <span><strong><c:out value="${cm.memberName}" /></strong> <span class="text-secondary">(<c:out value="${cm.memberId}" />) · ${cm.registerTimeText}</span></span>
                <c:if test="${not empty loginUser and (loginUser.memberId == cm.memberId or loginUser.admin)}">
                  <form action="${root}/board/comment/delete" method="post" class="comment-delete-form">
                    <input type="hidden" name="commentId" value="${cm.commentId}" />
                    <button type="submit" class="btn btn-link btn-sm text-danger p-0">삭제</button>
                  </form>
                </c:if>
              </div>
              <p class="comment-content mb-0 mt-1"><c:out value="${cm.content}" /></p>
            </li>
          </c:forEach>
          <c:if test="${empty comments}">
            <li class="text-secondary small py-3 text-center">첫 댓글을 남겨 보세요.</li>
          </c:if>
        </ul>

        <c:choose>
          <c:when test="${canComment}">
            <form id="comment-form" action="${root}/board/comment/write" method="post" class="d-flex gap-2 align-items-start">
              <input type="hidden" name="no" value="${article.articleNo}" />
              <label for="comment-content" class="visually-hidden">댓글 내용</label>
              <textarea id="comment-content" name="content" class="form-control" rows="2" maxlength="500" placeholder="댓글을 입력하세요 (500자 이하)" required></textarea>
              <button type="submit" class="btn btn-primary text-nowrap">등록</button>
            </form>
          </c:when>
          <c:otherwise>
            <p class="small text-secondary border rounded p-3 text-center mb-0">
              로그인하면 댓글을 남길 수 있어요.
              <button type="button" class="btn btn-sm btn-primary ms-2" data-bs-toggle="modal" data-bs-target="#loginModal">로그인</button>
            </p>
          </c:otherwise>
        </c:choose>
      </section>
    </c:if>
  </main>

  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
  <script src="${root}/assets/js/board.js"></script>
</body>
</html>
