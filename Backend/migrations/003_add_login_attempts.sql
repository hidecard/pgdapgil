-- PGDA Phil - migration 003: failed-login tracking (rate limiting)
-- For databases created from schema.sql before this table existed, run:
--   mysql -u root -p pgda_phil < backend/migrations/003_add_login_attempts.sql
-- (Fresh installs do not need this: schema.sql already creates the table.)

CREATE TABLE IF NOT EXISTS login_attempts (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(50) NOT NULL,
  ip VARCHAR(45) NOT NULL DEFAULT '',
  attempted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_login_attempts_user_time (username, attempted_at)
) ENGINE=InnoDB;
