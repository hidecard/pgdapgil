<?php
// PGDA Phil - Expenses controller

declare(strict_types=1);

require_once __DIR__ . '/../lib/Response.php';

class ExpenseController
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

        $month = isset($_GET['month']) ? (int)$_GET['month'] : null;
        $year  = isset($_GET['year'])  ? (int)$_GET['year'] : null;

        $sql = 'SELECT id, date, amount, description, voucher_image FROM expenses WHERE 1=1';
        $params = [];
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

        Response::ok(['expenses' => array_map(fn($r) => [
            'id' => (int)$r['id'],
            'date' => $r['date'],
            'amount' => (float)$r['amount'],
            'description' => $r['description'],
            'voucher_image' => $r['voucher_image'],
        ], $rows)]);
    }

    public function create(): void
    {
        $this->auth->requireAdmin();

        $date     = $_POST['date'] ?? null;
        $amount   = isset($_POST['amount']) ? (float)$_POST['amount'] : 0;
        $desc     = trim($_POST['description'] ?? '');
        $voucher  = null;

        if ($date === null || $amount <= 0 || $desc === '') {
            Response::badRequest('date, amount, and description are required.');
        }

        // Handle voucher image upload. The client-supplied MIME type and
        // filename are never trusted: the real type is sniffed from the
        // file itself, and the extension comes from an allowlist, so a
        // '.php' (or double-extension) filename can never be saved.
        if (!empty($_FILES['voucher_image']['tmp_name'])) {
            $uploadDir = __DIR__ . '/../../uploads/vouchers';
            if (!is_dir($uploadDir)) {
                mkdir($uploadDir, 0777, true);
            }
            $file = $_FILES['voucher_image'];
            $allowedByMime = [
                'image/jpeg' => 'jpg',
                'image/png' => 'png',
                'image/webp' => 'webp',
                'image/gif' => 'gif',
            ];
            $detected = mime_content_type($file['tmp_name']);
            if ($detected === false || !isset($allowedByMime[$detected])) {
                Response::badRequest('Only JPG, PNG, WEBP, and GIF images are allowed.');
            }
            $filename = uniqid('voucher_', true) . '.' . $allowedByMime[$detected];
            $dest = $uploadDir . '/' . $filename;
            if (!move_uploaded_file($file['tmp_name'], $dest)) {
                Response::error('Failed to save voucher image.', 500);
            }
            $voucher = 'uploads/vouchers/' . $filename;
        }

        $this->pdo->beginTransaction();
        try {
            $stmt = $this->pdo->prepare(
                'INSERT INTO expenses (date, amount, description, voucher_image) VALUES (?, ?, ?, ?)'
            );
            $stmt->execute([$date, $amount, $desc, $voucher]);
            $expenseId = (int)$this->pdo->lastInsertId();

            // Deduct expense from all student balances (shared fund expense)
            $this->pdo->prepare('UPDATE students SET balance = balance - ?')
                ->execute([$amount]);

            $this->refreshMonthlyStatement($date);
            $this->pdo->commit();
        } catch (Throwable $e) {
            $this->pdo->rollBack();
            throw $e;
        }

        Response::ok([
            'expense' => [
                'id' => $expenseId,
                'date' => $date,
                'amount' => $amount,
                'description' => $desc,
                'voucher_image' => $voucher,
            ],
        ], 'Expense recorded.');


    }
    public function update(int $id): void
    {
        $this->auth->requireAdmin();
        $data = parseBody();
        $date = $data['date'] ?? null;
        $amount = isset($data['amount']) ? (float)$data['amount'] : 0;
        $desc = trim($data['description'] ?? '');
        $voucher = $data['voucher_image'] ?? null;
        if ($date === null || $amount <= 0 || $desc === '') {
            Response::badRequest('date, amount, description required.');
        }
        $old = $this->pdo->prepare('SELECT amount, date FROM expenses WHERE id = ?');
        $old->execute([$id]);
        $oldRow = $old->fetch();
        if ($oldRow === false) {
            Response::notFound('Expense not found.');
        }
        $oldAmount = (float)$oldRow['amount'];
        $oldDate = $oldRow['date'];

        $this->pdo->beginTransaction();
        try {
            // Shared fund: every student's balance was reduced by the old
            // amount, so give that back and deduct the new amount instead.
            $this->pdo->prepare('UPDATE students SET balance = balance + ? - ?')
                ->execute([$oldAmount, $amount]);
            $stmt = $this->pdo->prepare('UPDATE expenses SET date=?, amount=?, description=?, voucher_image=? WHERE id=?');
            $stmt->execute([$date, $amount, $desc, $voucher, $id]);
            $this->refreshMonthlyStatement($oldDate);
            if ($date !== $oldDate) {
                $this->refreshMonthlyStatement($date);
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
        $old = $this->pdo->prepare('SELECT amount, date, voucher_image FROM expenses WHERE id = ?');
        $old->execute([$id]);
        $oldRow = $old->fetch();
        if ($oldRow === false) {
            Response::notFound('Expense not found.');
        }
        $this->pdo->beginTransaction();
        try {
            $stmt = $this->pdo->prepare('DELETE FROM expenses WHERE id=?');
            $stmt->execute([$id]);
            // Give the shared deduction back to every student's balance.
            $this->pdo->prepare('UPDATE students SET balance = balance + ?')
                ->execute([(float)$oldRow['amount']]);
            $this->refreshMonthlyStatement($oldRow['date']);
            $this->pdo->commit();
        } catch (Throwable $e) {
            $this->pdo->rollBack();
            throw $e;
        }
        // Remove the voucher file, if there was one (only inside the
        // vouchers directory, never a path from the request).
        if (!empty($oldRow['voucher_image'])) {
            $file = __DIR__ . '/../../uploads/vouchers/' . basename((string)$oldRow['voucher_image']);
            if (is_file($file)) {
                @unlink($file);
            }
        }
        Response::ok(['deleted' => $stmt->rowCount()]);
    }

    /** Recompute the monthly statement for the month of $date. */
    private function refreshMonthlyStatement(string $date): void
    {
        $y = (int)substr($date, 0, 4);
        $m = (int)substr($date, 5, 2);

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

        $this->pdo->prepare(
            'UPDATE monthly_statements
             SET income_amount = ?, expense_amount = ?, balance = ?
             WHERE year = ? AND month = ?'
        )->execute([$inc, $exp, $balance, $y, $m]);
    }
}
