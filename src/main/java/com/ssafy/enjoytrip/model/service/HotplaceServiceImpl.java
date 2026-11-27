package com.ssafy.enjoytrip.model.service;

import java.time.LocalDate;
import java.time.ZoneId;
import java.time.format.DateTimeParseException;
import java.util.List;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dao.HotplaceDao;
import com.ssafy.enjoytrip.model.dto.HotplaceDto;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.util.GeoUtil;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class HotplaceServiceImpl implements HotplaceService {

	private final HotplaceDao hotplaceDao;
	private final HotplaceStorage storage;

	@Override
	public List<HotplaceDto> listHotplace(String contextPath) {
		List<HotplaceDto> list = hotplaceDao.listHotplace();
		list.forEach(h -> h.setImage(contextPath + IMAGE_PATH + h.getImageFile()));
		return list;
	}

	@Override
	@Transactional
	public HotplaceDto registHotplace(HotplaceDto h, byte[] photo, String contextPath) {
		if (h.getWriter() == null) throw ServiceException.unauthorized();
		validate(h);
		String extension = imageExtension(photo);

		String fileName = storage.save(photo, extension);
		h.setImageFile(fileName);
		// 파일은 트랜잭션 밖이라 DB 저장이 rollback 되면 직접 지움
		afterCompletion(status -> {
			if (status == TransactionSynchronization.STATUS_ROLLED_BACK) storage.delete(fileName);
		});

		hotplaceDao.insertHotplace(h);
		HotplaceDto saved = hotplaceDao.getHotplace(h.getId());
		saved.setImage(contextPath + IMAGE_PATH + fileName);
		return saved;
	}

	@Override
	@Transactional
	public void deleteHotplace(int hotplaceId, MemberDto user) {
		if (user == null) throw ServiceException.unauthorized();
		HotplaceDto saved = hotplaceDao.getHotplace(hotplaceId);
		if (saved == null) throw ServiceException.notFound("핫플을 찾을 수 없습니다.");
		if (!saved.getWriter().equals(user.getMemberId()) && !user.isAdmin()) {
			throw ServiceException.forbidden("내가 등록한 핫플만 삭제할 수 있습니다.");
		}
		hotplaceDao.deleteHotplace(hotplaceId);
		// DB 삭제가 commit 된 뒤에만 사진 삭제
		afterCompletion(status -> {
			if (status == TransactionSynchronization.STATUS_COMMITTED) storage.delete(saved.getImageFile());
		});
	}

	private static void afterCompletion(java.util.function.IntConsumer action) {
		TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
			@Override
			public void afterCompletion(int status) {
				action.accept(status);
			}
		});
	}

	private static void validate(HotplaceDto h) {
		String name = trim(h.getName());
		String desc = trim(h.getDesc());
		if (name.isEmpty() || name.length() > 50) throw ServiceException.badRequest("핫플 이름을 50자 이하로 입력하세요.");
		if (desc.isEmpty() || desc.length() > 500) throw ServiceException.badRequest("핫플 상세 설명을 500자 이하로 입력하세요.");
		if (!TYPES.contains(h.getType())) throw ServiceException.badRequest("장소 유형을 선택하세요.");
		try {
			LocalDate visit = LocalDate.parse(trim(h.getVisitDate()));
			if (visit.isAfter(LocalDate.now(ZoneId.of("Asia/Seoul")))) throw ServiceException.badRequest("다녀온 날짜는 오늘 이전이어야 합니다.");
			h.setVisitDate(visit.toString());
		} catch (DateTimeParseException e) {
			throw ServiceException.badRequest("다녀온 날짜를 입력하세요.");
		}
		if (!GeoUtil.inKorea(h.getLat(), h.getLng())) throw ServiceException.badRequest("지도를 클릭하거나 장소를 검색해 위치를 지정해주세요.");
		h.setName(name);
		h.setDesc(desc);
		h.setRoadAddr(cut(trim(h.getRoadAddr()), 300));
		h.setJibunAddr(cut(trim(h.getJibunAddr()), 300));
	}

	// 확장자나 Content-Type 대신 파일 앞부분(매직 넘버)으로 이미지 형식 확인
	private static String imageExtension(byte[] data) {
		if (data == null || data.length == 0) throw ServiceException.badRequest("사진을 선택해주세요.");
		if (data.length > MAX_PHOTO_BYTES) throw ServiceException.badRequest("사진은 5MB 이하만 올릴 수 있습니다.");
		if (data.length > 3 && (data[0] & 0xff) == 0xff && (data[1] & 0xff) == 0xd8) return "jpg";
		if (data.length > 8 && (data[0] & 0xff) == 0x89 && data[1] == 'P' && data[2] == 'N' && data[3] == 'G') return "png";
		if (data.length > 6 && data[0] == 'G' && data[1] == 'I' && data[2] == 'F') return "gif";
		if (data.length > 12 && data[0] == 'R' && data[1] == 'I' && data[2] == 'F' && data[3] == 'F'
				&& data[8] == 'W' && data[9] == 'E' && data[10] == 'B' && data[11] == 'P') return "webp";
		throw ServiceException.badRequest("JPG, PNG, GIF, WEBP 사진만 올릴 수 있습니다.");
	}

	private static String trim(String value) {
		return value == null ? "" : value.trim();
	}

	private static String cut(String value, int max) {
		return value.length() > max ? value.substring(0, max) : value;
	}
}
