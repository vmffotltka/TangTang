// 회원 입력 규칙 - 서버(MemberServiceImpl)와 같은 규칙. 서버도 다시 검사합니다.
export const ID_PATTERN = /^[a-z0-9]{4,12}$/
export const PASSWORD_PATTERN = /^(?=.*[A-Za-z])(?=.*\d).{8,20}$/
export const EMAIL_ID_PATTERN = /^[A-Za-z0-9._-]{1,50}$/
export const EMAIL_DOMAINS = ['naver.com', 'gmail.com', 'daum.net', 'kakao.com']

/** 입력칸별 오류 { 입력칸: 메시지 } - isNew: 회원가입(아이디 · 비밀번호 필수) */
export function validateMember(form, { isNew }) {
  const errors = {}
  if (!form.name?.trim()) errors.name = '이름을 입력하세요.'
  else if (form.name.trim().length > 30) errors.name = '이름은 30자 이하로 입력하세요.'

  if (isNew && !ID_PATTERN.test(form.id ?? '')) errors.id = '아이디는 영문 소문자·숫자 4~12자입니다.'

  const password = form.password ?? ''
  const confirm = form.passwordConfirm ?? ''
  if (isNew || password || confirm) {
    if (!PASSWORD_PATTERN.test(password)) errors.password = '비밀번호는 영문과 숫자를 포함해 8~20자입니다.'
    if (password !== confirm) errors.passwordConfirm = '비밀번호가 일치하지 않습니다.'
  }

  if (!EMAIL_ID_PATTERN.test(form.emailId ?? '')) errors.emailId = '이메일 아이디를 확인하세요.'
  if (!EMAIL_DOMAINS.includes(form.emailDomain)) errors.emailDomain = '이메일 도메인을 선택하세요.'
  if (!form.sido) errors.sido = '시도를 선택하세요.'
  return errors
}
