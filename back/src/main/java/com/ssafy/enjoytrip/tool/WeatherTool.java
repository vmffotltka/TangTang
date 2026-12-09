package com.ssafy.enjoytrip.tool;

import org.springframework.ai.tool.annotation.Tool;
import org.springframework.ai.tool.annotation.ToolParam;
import org.springframework.stereotype.Component;

import com.ssafy.enjoytrip.model.dto.WeatherDto;
import com.ssafy.enjoytrip.model.service.WeatherService;

import lombok.RequiredArgsConstructor;

/** 현재 날씨 조회 Tool (F1203) - 국내 좌표 검증·기상청 조회는 기존 Service에 위임합니다. */
@Component
@RequiredArgsConstructor
public class WeatherTool {

	private final WeatherService weatherService;

	@Tool(description = "국내 좌표의 기상청 현재 날씨를 조회합니다. 관광지 날씨는 getAttraction 결과의 lat, lng를 그대로 사용하세요. temp는 섭씨 기온, humidity는 습도(%), wind는 풍속(m/s)입니다. pty는 0 없음, 1 비, 2 비/눈, 3 눈, 5 빗방울, 6 빗방울/눈날림, 7 눈날림이며 sky는 1 맑음, 3 구름많음, 4 흐림입니다. null은 미확인 값이며 미래 예보가 아닙니다. API 장애 시 기존 Service의 저장된 날씨가 반환될 수 있습니다.")
	public WeatherDto.Current getCurrentWeather(@ToolParam(description = "조회된 관광지의 위도 lat. 국내 범위 33~39이며 추측하지 않습니다.") double lat, @ToolParam(description = "조회된 관광지의 경도 lng. 국내 범위 124~132이며 추측하지 않습니다.") double lng) {
		return weatherService.getCurrent(lat, lng);
	}
}
