package com.ssafy.enjoytrip.model.dao;

import java.time.LocalDateTime;
import java.util.Collection;
import java.util.List;
import java.util.Map;

import org.apache.ibatis.annotations.MapKey;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ssafy.enjoytrip.model.dto.AttractionDto;

/**
 * attraction / attraction_image / attraction_collect_log - SQL 은 resources/mappers/attraction.xml
 * 여러 문장을 함께 바꾸는 작업(상세 + 사진 교체, 관리자 번호 발급 + 저장)의 트랜잭션은 AttractionService 가 묶습니다.
 */
@Mapper
public interface AttractionDao {

	/** TourAPI 에서 수집한 관광지 저장 (이미 있으면 기본 정보만 갱신, 소개·사진은 그대로) - 비어 있으면 호출하지 않음 */
	int upsertAll(@Param("attractions") List<AttractionDto> attractions);

	/** 지역(시도 필수, 구군·유형 선택) 관광지, 이름순 최대 limit 건 */
	List<AttractionDto> findByRegion(@Param("sidoCode") String sidoCode, @Param("gugunCode") String gugunCode,
			@Param("contentTypeId") Integer contentTypeId, @Param("limit") int limit);

	int countByRegion(@Param("sidoCode") String sidoCode, @Param("gugunCode") String gugunCode,
			@Param("contentTypeId") Integer contentTypeId);

	AttractionDto findById(String contentId);

	/** 여러 관광지를 한 번에 (contentId → 관광지, 없는 번호는 빠짐) */
	@MapKey("contentId")
	Map<String, AttractionDto> findByIds(@Param("contentIds") Collection<String> contentIds);

	/** 저장된 사진 (attraction_image, 순서대로) */
	List<String> listImages(String contentId);

	/* ---------- 상세 저장 (관광지 upsert + 사진 교체) ---------- */

	int upsertDetail(AttractionDto detail);

	int deleteImages(String contentId);

	/** 사진 저장 - 목록 순서대로 seq 1, 2, 3 ... (비어 있으면 호출하지 않음) */
	int insertImages(@Param("contentId") String contentId, @Param("images") List<String> images);

	/** 위경도 사각형 안 관광지 (저장된 모든 관광지, 소개 글 없이 가볍게) - 낙서 코스의 후보 */
	List<AttractionDto> findInBounds(@Param("minLat") double minLat, @Param("maxLat") double maxLat,
			@Param("minLng") double minLng, @Param("maxLng") double maxLng, @Param("limit") int limit);

	/* ---------- 관리자 등록 관광지 ---------- */

	/** 관리자 등록 관광지 중 위경도 사각형 안 */
	List<AttractionDto> findAdminInBounds(@Param("minLat") double minLat, @Param("maxLat") double maxLat,
			@Param("minLng") double minLng, @Param("maxLng") double maxLng, @Param("contentTypeId") Integer contentTypeId);

	/** 관리자 등록 관광지 이름 검색 (공백 무시) */
	List<AttractionDto> searchAdmin(String keyword);

	List<AttractionDto> listAdmin();

	/** 다음 관리자 관광지 번호 (A 뒤 숫자) - 같은 트랜잭션에서 insertAdmin 까지 다른 관리자가 끼어들지 않도록 FOR UPDATE */
	long nextAdminNumber();

	int insertAdmin(AttractionDto attraction);

	int deleteAdmin(String contentId);

	/** 이 관광지를 담은 여행계획 수 (FK 때문에 담긴 관광지는 삭제할 수 없음) */
	int countPlanUsage(String contentId);

	/* ---------- 수집 기록 ---------- */

	/** 지역·유형 조건으로 마지막 수집 시각 (없으면 null) */
	LocalDateTime getCollectedAt(@Param("sidoCode") String sidoCode, @Param("gugunCode") String gugunCode,
			@Param("contentTypeId") int contentTypeId);

	int getCollectedTotal(@Param("sidoCode") String sidoCode, @Param("gugunCode") String gugunCode,
			@Param("contentTypeId") int contentTypeId);

	int saveCollectLog(@Param("sidoCode") String sidoCode, @Param("gugunCode") String gugunCode,
			@Param("contentTypeId") int contentTypeId, @Param("totalCount") int totalCount);
}
