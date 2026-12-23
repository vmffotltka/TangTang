package com.ssafy.court.batch;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.util.Map;

import org.junit.jupiter.api.Test;
import org.springframework.boot.batch.jdbc.autoconfigure.BatchJdbcProperties;
import org.springframework.boot.context.properties.bind.Binder;
import org.springframework.core.env.SystemEnvironmentPropertySource;
import org.springframework.core.io.support.ResourcePropertySource;
import org.springframework.mock.env.MockEnvironment;
import org.springframework.transaction.annotation.Isolation;

class BatchIsolationTest {

	@Test
	void jobCreationUsesTiDbIsolation() throws IOException {
		MockEnvironment env = new MockEnvironment();
		env.getPropertySources().addFirst(new ResourcePropertySource("classpath:application.properties"));
		assertThat(isolation(env)).isEqualTo(Isolation.REPEATABLE_READ);
	}

	@Test
	void renderOverrideBindsToJobCreation() {
		MockEnvironment env = new MockEnvironment();
		env.getPropertySources().addFirst(new SystemEnvironmentPropertySource("systemEnvironment",
				Map.of("SPRING_BATCH_JDBC_ISOLATIONLEVELFORCREATE", "REPEATABLE_READ")));
		assertThat(isolation(env)).isEqualTo(Isolation.REPEATABLE_READ);
	}

	private Isolation isolation(MockEnvironment env) {
		return Binder.get(env).bind("spring.batch.jdbc", BatchJdbcProperties.class).get().getIsolationLevelForCreate();
	}
}
