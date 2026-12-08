<?php
// PGDA Phil - Students controller

declare(strict_types=1);

require_once __DIR__ . '/../lib/Response.php';

class StudentController
{
    private PDO $pdo;
    private Auth $auth;
    private array $user;

    public function __construct(PDO $pdo, Auth $auth, array $user)
    {
        $this->pdo = $pdo;
        $this->auth = $auth;
        $this->user = $user;
    }

    public function list(): void
    {
        $this->auth->requireAdmin();
        $stmt = $this->pdo->query(
            'SELECT s.id, s.name, s.roll_no, s.balance, s.paid,
                    sr.response IS NOT NULL AS has_responded, sr.response
             FROM students s
             LEFT JOIN student_responses sr ON sr.student_id = s.id
             ORDER BY s.roll_no ASC'
        );
        $rows = $stmt->fetchAll();
        Response::ok(['students' => array_map(fn($r) => [
            'id' => (int)$r['id'],
            'name' => $r['name'],
            'roll_no' => $r['roll_no'],
            'balance' => (float)$r['balance'],
            'paid' => (float)$r['paid'],
            'has_responded' => (bool)($r['has_responded'] ?? false),
            'response' => $r['response'],
        ], $rows)]);
    }

    public function get(int $id): void
    {
        $this->auth->requireAdmin();
        $stmt = $this->pdo->prepare(
            'SELECT id, name, roll_no, balance, paid FROM students WHERE id = ? LIMIT 1'
        );
        $stmt->execute([$id]);
        $row = $stmt->fetch();
        if ($row === false) {
            Response::notFound('Student not found.');
        }
        Response::ok(['student' => [
            'id' => (int)$row['id'],
            'name' => $row['name'],
            'roll_no' => $row['roll_no'],
            'balance' => (float)$row['balance'],
            'paid' => (float)$row['paid'],
        ]]);
    }

    public function create(): void
    {
        $this->auth->requireAdmin();
        $data = parseBody();
        $name = trim($data['name'] ?? '');
        $rollNo = trim($data['roll_no'] ?? '');
        $balance = $data['balance'] ?? 0;
        $paid = $data['paid'] ?? 0;
        $password = $data['password'] ?? '123456';
        if ($name === '' || $rollNo === '') {
            Response::error('name and roll_no are required.', 422);
        }
        if (!is_numeric($balance) || !is_numeric($paid)
            || (float)$balance < 0 || (float)$paid < 0) {
            Response::error('balance and paid must be numbers of 0 or more.', 422);
        }
        if (!is_string($password) || strlen($password) < 6) {
            Response::error('password must be at least 6 characters.', 422);
        }

        // A student also needs a login account: in this system the roll
        // number is the username (see seed data in schema.sql), so creating
        // a student creates the matching users row in the same transaction.
        // NOTE: the old code called Response::ok(..., 201) — the second
        // argument is a string $message, so under strict_types that threw
        // a TypeError and the client got a 500 even though the row was
        // inserted. Use Response::json(..., 201) instead.
        try {
            $this->pdo->beginTransaction();

            $dup = $this->pdo->prepare(
                'SELECT id FROM students WHERE roll_no = ? LIMIT 1'
            );
            $dup->execute([$rollNo]);
            if ($dup->fetch() !== false) {
                $this->pdo->rollBack();
                Response::error(
                    'A student with this roll number already exists.', 409
                );
            }
            $dupUser = $this->pdo->prepare(
                'SELECT id FROM users WHERE username = ? LIMIT 1'
            );
            $dupUser->execute([$rollNo]);
            if ($dupUser->fetch() !== false) {
                $this->pdo->rollBack();
                Response::error(
                    'A login account with this roll number already exists.', 409
                );
            }

            $userStmt = $this->pdo->prepare(
                'INSERT INTO users (username, password_hash, role, roll_no)
                 VALUES (?, ?, \'student\', ?)'
            );
            $userStmt->execute([
                $rollNo,
                password_hash($password, PASSWORD_DEFAULT),
                $rollNo,
            ]);
            $userId = (int)$this->pdo->lastInsertId();

            $stmt = $this->pdo->prepare(
                'INSERT INTO students (user_id, name, roll_no, balance, paid)
                 VALUES (?, ?, ?, ?, ?)'
            );
            $stmt->execute([
                $userId, $name, $rollNo, (float)$balance, (float)$paid,
            ]);
            $studentId = (int)$this->pdo->lastInsertId();

            $this->pdo->commit();
        } catch (PDOException $e) {
            if ($this->pdo->inTransaction()) {
                $this->pdo->rollBack();
            }
            if ((int)($e->getCode()) === 23000) {
                Response::error(
                    'A student with this roll number already exists.', 409
                );
            }
            throw $e;
        }

        Response::json([
            'success' => true,
            'message' => 'Student created. Login username is the roll number.',
            'student' => [
                'id' => $studentId,
                'user_id' => $userId,
                'name' => $name,
                'roll_no' => $rollNo,
                'balance' => (float)$balance,
                'paid' => (float)$paid,
                'has_responded' => false,
                'response' => null,
            ],
        ], 201);
    }

    public function update(int $id): void
    {
        $this->auth->requireAdmin();
        $data = parseBody();
        $name = trim($data['name'] ?? '');
        $rollNo = trim($data['roll_no'] ?? '');
        $balance = $data['balance'] ?? 0;
        $paid = $data['paid'] ?? 0;
        if ($name === '' || $rollNo === '') {
            Response::error('name and roll_no are required.', 422);
        }
        if (!is_numeric($balance) || !is_numeric($paid)
            || (float)$balance < 0 || (float)$paid < 0) {
            Response::error('balance and paid must be numbers of 0 or more.', 422);
        }

        $existing = $this->pdo->prepare(
            'SELECT id, user_id FROM students WHERE id = ? LIMIT 1'
        );
        $existing->execute([$id]);
        $row = $existing->fetch();
        if ($row === false) {
            Response::notFound('Student not found.');
        }
        $userId = $row['user_id'] !== null ? (int)$row['user_id'] : null;

        try {
            $this->pdo->beginTransaction();

            // Roll number must stay unique (excluding this student).
            $dup = $this->pdo->prepare(
                'SELECT id FROM students WHERE roll_no = ? AND id <> ? LIMIT 1'
            );
            $dup->execute([$rollNo, $id]);
            if ($dup->fetch() !== false) {
                $this->pdo->rollBack();
                Response::error(
                    'Another student already uses this roll number.', 409
                );
            }

            $stmt = $this->pdo->prepare(
                'UPDATE students SET name=?, roll_no=?, balance=?, paid=? WHERE id=?'
            );
            $stmt->execute([
                $name, $rollNo, (float)$balance, (float)$paid, $id,
            ]);

            // Keep the login account in sync: the roll number is the
            // username, so a roll-number change must rename the user too.
            if ($userId !== null) {
                $userStmt = $this->pdo->prepare(
                    'UPDATE users SET username=?, roll_no=? WHERE id=?'
                );
                $userStmt->execute([$rollNo, $rollNo, $userId]);
            }

            $this->pdo->commit();
        } catch (PDOException $e) {
            if ($this->pdo->inTransaction()) {
                $this->pdo->rollBack();
            }
            if ((int)($e->getCode()) === 23000) {
                Response::error(
                    'Another student already uses this roll number.', 409
                );
            }
            throw $e;
        }

        Response::ok(['student' => [
            'id' => $id,
            'name' => $name,
            'roll_no' => $rollNo,
            'balance' => (float)$balance,
            'paid' => (float)$paid,
        ]]);
    }

    public function me(): void
    {
        $this->auth->requireAuth();
        if ($this->user['role'] !== 'student') {
            Response::forbidden('Student access required.');
        }
        $stmt = $this->pdo->prepare(
            'SELECT s.id, s.name, s.roll_no, s.balance, s.paid,
                    sr.response IS NOT NULL AS has_responded, sr.response
             FROM students s
             LEFT JOIN student_responses sr ON sr.student_id = s.id
             WHERE s.user_id = ? LIMIT 1'
        );
        $stmt->execute([$this->user['id']]);
        $row = $stmt->fetch();
        if ($row === false) {
            Response::notFound('Student profile not found.');
        }
        Response::ok(['student' => [
            'id' => (int)$row['id'],
            'name' => $row['name'],
            'roll_no' => $row['roll_no'],
            'balance' => (float)$row['balance'],
            'paid' => (float)$row['paid'],
            'has_responded' => (bool)($row['has_responded'] ?? false),
            'response' => $row['response'],
        ]]);
    }

    public function delete(int $id): void
    {
        $this->auth->requireAdmin();

        $existing = $this->pdo->prepare(
            'SELECT id, user_id FROM students WHERE id = ? LIMIT 1'
        );
        $existing->execute([$id]);
        $row = $existing->fetch();
        if ($row === false) {
            Response::notFound('Student not found.');
        }
        $userId = $row['user_id'] !== null ? (int)$row['user_id'] : null;

        // Delete the login account too, otherwise the removed student
        // could still sign in (and /students/me would then 404).
        // Incomes, message recipients and responses are removed by the
        // ON DELETE CASCADE foreign keys on the students table.
        $this->pdo->beginTransaction();
        if ($userId !== null) {
            $userStmt = $this->pdo->prepare('DELETE FROM users WHERE id=?');
            $userStmt->execute([$userId]);
        }
        $stmt = $this->pdo->prepare('DELETE FROM students WHERE id=?');
        $stmt->execute([$id]);
        $this->pdo->commit();

        Response::ok(['deleted' => $stmt->rowCount()]);
    }
}