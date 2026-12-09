-- PGDA Phil - Student Fund Management System
-- MySQL schema + seed data for the PHP backend
-- Import this into MySQL:  mysql -u root -p pgda_phil < backend/schema.sql

CREATE DATABASE IF NOT EXISTS pgda_phil CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE pgda_phil;

-- -----------------------------------------------------
-- Table: users (app accounts: admin + students)
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(50) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('admin','student') NOT NULL DEFAULT 'student',
  roll_no VARCHAR(20) NULL UNIQUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: students
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS students (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NULL,
  name VARCHAR(100) NOT NULL,
  roll_no VARCHAR(20) NOT NULL UNIQUE,
  balance DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  paid DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: groups (admin-defined student groups)
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS groups (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  description VARCHAR(255) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: group_members (which students belong to a group)
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS group_members (
  group_id INT UNSIGNED NOT NULL,
  student_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (group_id, student_id),
  FOREIGN KEY (group_id) REFERENCES groups(id) ON DELETE CASCADE,
  FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: incomes (contributions received from students)
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS incomes (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  student_id INT UNSIGNED NOT NULL,
  date DATE NOT NULL,
  amount DECIMAL(12,2) NOT NULL,
  description VARCHAR(255) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
  INDEX idx_income_student_date (student_id, date)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: expenses (fund spending)
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS expenses (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  date DATE NOT NULL,
  amount DECIMAL(12,2) NOT NULL,
  description VARCHAR(255) NOT NULL,
  voucher_image VARCHAR(255) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_expense_date (date)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: messages (admin broadcast requests to students)
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS messages (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  text TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: message_recipients (which students receive a message)
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS message_recipients (
  message_id INT UNSIGNED NOT NULL,
  student_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (message_id, student_id),
  FOREIGN KEY (message_id) REFERENCES messages(id) ON DELETE CASCADE,
  FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: student_responses (responses sent by students)
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS student_responses (
  student_id INT UNSIGNED PRIMARY KEY,
  response TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: api_tokens (simple bearer-token auth)
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS api_tokens (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  token VARCHAR(64) NOT NULL UNIQUE,
  expires_at DATETIME NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_api_tokens_token (token)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: login_attempts (failed logins, for rate limiting)
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS login_attempts (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(50) NOT NULL,
  ip VARCHAR(45) NOT NULL DEFAULT '',
  attempted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_login_attempts_user_time (username, attempted_at)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Table: monthly_statements (aggregated finance per month)
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS monthly_statements (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  year SMALLINT UNSIGNED NOT NULL,
  month TINYINT UNSIGNED NOT NULL,
  income_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  expense_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  balance DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  total_remaining DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  UNIQUE KEY uk_year_month (year, month)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Seed data (mirrors the Flutter mock data)
-- -----------------------------------------------------

-- Users: password for all is '123456' (bcrypt hash below)
INSERT INTO users (username, password_hash, role, roll_no) VALUES
('admin', '$2y$10$k8rRX5b3mrFlFAlx7Y.6g.btywvkDFbL2Bs3HTZvNNLslfkH8DDdy', 'admin', NULL),
('STU-001', '$2y$10$k8rRX5b3mrFlFAlx7Y.6g.btywvkDFbL2Bs3HTZvNNLslfkH8DDdy', 'student', 'STU-001'),
('STU-002', '$2y$10$k8rRX5b3mrFlFAlx7Y.6g.btywvkDFbL2Bs3HTZvNNLslfkH8DDdy', 'student', 'STU-002'),
('STU-003', '$2y$10$k8rRX5b3mrFlFAlx7Y.6g.btywvkDFbL2Bs3HTZvNNLslfkH8DDdy', 'student', 'STU-003'),
('STU-004', '$2y$10$k8rRX5b3mrFlFAlx7Y.6g.btywvkDFbL2Bs3HTZvNNLslfkH8DDdy', 'student', 'STU-004'),
('STU-005', '$2y$10$k8rRX5b3mrFlFAlx7Y.6g.btywvkDFbL2Bs3HTZvNNLslfkH8DDdy', 'student', 'STU-005');

INSERT INTO students (user_id, name, roll_no, balance, paid) VALUES
(2, 'Aye Chan', 'STU-001', 2450.00, 1800.00),
(3, 'Thiri Win', 'STU-002', 1950.00, 2300.00),
(4, 'Mg Mg', 'STU-003', 1200.00, 1500.00),
(5, 'Su Su', 'STU-004', 850.00, 2100.00),
(6, 'Htet Aung', 'STU-005', 3000.00, 900.00);

INSERT INTO incomes (student_id, date, amount, description) VALUES
(1, '2026-12-02', 250000.00, 'Monthly contribution'),
(1, '2026-12-05', 50000.00, 'Class activity contribution'),
(2, '2026-12-03', 250000.00, 'Monthly contribution'),
(3, '2026-11-28', 150000.00, 'Class event contribution');

INSERT INTO expenses (date, amount, description, voucher_image) VALUES
('2026-12-01', 85000.00, 'Class event supplies', 'supplies_receipt.jpg'),
('2026-11-20', 45000.00, 'Printing and copies', NULL);

INSERT INTO messages (text, created_at) VALUES
('Please check your monthly contribution statement.', '2026-12-04 08:00:00');

INSERT INTO message_recipients (message_id, student_id) VALUES
(1, 1), (1, 2), (1, 3), (1, 4), (1, 5);

-- Monthly statements for 2024..2030 (mirrors Flutter mock generator)
DELIMITER //
CREATE PROCEDURE IF NOT EXISTS seed_monthly_statements()
BEGIN
  DECLARE y INT DEFAULT 2024;
  DECLARE m INT DEFAULT 1;
  WHILE y <= 2030 DO
    SET m = 1;
    WHILE m <= 12 DO
      INSERT INTO monthly_statements (year, month, income_amount, expense_amount, balance, total_remaining)
      VALUES (
        y, m,
        1250000.00 + m * 25000.00 + (y - 2024) * 140000.00,
        850000.00 + m * 18000.00 + (y - 2024) * 75000.00,
        0, 0
      )
      ON DUPLICATE KEY UPDATE income_amount = VALUES(income_amount);
      SET m = m + 1;
    END WHILE;
    SET y = y + 1;
  END WHILE;
END//
DELIMITER ;

CALL seed_monthly_statements();

-- Fix balance column for seeded statements
UPDATE monthly_statements
SET balance = income_amount - expense_amount,
    total_remaining = 4500000.00 + (year - 2024) * 1200000.00 + month * (income_amount - expense_amount);

DROP PROCEDURE IF EXISTS seed_monthly_statements;
