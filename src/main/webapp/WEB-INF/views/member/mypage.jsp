<%@ include file="/WEB-INF/views/include/taglib.jspf" %>
<c:set var="navKey" value="mypage" />
<!DOCTYPE html>
<html lang="ko">
<head>
  <title>EnjoyTrip - 마이페이지</title>
  <%@ include file="/WEB-INF/views/include/head.jspf" %>
</head>
<body data-page="mypage">
  <%@ include file="/WEB-INF/views/include/header.jspf" %>

  <main class="container py-4">
    <h2 class="page-title">마이페이지</h2>

    <form id="mypage-form" action="${root}/member/modify" method="post" class="mx-auto" style="max-width: 600px" novalidate>
      <p class="text-end small text-secondary">가입일 <span id="mp-joined">${member.joinDateText}</span></p>
      <div class="mb-3">
        <label for="mp-id" class="form-label">아이디</label>
        <input type="text" id="mp-id" class="form-control" value="${fn:escapeXml(member.memberId)}" readonly />
      </div>
      <div class="mb-3">
        <label for="mp-name" class="form-label">이름</label>
        <input type="text" id="mp-name" name="name" maxlength="30" autocomplete="name"
          class="form-control${not empty errors.name ? ' is-invalid' : ''}" value="${fn:escapeXml(member.memberName)}" />
        <div class="invalid-feedback" data-error-for="name"><c:out value="${errors.name}" /></div>
      </div>
      <div class="mb-3">
        <label for="mp-password" class="form-label">새 비밀번호</label>
        <input type="password" id="mp-password" name="password" autocomplete="new-password" aria-describedby="mp-password-help"
          class="form-control${not empty errors.password ? ' is-invalid' : ''}" />
        <div id="mp-password-help" class="form-text">변경할 때만 입력하세요. 영문과 숫자를 포함해 8~20자</div>
        <div class="invalid-feedback" data-error-for="password"><c:out value="${errors.password}" /></div>
      </div>
      <div class="mb-3">
        <label for="mp-password-confirm" class="form-label">새 비밀번호 확인</label>
        <input type="password" id="mp-password-confirm" name="passwordConfirm" autocomplete="new-password"
          class="form-control${not empty errors.passwordConfirm ? ' is-invalid' : ''}" />
        <div class="invalid-feedback" data-error-for="passwordConfirm"><c:out value="${errors.passwordConfirm}" /></div>
      </div>
      <div class="mb-3">
        <label for="mp-email-id" class="form-label">이메일</label>
        <div class="input-group has-validation">
          <input type="text" id="mp-email-id" name="emailId" class="form-control${not empty errors.emailId ? ' is-invalid' : ''}"
            value="${fn:escapeXml(member.emailId)}" />
          <span class="input-group-text">@</span>
          <select name="emailDomain" class="form-select${not empty errors.emailDomain ? ' is-invalid' : ''}" aria-label="이메일 도메인">
            <option value="">도메인 선택</option>
            <c:forEach var="domain" items="${emailDomains}">
              <option value="${domain}" ${domain == member.emailDomain ? 'selected' : ''}>${domain}</option>
            </c:forEach>
          </select>
          <div class="invalid-feedback" data-error-for="emailId emailDomain"><c:out value="${errors.emailId} ${errors.emailDomain}" /></div>
        </div>
      </div>
      <div class="mb-4">
        <label for="mp-sido" class="form-label">지역</label>
        <div class="row g-2">
          <div class="col">
            <select id="mp-sido" name="sido" class="form-select${not empty errors.sido ? ' is-invalid' : ''}"
              data-initial="${fn:escapeXml(member.sidoCode)}"></select>
            <div class="invalid-feedback" data-error-for="sido"><c:out value="${errors.sido}" /></div>
          </div>
          <div class="col">
            <select name="gugun" class="form-select${not empty errors.gugun ? ' is-invalid' : ''}" aria-label="구군" disabled
              data-initial="${fn:escapeXml(member.gugunCode)}"></select>
            <div class="invalid-feedback" data-error-for="gugun"><c:out value="${errors.gugun}" /></div>
          </div>
        </div>
      </div>
      <div class="d-flex gap-2 justify-content-end">
        <button type="submit" class="btn btn-primary">정보 수정</button>
        <button type="submit" form="withdraw-form" class="btn btn-outline-danger">회원 탈퇴</button>
      </div>
    </form>
    <form id="withdraw-form" action="${root}/member/delete" method="post"></form>
  </main>

  <%@ include file="/WEB-INF/views/include/footer.jspf" %>
  <%@ include file="/WEB-INF/views/include/scripts.jspf" %>
  <script src="${root}/assets/js/mypage.js"></script>
</body>
</html>
