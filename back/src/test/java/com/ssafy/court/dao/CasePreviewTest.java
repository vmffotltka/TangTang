package com.ssafy.court.dao;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDateTime;
import java.util.Map;

import org.apache.ibatis.session.Configuration;
import org.junit.jupiter.api.Test;

class CasePreviewTest {

	@Test
	void previewOrdersOpenVotesBeforeLimitingPublicCases() {
		Configuration config = new Configuration();
		config.addMapper(CaseDao.class);
		var search = config.getMappedStatement(CaseDao.class.getName() + ".search");
		var preview = search.getBoundSql(Map.of("type", "PUBLIC", "sort", "activeFirst", "size", 3, "offset", 0));
		assertThat(preview.getAdditionalParameter("now")).isInstanceOf(LocalDateTime.class);
		assertThat(preview.getSql()).containsSubsequence("c.blinded = 0", "c.deleted_at IS NULL", "c.type = ?",
				"ORDER BY CASE", "c.vote_deadline > ?", "THEN 0", "THEN 1", "ELSE 2", "LIMIT ?");
		assertThat(search.getBoundSql(Map.of("sort", "latest")).getSql()).doesNotContain("ORDER BY CASE");
	}
}
