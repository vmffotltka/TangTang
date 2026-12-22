# 백엔드 이미지 - 키는 이미지에 넣지 않고 실행할 때 환경변수로 줍니다 (../deploy/compose.yml)
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /app
COPY pom.xml .
RUN mvn -B -ntp dependency:go-offline
COPY src src
COPY --from=lawdata / /docs/rag/legal-202508/
RUN mvn -B -ntp package -DskipTests

FROM eclipse-temurin:21-jre
WORKDIR /app
COPY --from=build /app/target/court.jar court.jar
ENV TZ=Asia/Seoul
USER 1000
EXPOSE 8080
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=70", "-jar", "court.jar"]
