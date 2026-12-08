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

        // Handle voucher image upload
        if (!empty($_FILES['voucher_image']['tmp_name'])) {
            $uploadDir = __DIR__ . '/../../uploads/vouchers';
            if (!is_dir($uploadDir)) {
                mkdir($uploadDir, 0777, true);
            }
            $file = $_FILES['voucher_image'];
            $allowed = ['image/jpeg', 'image/png', 'image/webp', 'image/gif'];
            if (!in_array($file['type'] ?? '', $allowed, true)) {
                Response::badRequest('Only JPG, PNG, WEBP, and GIF images are allowed.');
            }
            $ext = pathinfo($file['name'], PATHINFO_EXTENSION);
            $filename = uniqid('voucher_', true) . '.' . $ext;
            $dest = $uploadDir . '/' . $filename;
            if (!move_uploaded_file($file['tmp_name'], $dest)) {
                Response::error('Failed to save voucher image.', 500);
            }
            $voucher = 'uploads/vouchers/' . $filename;
        }

        $stmt = $this->pdo->prepare(
            'INSERT INTO expenses (date, amount, description, voucher_image) VALUES (?, ?, ?, ?)'
        );
        $stmt->execute([$date, $amount, $desc, $voucher]);
        $expenseId = (int)$this->pdo->lastInsertId();

        // Deduct expense from all student balances (shared fund expense)
        $this->pdo->prepare('UPDATE students SET balance = balance - ?')
            ->execute([$amount]);

        $y = (int)substr($date, 0, 4);
        $m = (int)substr($date, 5, 2);

        $this->pdo->prepare(
            'INSERT INTO monthly_statements (year, month, income_amount, expense_amount, balance, total_remaining)
             VALUES (?, ?, 0, 0, 0, 0)
             ON DUPLICATE KEY UPDATE year = year'
        )->execute([$y, $m]);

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
        $stmt = $this->pdo->prepare('UPDATE expenses SET date=?, amount=?, description=?, voucher_image=? WHERE id=?');
        $stmt->execute([$date, $amount, $desc, $voucher, $id]);
        Response::ok(['updated' => $stmt->rowCount()]);
    }

    public function delete(int $id): void
    {
        $this->auth->requireAdmin();
        $stmt = $this->pdo->prepare('DELETE FROM expenses WHERE id=?');
        $stmt->execute([$id]);
        Response::ok(['deleted' => $stmt->rowCount()]);
    }
}
