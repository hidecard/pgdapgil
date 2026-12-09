<?php
// PGDA Phil - Reports controller

declare(strict_types=1);

require_once __DIR__ . '/../lib/Response.php';

class ReportController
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
        $stmt = $this->pdo->query(
            'SELECT year, month, income_amount, expense_amount, balance, total_remaining
             FROM monthly_statements ORDER BY year DESC, month DESC'
        );
        $rows = $stmt->fetchAll();
        Response::ok(['statements' => array_map(fn($r) => [
            'year' => (int)$r['year'],
            'month' => (int)$r['month'],
            'income_amount' => (float)$r['income_amount'],
            'expense_amount' => (float)$r['expense_amount'],
            'balance' => (float)$r['balance'],
            'total_remaining' => (float)$r['total_remaining'],
        ], $rows)]);
    }

    public function monthly(): void
    {
        // admin can view any month; student views current/selected month too (read-only)
        $month = isset($_GET['month']) ? (int)$_GET['month'] : null;
        $year  = isset($_GET['year'])  ? (int)$_GET['year'] : null;

        if ($year === null || $month === null) {
            Response::badRequest('month and year are required.');
        }

        $stmt = $this->pdo->prepare(
            'SELECT year, month, income_amount, expense_amount, balance, total_remaining
             FROM monthly_statements WHERE year = ? AND month = ? LIMIT 1'
        );
        $stmt->execute([$year, $month]);
        $row = $stmt->fetch();
        if ($row === false) {
            Response::notFound('No statement for this period.');
        }

        Response::ok(['statement' => [
            'year' => (int)$row['year'],
            'month' => (int)$row['month'],
            'income_amount' => (float)$row['income_amount'],
            'expense_amount' => (float)$row['expense_amount'],
            'balance' => (float)$row['balance'],
            'total_remaining' => (float)$row['total_remaining'],
        ]]);
    }

    public function studentContributions(): void
    {
        $month = isset($_GET['month']) ? (int)$_GET['month'] : null;
        $year  = isset($_GET['year'])  ? (int)$_GET['year'] : null;

        if ($year === null || $month === null) {
            Response::badRequest('month and year are required.');
        }

        $stmt = $this->pdo->prepare(
            'SELECT s.id, s.name, s.roll_no,
                    COUNT(i.id) AS contribution_count,
                    COALESCE(SUM(i.amount), 0) AS total
             FROM students s
             LEFT JOIN incomes i ON i.student_id = s.id
                 AND YEAR(i.date) = ? AND MONTH(i.date) = ?
             GROUP BY s.id, s.name, s.roll_no
             HAVING contribution_count > 0
             ORDER BY total DESC'
        );
        $stmt->execute([$year, $month]);
        $rows = $stmt->fetchAll();

        $totalStmt = $this->pdo->prepare(
            'SELECT COALESCE(SUM(amount),0) FROM incomes WHERE YEAR(date)=? AND MONTH(date)=?'
        );
        $totalStmt->execute([$year, $month]);
        $totalIncome = (float)$totalStmt->fetchColumn();

        // Per-student income rows for the month, so the app can show the
        // contribution detail sheet without another request.
        $incStmt = $this->pdo->prepare(
            'SELECT id, student_id, date, amount, description FROM incomes
             WHERE YEAR(date) = ? AND MONTH(date) = ?
             ORDER BY date DESC, id DESC'
        );
        $incStmt->execute([$year, $month]);
        $incomesByStudent = [];
        foreach ($incStmt->fetchAll() as $inc) {
            $incomesByStudent[(int)$inc['student_id']][] = [
                'id' => (int)$inc['id'],
                'student_id' => (int)$inc['student_id'],
                'date' => $inc['date'],
                'amount' => (float)$inc['amount'],
                'description' => $inc['description'],
            ];
        }

        Response::ok([
            'month' => $month,
            'year' => $year,
            'total_income' => $totalIncome,
            'students' => array_map(fn($r) => [
                'id' => (int)$r['id'],
                'name' => $r['name'],
                'roll_no' => $r['roll_no'],
                'contribution_count' => (int)$r['contribution_count'],
                'total' => (float)$r['total'],
                'incomes' => $incomesByStudent[(int)$r['id']] ?? [],
            ], $rows),
        ]);
    }

    /** Monthly transactions as CSV (admin only): incomes + expenses + totals. */
    public function exportCsv(): void
    {
        $this->auth->requireAdmin();
        $month = isset($_GET['month']) ? (int)$_GET['month'] : null;
        $year  = isset($_GET['year']) ? (int)$_GET['year'] : null;
        if ($year === null || $month === null || $month < 1 || $month > 12) {
            Response::badRequest('month and year are required.');
        }

        $incStmt = $this->pdo->prepare(
            'SELECT i.date, s.name AS student_name, s.roll_no, i.amount, i.description
             FROM incomes i JOIN students s ON s.id = i.student_id
             WHERE YEAR(i.date) = ? AND MONTH(i.date) = ?
             ORDER BY i.date ASC, i.id ASC'
        );
        $incStmt->execute([$year, $month]);
        $expStmt = $this->pdo->prepare(
            'SELECT date, amount, description FROM expenses
             WHERE YEAR(date) = ? AND MONTH(date) = ?
             ORDER BY date ASC, id ASC'
        );
        $expStmt->execute([$year, $month]);

        $csv = function (string $value): string {
            $value = str_replace('"', '""', $value);
            return str_contains($value, ',') || str_contains($value, '"') || str_contains($value, "\n")
                ? '"' . $value . '"'
                : $value;
        };

        $lines = ['Date,Type,Student,Description,Amount (MMK)'];
        $totalIncome = 0.0;
        foreach ($incStmt->fetchAll() as $row) {
            $totalIncome += (float)$row['amount'];
            $lines[] = implode(',', [
                $row['date'], 'Income', $csv($row['student_name'] . ' (' . $row['roll_no'] . ')'),
                $csv($row['description']), number_format((float)$row['amount'], 2, '.', ''),
            ]);
        }
        $totalExpense = 0.0;
        foreach ($expStmt->fetchAll() as $row) {
            $totalExpense += (float)$row['amount'];
            $lines[] = implode(',', [
                $row['date'], 'Expense', '', $csv($row['description']),
                number_format((float)$row['amount'], 2, '.', ''),
            ]);
        }
        $lines[] = '';
        $lines[] = 'Total income (MMK),' . number_format($totalIncome, 2, '.', '');
        $lines[] = 'Total expenses (MMK),' . number_format($totalExpense, 2, '.', '');
        $lines[] = 'Net balance (MMK),' . number_format($totalIncome - $totalExpense, 2, '.', '');

        $filename = sprintf('pgda-phil-%04d-%02d.csv', $year, $month);
        header('Content-Type: text/csv; charset=utf-8');
        header('Content-Disposition: attachment; filename="' . $filename . '"');
        header('Cache-Control: no-store');
        echo implode("\n", $lines) . "\n";
        exit;
    }

    /** All students with their all-time totals (any signed-in user). */
    public function allStudents(): void
    {
        $stmt = $this->pdo->query(
            'SELECT s.id, s.name, s.roll_no,
                    COUNT(i.id) AS contribution_count,
                    COALESCE(SUM(i.amount), 0) AS total,
                    MAX(i.date) AS last_contribution
             FROM students s
             LEFT JOIN incomes i ON i.student_id = s.id
             GROUP BY s.id, s.name, s.roll_no
             ORDER BY total DESC, s.name ASC'
        );
        $rows = $stmt->fetchAll();
        Response::ok(['students' => array_map(fn($r) => [
            'id' => (int)$r['id'],
            'name' => $r['name'],
            'roll_no' => $r['roll_no'],
            'contribution_count' => (int)$r['contribution_count'],
            'total' => (float)$r['total'],
            'last_contribution' => $r['last_contribution'],
        ], $rows)]);
    }
}
