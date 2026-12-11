# 프론트 (Vue) 이미지 - 빌드한 정적 파일을 nginx 가 내주고, /api 는 백엔드로 넘깁니다.

# ---------- 1. 빌드 ----------
FROM node:24-alpine AS build
WORKDIR /app

# package*.json 만 먼저 복사해 의존성 층을 캐시합니다.
COPY package.json package-lock.json ./
RUN npm ci

COPY . .
RUN npm run build

# ---------- 2. 실행 ----------
FROM nginx:stable-alpine

ENV TZ=Asia/Seoul
COPY nginx/default.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist /usr/share/nginx/html

EXPOSE 80
HEALTHCHECK --interval=15s --timeout=5s --retries=5 \
  CMD wget -q -O /dev/null http://127.0.0.1/ || exit 1
