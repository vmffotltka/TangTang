package com.ssafy.enjoytrip.planner;

import org.springframework.stereotype.Component;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.AiTripResourceDto;
import com.ssafy.enjoytrip.model.dto.WeatherDto;
import com.ssafy.enjoytrip.tool.AttractionTool;
import com.ssafy.enjoytrip.tool.WeatherTool;

import lombok.RequiredArgsConstructor;

/**
 * 검증된 계획을 서버가 직접 실행합니다 (F1206, 서버 주도 실행).
 * 각 단계는 한 번만 실행되고, 앞 단계 결과(관광지 좌표)를 다음 단계(날씨)의 입력으로 넘깁니다 (F1204).
 * 관광지 ID와 좌표는 LLM이 아닌 서버가 정하므로 다른 관광지나 추측한 좌표가 들어갈 수 없습니다.
 */
@Component
@RequiredArgsConstructor
public class TripPlanExecutor {

	private final AttractionTool attractionTool;
	private final WeatherTool weatherTool;

	public AiTripResourceDto execute(TripPlan plan, String contentId) {
		try {
			AiTripResourceDto.Attraction attraction = attractionTool.getAttraction(contentId);
			WeatherDto.Current weather = null;
			if (plan.includes(TripToolStep.WEATHER)) {
				weather = weatherTool.getCurrentWeather(attraction.lat(), attraction.lng());
			}
			return new AiTripResourceDto(attraction, weather);
		} catch (ServiceException e) {
			throw e;
		} catch (RuntimeException e) {
			throw new ServiceException(502, "관광지 또는 날씨 정보를 불러오지 못했습니다. 잠시 후 다시 시도해주세요.", e);
		}
	}
}
