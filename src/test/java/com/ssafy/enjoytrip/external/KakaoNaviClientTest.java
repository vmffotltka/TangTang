package com.ssafy.enjoytrip.external;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import java.util.List;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import com.ssafy.enjoytrip.external.KakaoNaviClient.Leg;

/** 카카오 길찾기 응답 해석 (실제 호출 없이 응답 예시로) */
class KakaoNaviClientTest {

	@Test
	@DisplayName("구간마다 거리 · 시간, 도로 좌표는 x,y → [위도, 경도] 로, 도로가 이어지는 같은 좌표는 한 번만")
	void parse() {
		List<Leg> legs = KakaoNaviClient.parse("""
				{"routes":[{"result_code":0,"result_msg":"길찾기 성공","sections":[
				  {"distance":2250,"duration":596,"roads":[
				    {"vertexes":[126.9770,37.5796,126.9760,37.5780]},
				    {"vertexes":[126.9760,37.5780,126.9718,37.5658]}]},
				  {"distance":4421,"duration":1106,"roads":[{"vertexes":[126.9718,37.5658,127.0090,37.5653]}]}
				]}]}""", 2);
		assertEquals(2, legs.size());
		assertEquals(2250, legs.get(0).distance());
		assertEquals(596, legs.get(0).duration());
		assertEquals(3, legs.get(0).path().size());
		assertArrayEquals(new double[] { 37.5796, 126.9770 }, legs.get(0).path().get(0));
		assertArrayEquals(new double[] { 37.5658, 126.9718 }, legs.get(0).path().get(2));
	}

	@Test
	@DisplayName("길찾기 실패(result_code 104: 5m 안) 이거나 구간 수가 다르면 null")
	void failure() {
		assertNull(KakaoNaviClient.parse("""
				{"routes":[{"result_code":104,"result_msg":"출발지와 도착지가 5 m 이내로 설정된 경우 경로를 탐색할 수 없음"}]}""", 1));
		assertNull(KakaoNaviClient.parse("""
				{"routes":[{"result_code":0,"sections":[{"distance":1,"duration":1,"roads":[]}]}]}""", 2));
	}
}
