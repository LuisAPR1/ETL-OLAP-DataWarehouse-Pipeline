-- Runs ONCE on first container start (MySQL /docker-entrypoint-initdb.d).
-- The MYSQL_USER in docker-compose.yml is created automatically; here
-- we just widen its privileges so it can create both databases and
-- use LOAD DATA LOCAL INFILE.

CREATE DATABASE IF NOT EXISTS uk_ppd    DEFAULT CHARACTER SET utf8mb4;
CREATE DATABASE IF NOT EXISTS uk_ppd_dw DEFAULT CHARACTER SET utf8mb4;

GRANT ALL PRIVILEGES ON uk_ppd.*    TO 'aid'@'%';
GRANT ALL PRIVILEGES ON uk_ppd_dw.* TO 'aid'@'%';
GRANT FILE ON *.*                   TO 'aid'@'%';

FLUSH PRIVILEGES;
