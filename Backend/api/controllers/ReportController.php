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
