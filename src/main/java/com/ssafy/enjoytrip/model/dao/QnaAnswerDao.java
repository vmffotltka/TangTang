package com.ssafy.enjoytrip.model.dao;

import org.apache.ibatis.annotations.Mapper;

import com.ssafy.enjoytrip.model.dto.QnaAnswerDto;

/** qna_answer (질문 하나에 답변 하나) - SQL 은 resources/mappers/qna-answer.xml */
@Mapper
public interface QnaAnswerDao {

	QnaAnswerDto getAnswer(int articleNo);

	/** 답변이 없으면 등록, 있으면 내용 수정 */
	int saveAnswer(QnaAnswerDto answer);

	int deleteAnswer(int articleNo);
}
