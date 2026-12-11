# 백엔드 (Spring Boot) 이미지 - 멀티 스테이지 빌드
#   1단계: Maven 으로 jar 빌드 (테스트는 CI 에서 따로 돌림)
#   2단계: JRE 만 있는 작은 이미지에 jar 만 복사해 실행

# ---------- 1. 빌드 ----------
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /src

# pom.xml 만 먼저 복사해 의존성을 받아 둡니다. 소스만 바뀌면 이 층은 캐시를 그대로 씁니다.
COPY pom.xml .
RUN mvn -B -q dependency:go-offline

COPY src ./src
RUN mvn -B -q -DskipTests package && cp target/*.jar /src/app.jar

# ---------- 2. 실행 ----------
FROM eclipse-temurin:17-jre

# curl: 헬스 체크용. 실행은 root 가 아닌 전용 계정으로 합니다.
RUN apt-get update \
 && apt-get install -y --no-install-recommends curl \
 && rm -rf /var/lib/apt/lists/* \
 && groupadd --system app && useradd --system --gid app --home /app app \
 && mkdir -p /app/report-output && chown -R app:app /app

WORKDIR /app
COPY --from=build --chown=app:app /src/app.jar app.jar
USER app

# 컨테이너 메모리 한도의 75% 를 힙으로. 시간대는 서울 (배치 cron, NOW() 기준).
ENV TZ=Asia/Seoul \
    JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75 -Dfile.encoding=UTF-8 -Duser.timezone=Asia/Seoul"

EXPOSE 8080
HEALTHCHECK --interval=15s --timeout=5s --start-period=60s --retries=5 \
  CMD curl -fsS http://localhost:8080/actuator/health || exit 1

ENTRYPOINT ["java", "-jar", "app.jar"]
