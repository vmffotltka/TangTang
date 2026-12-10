-- 애플리케이션 계정 (root 로 실행)
CREATE USER IF NOT EXISTS 'ssafy'@'localhost' IDENTIFIED BY 'ssafy';
GRANT ALL PRIVILEGES ON court.* TO 'ssafy'@'localhost';
FLUSH PRIVILEGES;
