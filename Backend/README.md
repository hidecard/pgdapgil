# PGDA Phil - Student Fund Management
# PHP REST API Backend for the Flutter frontend

## Folder structure
Backend/
├── schema.sql            # MySQL schema + seed data
├── config.php            # App configuration (DB credentials, base URL)
├── config/
│   └── database.php      # PDO connection
├── api/
│   ├── .htaccess         # URL rewrite to front controller
│   ├── index.php         # API router + CORS
│   ├── lib/
│   │   ├── Response.php  # JSON response helper
│   │   └── Auth.php      # Bearer-token auth
│   └── controllers/
│       ├── AuthController.php
│       ├── StudentController.php
│       ├── IncomeController.php
│       ├── ExpenseController.php
│       ├── MessageController.php
│       └── ReportController.php

## Requirements
- PHP 8.1+
- MySQL 5.7+ / MariaDB
- PDO MySQL extension enabled
- Apache with mod_rewrite (or Nginx equivalent)

## Setup

1. Create the database and import the schema:
   mysql -u root -p < Backend/schema.sql

2. Set the DB credentials as environment variables (see
   `Backend/.env.example`). `config.php` reads `DB_HOST`, `DB_PORT`,
   `DB_NAME`, `DB_USER` and `DB_PASS` from the environment — no database
   password is stored in the code. If `DB_PASS` is not set, the backend
   tries to connect with an empty password and will fail on a server
   whose DB user has a password, so set it before first use.
   Existing databases also need the migrations in `Backend/migrations/`:
   `002_add_groups.sql` (groups) and `003_add_login_attempts.sql`
   (login rate limiting).

3. Point your web server at the `Backend/api` directory so that:
   http://localhost/pgda_phil/backend/api/index.php/...

   works. The `.htaccess` handles clean URLs (e.g. `/api/auth/login`).

## Default accounts (seed data)
All passwords are `123456`. Change them before any real use — the seed
password is public knowledge. Logins are rate-limited (5 failed attempts
per username in 15 minutes, then HTTP 429).

| Username | Role |
|----------|------|
| admin    | admin |
| STU-001  | student |
| STU-002  | student |
| STU-003  | student |
| STU-004  | student |
| STU-005  | student |

## API endpoints (all JSON)

Auth:
- POST   /api/auth/login          {username, password} -> {token, user}
- POST   /api/auth/logout                         -> revokes token
- GET    /api/auth/me             Authorization: Bearer <token>

Students (admin-only except /me):
- GET    /api/students
- GET    /api/students/:id
- GET    /api/students/me
- POST   /api/students  (admin) {name, roll_no, balance?, paid?, password?} -> 201 {student}
         Creates the student AND their login account: the roll number is the
         username, the password defaults to `123456` when omitted (min 6 chars
         when given). Duplicate roll number -> 409. Missing name/roll_no or
         negative balance/paid -> 422.
- PUT    /api/students/:id (admin) {name, roll_no, balance?, paid?}
         Renames the linked login account too when the roll number changes.
         Unknown id -> 404, duplicate roll number -> 409.
- DELETE /api/students/:id (admin)
         Deletes the student, their login account, and (via FK cascade) their
         incomes, message recipients and response. Unknown id -> 404.

Incomes:
- GET    /api/incomes?month=&year=&student_id=
- GET    /api/incomes/mine  (student) — the signed-in student's own
         contributions, optionally ?month=&year=
- POST   /api/incomes  (admin) {student_id, date, amount, description}

Expenses:
- GET    /api/expenses?month=&year=
- POST   /api/expenses  (admin) {date, amount, description, voucher_image?}

Messages:
- GET    /api/messages                            (admin: all / student: mine)
- POST   /api/messages        (admin) {text, student_ids: [..]}
- POST   /api/messages/:id/response (student) {response}

Groups (GET: any signed-in user, write: admin-only):
- GET    /api/groups
- GET    /api/groups/:id
- POST   /api/groups  (admin) {name, description?, student_ids: [..]} -> 201 {group}
- PUT    /api/groups/:id (admin) {name, description?, student_ids: [..]}
         Replaces the member list. Unknown id -> 404, unknown student id -> 422.
- DELETE /api/groups/:id (admin)
         Unknown id -> 404. Members are removed with the group (FK cascade).
         Existing databases need the new tables first:
         `mysql -u root -p pgda_phil < backend/migrations/002_add_groups.sql`
         (fresh installs get them from schema.sql).

Reports:
- GET    /api/reports/monthly?month=&year=
- GET    /api/reports/student-contributions?month=&year=
         Contributors for that month; each student now also carries their
         `incomes` rows for the month (used by the student Reports page).
- GET    /api/reports/all-students
         Every student with all-time `total` contributed and
         `contribution_count` (used by the student Reports page).
- GET    /api/reports/export?month=&year= (admin)
         The month's transactions as a CSV download (incomes + expenses
         + totals). The Flutter app shows it in a copyable dialog.

Security notes:
- DB credentials come from environment variables (`DB_HOST`, `DB_NAME`,
  `DB_USER`, `DB_PASS`); no password is stored in the code. Copy
  `Backend/.env.example` and fill in real values on the server.
- Login is rate-limited (5 failed attempts per username in 15 minutes,
  then HTTP 429). Existing databases need
  `mysql -u root -p pgda_phil < backend/migrations/003_add_login_attempts.sql`.
- Auth tokens are never written to logs. CORS is restricted by
  `ALLOWED_ORIGINS` (default `*` for development only).
- Voucher uploads are validated by sniffing the file's real type and only
  allow JPG/PNG/WEBP/GIF; `/uploads/...` serving rejects path traversal.

## Connecting Flutter

Set the API base URL in your Flutter service layer, e.g.:
  const String baseUrl = 'http://10.0.2.2/pgda_phil/backend/api'; // Android emulator
  const String baseUrl = 'http://localhost/pgda_phil/backend/api'; // iOS simulator / web

Attach the token on authenticated requests:
  headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'}

## Security notes
- Passwords are stored with `password_hash`/`password_verify` (bcrypt).
- All queries use prepared statements (PDO).
- Tokens are random bytes with a configurable TTL (default 7 days).
- For production, restrict CORS origins, rate-limit login, and serve over HTTPS.
