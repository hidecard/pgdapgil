<?php
// PGDA Phil - Incomes controller

declare(strict_types=1);

require_once __DIR__ . '/../lib/Response.php';

class IncomeController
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

        $studentId = isset($_GET['student_id']) ? (int)$_GET['student_id'] : null;
        $month     = isset($_GET['month'])     ? (int)$_GET['month'] : null;
        $year      = isset($_GET['year'])      ? (int)$_GET['year'] : null;

        $sql = 'SELECT i.id, i.student_id, i.date, i.amount, i.description,
                       s.name AS student_name, s.roll_no
                FROM incomes i
                JOIN students s ON s.id = i.student_id
                WHERE 1=1';
        $params = [];

        if ($studentId !== null) {
            $sql .= ' AND i.student_id = ?';
            $params[] = $studentId;
        }
        if ($year !== null) {
            $sql .= ' AND YEAR(i.date) = ?';
            $params[] = $year;
        }
        if ($month !== null) {
            $sql .= ' AND MONTH(i.date) = ?';
            $params[] = $month;
        }
        $sql .= ' ORDER BY i.date DESC, i.id DESC';

        $stmt = $this->pdo->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll();

        Response::ok(['incomes' => array_map(fn($r) => [
            'id' => (int)$r['id'],
            'student_id' => (int)$r['student_id'],
            'student_name' => $r['student_name'],
            'student_roll_no' => $r['roll_no'],
            'date' => $r['date'],
            'amount' => (float)$r['amount'],
            'description' => $r['description'],
        ], $rows)]);
    }

    /** The signed-in student's own contributions (student only). */
    public function mine(): void
    {
        $this->auth->requireAuth();
        if ($this->user['role'] !== 'student') {
            Response::forbidden('Student access required.');
        }
        $studentId = $this->user['student_id'] ?? null;
        if ($studentId === null) {
            $lookup = $this->pdo->prepare(
                'SELECT id FROM students WHERE user_id = ? LIMIT 1'
            );
            $lookup->execute([$this->user['id']]);
            $row = $lookup->fetch();
            $studentId = $row === false ? null : (int)$row['id'];
        }
        if ($studentId === null) {
            Response::notFound('Student profile not found.');
        }

        $month = isset($_GET['month']) ? (int)$_GET['month'] : null;
        $year  = isset($_GET['year']) ? (int)$_GET['year'] : null;
        $sql = 'SELECT id, student_id, date, amount, description
                FROM incomes WHERE student_id = ?';
        $params = [$studentId];
        if ($year !== null) {
            $sql .= ' AND YEAR(date) = ?';
            $params[] = $year;
        }
        if ($month !== null) {
            $sql .= ' AND MONTH(date) = ?';
            $params[] = $month;
        }
        $sql .= ' ORDER BY date DESC, id DESC';
        $stmt = $this->pdo->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll();
        Response::ok(['incomes' => array_map(fn($r) => [
            'id' => (int)$r['id'],
            'student_id' => (int)$r['student_id'],
            'date' => $r['date'],
            'amount' => (float)$r['amount'],
            'description' => $r['description'],
        ], $rows)]);
    }

    public function create(): void
    {
        $this->auth->requireAdmin();

        $data = parseBody();
        $studentId = isset($data['student_id']) ? (int)$data['student_id'] : null;
        $date      = $data['date'] ?? null;
        $amount    = isset($data['amount']) ? (float)$data['amount'] : 0;
        $desc      = trim($data['description'] ?? '');

        if ($studentId === null || $date === null || $amount <= 0 || $desc === '') {
            Response::badRequest('student_id, date, amount, and description are required.');
        }

        $this->pdo->beginTransaction();
        try {
            $stmt = $this->pdo->prepare(
                'INSERT INTO incomes (student_id, date, amount, description) VALUES (?, ?, ?, ?)'
            );
            $stmt->execute([$studentId, $date, $amount, $desc]);
            $incomeId = (int)$this->pdo->lastInsertId();

            $this->refreshMonthlyStatement($date, $amount, 0);

            // Update student balance and paid
            $this->pdo->prepare('UPDATE students SET balance = balance + ?, paid = paid + ? WHERE id = ?')
                ->execute([$amount, $amount, $studentId]);
            $this->pdo->commit();
        } catch (Throwable $e) {
            $this->pdo->rollBack();
            throw $e;
        }

        Response::ok([
            'income' => [
                'id' => $incomeId,
                'student_id' => $studentId,
                'date' => $date,
                'amount' => $amount,
                'description' => $desc,
            ],
        ], 'Income recorded.');
    }

    public function update(int $id): void
    {
        $this->auth->requireAdmin();
        $data = parseBody();
        $studentId = isset($data['student_id']) ? (int)$data['student_id'] : null;
        $date = $data['date'] ?? null;
        $amount = isset($data['amount']) ? (float)$data['amount'] : 0;
        $desc = trim($data['description'] ?? '');
        if ($studentId === null || $date === null || $amount <= 0 || $desc === '') {
            Response::badRequest('student_id, date, amount, description required.');
        }
        $old = $this->pdo->prepare('SELECT student_id, amount, date FROM incomes WHERE id = ?');
        $old->execute([$id]);
        $oldRow = $old->fetch();
        if ($oldRow === false) {
            Response::notFound('Income not found.');
        }
        $oldStudentId = (int)$oldRow['student_id'];
        $oldAmount = (float)$oldRow['amount'];
        $oldDate = $oldRow['date'];

        $this->pdo->beginTransaction();
        try {
            // Take the old contribution back from the old student, then
            // add the new one to the (possibly different) student, so
            // paid/balance never drift when an income is edited.
            $this->pdo->prepare(
                'UPDATE students SET balance = balance - ?, paid = paid - ? WHERE id = ?'
            )->execute([$oldAmount, $oldAmount, $oldStudentId]);
            $this->pdo->prepare(
                'UPDATE students SET balance = balance + ?, paid = paid + ? WHERE id = ?'
            )->execute([$amount, $amount, $studentId]);
            $stmt = $this->pdo->prepare('UPDATE incomes SET student_id=?, date=?, amount=?, description=? WHERE id=?');
            $stmt->execute([$studentId, $date, $amount, $desc, $id]);
            $this->refreshMonthlyStatement($oldDate, 0, 0);
            if ($date !== $oldDate) {
                $this->refreshMonthlyStatement($date, 0, 0);
            }
            $this->pdo->commit();
        } catch (Throwable $e) {
            $this->pdo->rollBack();
            throw $e;
        }
        Response::ok(['updated' => $stmt->rowCount()]);
    }

    public function delete(int $id): void
    {
        $this->auth->requireAdmin();
        // fetch to adjust student paid
        $stmt = $this->pdo->prepare('SELECT student_id, amount, date FROM incomes WHERE id=?');
        $stmt->execute([$id]);
        $row = $stmt->fetch();
        if ($row === false) {
            Response::notFound('Income not found.');
        }
        $this->pdo->beginTransaction();
        try {
            $del = $this->pdo->prepare('DELETE FROM incomes WHERE id=?');
            $del->execute([$id]);
            // Take back both paid and balance (create() added both).
            $this->pdo->prepare(
                'UPDATE students SET balance = balance - ?, paid = paid - ? WHERE id = ?'
            )->execute([(float)$row['amount'], (float)$row['amount'], (int)$row['student_id']]);
            $this->refreshMonthlyStatement($row['date'], 0, 0);
            $this->pdo->commit();
        } catch (Throwable $e) {
            $this->pdo->rollBack();
            throw $e;
        }
        Response::ok(['deleted' => $del->rowCount()]);
    }

    private function refreshMonthlyStatement(string $date, float $incomeDelta, float $expenseDelta): void
    {
        $y = (int)substr($date, 0, 4);
        $m = (int)substr($date, 5, 2);

        // Ensure the row exists (portable upsert: SELECT, then INSERT or
        // UPDATE, so this also works outside MySQL).
        $exists = $this->pdo->prepare(
            'SELECT id FROM monthly_statements WHERE year = ? AND month = ? LIMIT 1'
        );
        $exists->execute([$y, $m]);
        if ($exists->fetch() === false) {
            $this->pdo->prepare(
                'INSERT INTO monthly_statements (year, month, income_amount, expense_amount, balance, total_remaining)
                 VALUES (?, ?, 0, 0, 0, 0)'
            )->execute([$y, $m]);
        }

        // recompute aggregates from transactions for that month
        $incStmt = $this->pdo->prepare(
            'SELECT COALESCE(SUM(amount),0) FROM incomes WHERE YEAR(date)=? AND MONTH(date)=?'
        );
        $incStmt->execute([$y, $m]);
        $inc = (float)$incStmt->fetchColumn();
        $expStmt = $this->pdo->prepare(
            'SELECT COALESCE(SUM(amount),0) FROM expenses WHERE YEAR(date)=? AND MONTH(date)=?'
        );
        $expStmt->execute([$y, $m]);
        $exp = (float)$expStmt->fetchColumn();
        $balance = $inc - $exp;

        $totalStmt = $this->pdo->prepare(
            'SELECT COALESCE(SUM(paid),0) FROM students'
        );
        $totalStmt->execute();
        $totalRemaining = (float)$totalStmt->fetchColumn() + ($balance * 0);

        $this->pdo->prepare(
            'UPDATE monthly_statements
             SET income_amount = ?, expense_amount = ?, balance = ?, total_remaining = ?
             WHERE year = ? AND month = ?'
        )->execute([$inc, $exp, $balance, $totalRemaining, $y, $m]);
    }
}
