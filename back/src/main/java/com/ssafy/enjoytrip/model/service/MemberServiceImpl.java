package com.ssafy.enjoytrip.model.service;

import java.util.LinkedHashMap;
import java.util.Map;
import java.util.regex.Pattern;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dao.MemberDao;
import com.ssafy.enjoytrip.model.dao.RegionDao;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.util.PasswordUtil;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class MemberServiceImpl implements MemberService {

	// 프론트(auth.js)와 같은 규칙 - 화면 검사를 거치지 않은 요청도 서버에서 다시 검사합니다.
	private static final Pattern ID_PATTERN = Pattern.compile("^[a-z0-9]{4,12}$");
	private static final Pattern PASSWORD_PATTERN = Pattern.compile("^(?=.*[A-Za-z])(?=.*\\d).{8,20}$");
	private static final Pattern EMAIL_ID_PATTERN = Pattern.compile("^[A-Za-z0-9._-]{1,50}$");

	private final MemberDao memberDao;
	private final RegionDao regionDao;

	@Override
	public boolean isDuplicated(String memberId) {
		return memberDao.idCheck(memberId) > 0;
	}

	@Override
	@Transactional
	public Map<String, String> join(MemberDto member, String passwordConfirm) {
		Map<String, String> errors = validate(member, passwordConfirm, true);
		if (!errors.isEmpty()) return errors;

		member.setMemberPassword(PasswordUtil.hash(member.getMemberPassword()));
		memberDao.joinMember(member);
		return errors;
	}

	@Override
	public MemberDto login(String memberId, String password) {
		MemberDto member = memberDao.getMember(memberId);
		if (member == null || !PasswordUtil.matches(password, member.getMemberPassword())) return null;
		return member.withoutPassword();
	}

	@Override
	@Transactional
	public String resetPassword(String memberId, String email) {
		MemberDto member = memberDao.getMember(memberId);
		if (member == null || !member.getEmail().equalsIgnoreCase(email.trim())) return null;

		String tempPassword = PasswordUtil.temporaryPassword();
		memberDao.updatePassword(memberId, PasswordUtil.hash(tempPassword));
		return tempPassword;
	}

	@Override
	public MemberDto getMember(String memberId) {
		MemberDto member = memberDao.getMember(memberId);
		return member == null ? null : member.withoutPassword();
	}

	@Override
	@Transactional
	public Map<String, String> modify(MemberDto member, String passwordConfirm) {
		Map<String, String> errors = validate(member, passwordConfirm, false);
		if (!errors.isEmpty()) return errors;

		boolean changingPassword = member.getMemberPassword() != null && !member.getMemberPassword().isEmpty();
		member.setMemberPassword(changingPassword ? PasswordUtil.hash(member.getMemberPassword()) : null);
		memberDao.updateMember(member);
		return errors;
	}

	@Override
	@Transactional
	public void withdraw(String memberId) {
		MemberDto member = memberDao.getMember(memberId);
		if (member == null) throw ServiceException.notFound("회원 정보가 없습니다.");
		if (member.isAdmin()) throw ServiceException.forbidden("관리자 계정은 탈퇴할 수 없습니다.");
		memberDao.deleteMember(memberId);
	}

	// isNew: 회원가입이면 아이디 검사 + 비밀번호 필수 / 수정이면 비밀번호는 입력했을 때만 검사
	private Map<String, String> validate(MemberDto m, String passwordConfirm, boolean isNew) {
		Map<String, String> errors = new LinkedHashMap<>();
		if (isBlank(m.getMemberName())) errors.put("name", "이름을 입력하세요.");
		else if (m.getMemberName().length() > 30) errors.put("name", "이름은 30자 이하로 입력하세요.");

		if (isNew) {
			if (m.getMemberId() == null || !ID_PATTERN.matcher(m.getMemberId()).matches()) {
				errors.put("id", "아이디는 영문 소문자·숫자 4~12자입니다.");
			} else if (isDuplicated(m.getMemberId())) {
				errors.put("id", "이미 사용 중인 아이디입니다.");
			}
		}

		String password = m.getMemberPassword() == null ? "" : m.getMemberPassword();
		String confirm = passwordConfirm == null ? "" : passwordConfirm;
		if (isNew || !password.isEmpty() || !confirm.isEmpty()) {
			if (!PASSWORD_PATTERN.matcher(password).matches()) errors.put("password", "비밀번호는 영문과 숫자를 포함해 8~20자입니다.");
			if (!password.equals(confirm)) errors.put("passwordConfirm", "비밀번호가 일치하지 않습니다.");
		}

		if (m.getEmailId() == null || !EMAIL_ID_PATTERN.matcher(m.getEmailId()).matches()) errors.put("emailId", "이메일 아이디를 확인하세요.");
		if (!EMAIL_DOMAINS.contains(m.getEmailDomain())) errors.put("emailDomain", "이메일 도메인을 선택하세요.");

		if (isBlank(m.getSidoCode()) || !regionDao.existsSido(m.getSidoCode())) {
			errors.put("sido", "시도를 선택하세요.");
		} else if (!isBlank(m.getGugunCode()) && !regionDao.existsGugun(m.getSidoCode(), m.getGugunCode())) {
			errors.put("gugun", "구군을 다시 선택하세요.");
		}
		return errors;
	}

	private static boolean isBlank(String value) {
		return value == null || value.isBlank();
	}
}
