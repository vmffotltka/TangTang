/**
 * 회원가입 / 로그인 / 비밀번호 찾기 모달 (F107, F108)
 *
 * 모달 마크업은 서버(include/auth-modals.jspf)가 로그아웃 상태일 때만 넣습니다.
 * 입력값은 화면에서 먼저 검사하고, 서버(MemberController)가 다시 검사합니다.
 * 아이디 중복·로그인 확인·임시 비밀번호 발급은 서버가 합니다.
 * 폼 읽기·검사·시도/구군 select 함수는 마이페이지(mypage.js)에서도 씁니다.
 */

const EMAIL_DOMAINS = ['naver.com', 'gmail.com', 'daum.net', 'kakao.com'];

const ID_PATTERN = /^[a-z0-9]{4,12}$/;
const PASSWORD_PATTERN = /^(?=.*[A-Za-z])(?=.*\d).{8,20}$/;
const EMAIL_ID_PATTERN = /^[A-Za-z0-9._-]+$/;

/* ---------- 폼 공통 (회원가입 모달, 마이페이지) ---------- */

function readUserForm(form) {
  const values = Object.fromEntries(new FormData(form));
  return {
    name: (values.name ?? '').trim(),
    id: (values.id ?? '').trim(),
    password: values.password ?? '',
    passwordConfirm: values.passwordConfirm ?? '',
    emailId: (values.emailId ?? '').trim(),
    emailDomain: values.emailDomain ?? '',
    sido: values.sido ?? '',
    gugun: values.gugun ?? '', // 비활성화된 select 는 FormData 에 빠집니다.
  };
}

// isNew: 회원가입이면 true (아이디 형식 검사, 비밀번호 필수) / 마이페이지 수정이면 false (비밀번호는 입력했을 때만 검사)
// 아이디 중복은 서버가 검사합니다.
function validateUserForm(values, { isNew }) {
  const errors = {};
  if (!values.name) errors.name = '이름을 입력하세요.';

  if (isNew && !ID_PATTERN.test(values.id)) errors.id = '아이디는 영문 소문자·숫자 4~12자입니다.';

  const changingPassword = isNew || values.password !== '' || values.passwordConfirm !== '';
  if (changingPassword) {
    if (!PASSWORD_PATTERN.test(values.password)) errors.password = '비밀번호는 영문과 숫자를 포함해 8~20자입니다.';
    if (values.password !== values.passwordConfirm) errors.passwordConfirm = '비밀번호가 일치하지 않습니다.';
  }

  if (!EMAIL_ID_PATTERN.test(values.emailId)) errors.emailId = '이메일 아이디를 확인하세요.';
  if (!EMAIL_DOMAINS.includes(values.emailDomain)) errors.emailDomain = '이메일 도메인을 선택하세요.';
  if (!values.sido) errors.sido = '시도를 선택하세요.';
  return errors;
}

// Bootstrap is-invalid + invalid-feedback 표시. 오류가 없으면 true
function applyFieldErrors(form, errors) {
  form.querySelectorAll('[name]').forEach((el) => {
    el.classList.toggle('is-invalid', Object.hasOwn(errors, el.name));
  });
  form.querySelectorAll('[data-error-for]').forEach((box) => {
    box.textContent = box.dataset.errorFor
      .split(' ')
      .map((name) => errors[name])
      .filter(Boolean)
      .join(' ');
  });
  form.querySelector('.is-invalid')?.focus();
  return Object.keys(errors).length === 0;
}

// 시도 select 를 채우고, 시도가 바뀌면 구군을 불러옵니다. (구군은 서버가 TourAPI 에서 받아 DB 에 저장)
async function bindRegionSelects(sidoSelect, gugunSelect, initial = {}) {
  fillSelect(sidoSelect, await getSidoList(), '시도 선택');

  const loadGugun = async () => {
    fillSelect(gugunSelect, [], '구군 선택');
    gugunSelect.disabled = !sidoSelect.value;
    if (!sidoSelect.value) return;
    try {
      fillSelect(gugunSelect, await getGugunList(sidoSelect.value), '구군 선택');
    } catch (err) {
      console.warn(err);
      fillSelect(gugunSelect, [], '구군 정보를 불러오지 못했습니다');
      gugunSelect.disabled = true;
    }
  };
  sidoSelect.addEventListener('change', loadGugun);

  sidoSelect.value = initial.sido ?? '';
  await loadGugun();
  gugunSelect.value = initial.gugun ?? '';
}

/* ---------- 회원가입 ---------- */

function bindSignupForm() {
  const modalEl = document.getElementById('signupModal');
  const form = document.getElementById('signup-form');
  if (!form) return;
  const { sido, gugun } = form.elements;
  const submitBtn = form.querySelector('[type="submit"]');

  modalEl.addEventListener('show.bs.modal', () => {
    if (!sido.options.length) bindRegionSelects(sido, gugun);
  }, { once: true });

  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    const values = readUserForm(form);
    if (!applyFieldErrors(form, validateUserForm(values, { isNew: true }))) return;

    submitBtn.disabled = true;
    try {
      await apiFetch('/api/members', { method: 'POST', body: new URLSearchParams(new FormData(form)) });
      alert(`${values.name}님, 회원가입이 완료되었습니다. 로그인해 주세요.`);
      modalEl.addEventListener('hidden.bs.modal', () => openLoginModal(values.id), { once: true });
      bootstrap.Modal.getOrCreateInstance(modalEl).hide();
    } catch (err) {
      if (err.data?.errors) applyFieldErrors(form, err.data.errors);
      else alert(err.message);
    } finally {
      submitBtn.disabled = false;
    }
  });

  // 초기화 / 모달 닫힘 → 입력값, 오류 표시, 구군 목록 비우기
  form.addEventListener('reset', () => {
    applyFieldErrors(form, {});
    fillSelect(gugun, [], '구군 선택');
    gugun.disabled = true;
  });
  modalEl.addEventListener('hidden.bs.modal', () => form.reset());
}

/* ---------- 로그인 / 비밀번호 찾기 ---------- */

function openLoginModal(prefillId = '') {
  const modalEl = document.getElementById('loginModal');
  if (!modalEl) return;
  modalEl.dataset.prefillId = prefillId;
  bootstrap.Modal.getOrCreateInstance(modalEl).show();
}

function bindLoginForm() {
  const modalEl = document.getElementById('loginModal');
  const form = document.getElementById('login-form');
  if (!form) return;
  const errorBox = document.getElementById('login-error');
  const { id: idInput, password: passwordInput, saveId } = form.elements;
  // 서버가 '아이디 저장' 쿠키 값으로 채워 둔 값
  const savedId = idInput.defaultValue;

  const showError = (message) => {
    errorBox.textContent = message;
    errorBox.classList.remove('d-none');
  };

  // 열릴 때: 가입 직후 아이디 > 저장된 아이디 순으로 채우기
  modalEl.addEventListener('show.bs.modal', () => {
    idInput.value = modalEl.dataset.prefillId || savedId || '';
    delete modalEl.dataset.prefillId;
  });
  modalEl.addEventListener('shown.bs.modal', () => (idInput.value ? passwordInput : idInput).focus());
  modalEl.addEventListener('hidden.bs.modal', () => {
    passwordInput.value = '';
    errorBox.classList.add('d-none');
  });

  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    if (!idInput.value.trim() || !passwordInput.value) {
      showError('아이디와 비밀번호를 입력하세요.');
      return;
    }
    try {
      await apiFetch('/api/auth/login', { method: 'POST', body: new URLSearchParams(new FormData(form)) });
      location.reload(); // 로그인 상태로 navbar·화면을 다시 그림
    } catch (err) {
      showError(err.message);
      passwordInput.value = '';
      passwordInput.focus();
    }
  });
  saveId.checked = Boolean(savedId);
}

function bindFindPasswordForm() {
  const modalEl = document.getElementById('findPasswordModal');
  const form = document.getElementById('find-password-form');
  if (!form) return;
  const result = document.getElementById('find-password-result');

  const showResult = (type, message) => {
    result.className = `alert alert-${type} py-2 mb-0`;
    result.textContent = message;
  };

  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    const id = form.elements.id.value.trim();
    const email = form.elements.email.value.trim();
    if (!id || !email) {
      showResult('danger', '아이디와 이메일을 입력하세요.');
      return;
    }
    try {
      const { tempPassword } = await apiFetch('/api/auth/password-reset', { method: 'POST', body: new URLSearchParams({ id, email }) });
      showResult('success', `임시 비밀번호: ${tempPassword} — 로그인 후 마이페이지에서 비밀번호를 변경하세요.`);
    } catch (err) {
      showResult('danger', err.message);
    }
  });

  modalEl.addEventListener('hidden.bs.modal', () => {
    form.reset();
    result.className = 'alert py-2 mb-0 d-none';
  });
}

document.addEventListener('DOMContentLoaded', () => {
  bindSignupForm();
  bindLoginForm();
  bindFindPasswordForm();

  // 로그인이 필요한 링크·버튼 (data-login-required) - 로그아웃 상태면 로그인 모달을 엶
  document.addEventListener('click', (event) => {
    const target = event.target.closest('[data-login-required]');
    if (!target || isLoggedIn()) return;
    event.preventDefault();
    alert(target.dataset.loginRequired || '로그인이 필요합니다.');
    openLoginModal();
  });
});
