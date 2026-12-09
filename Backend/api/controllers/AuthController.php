<?php
// PGDA Phil - Authentication controller

declare(strict_types=1);

require_once __DIR__ . '/../lib/Response.php';

class AuthController
{
    private PDO $pdo;
    private Auth $auth;
    private int $maxAttempts;
    private int $windowMinutes;

    public function __construct(PDO $pdo, Auth $auth, array $apiConfig = [])
    {
        $this->pdo = $pdo;
        $this->auth = $auth;
        $this->maxAttempts = (int)($apiConfig['login_max_attempts'] ?? 5);
        $this->windowMinutes = (int)($apiConfig['login_window_minutes'] ?? 15);
    }

    public function login(): void
    {
        $data = parseBody();
        $username = trim($data['username'] ?? '');
        $password = $data['password'] ?? '';

        if ($username === '' || $password === '') {
            Response::badRequest('Username and password are required.');
        }

        if ($this->isLockedOut($username)) {
            Response::error('Too many failed login attempts. Try again later.', 429);
        }

        $stmt = $this->pdo->prepare(
            'SELECT id, username, password_hash, role, roll_no FROM users WHERE username = ? LIMIT 1'
        );
        $stmt->execute([$username]);
        $user = $stmt->fetch();

        if ($user === false || !password_verify($password, $user['password_hash'])) {
            $this->recordFailedLogin($username);
            http_response_code(401);
            header('Content-Type: application/json; charset=utf-8');
            echo json_encode(['success' => false, 'error' => 'Incorrect username or password.']);
            exit;
        }

        $this->clearFailedLogins($username);
        $token = $this->auth->issueToken((int)$user['id']);

        http_response_code(200);
        header('Content-Type: application/json; charset=utf-8');
        echo json_encode([
            'success' => true,
            'token' => $token,
            'user' => [
                'id' => (int)$user['id'],
                'username' => $user['username'],
                'role' => $user['role'],
                'roll_no' => $user['roll_no'],
            ],
        ]);
        exit;
    }

    /** True when the username has too many recent failed logins. */
    private function isLockedOut(string $username): bool
    {
        $cutoff = date('Y-m-d H:i:s', time() - $this->windowMinutes * 60);
        $stmt = $this->pdo->prepare(
            'SELECT COUNT(*) FROM login_attempts
             WHERE username = ? AND attempted_at >= ?'
        );
        $stmt->execute([$username, $cutoff]);
        return (int)$stmt->fetchColumn() >= $this->maxAttempts;
    }

    private function recordFailedLogin(string $username): void
    {
        $ip = $_SERVER['REMOTE_ADDR'] ?? '';
        $stmt = $this->pdo->prepare(
            'INSERT INTO login_attempts (username, ip) VALUES (?, ?)'
        );
        $stmt->execute([$username, $ip]);
    }

    private function clearFailedLogins(string $username): void
    {
        $stmt = $this->pdo->prepare(
            'DELETE FROM login_attempts WHERE username = ?'
        );
        $stmt->execute([$username]);
    }

    public function logout(Auth $auth): void
    {
        $auth->revoke();
        Response::ok([], 'Signed out.');
    }

    public function me(Auth $auth): void
    {
        $user = $auth->requireAuth();
        Response::ok(['user' => [
            'id' => (int)$user['id'],
            'username' => $user['username'],
            'role' => $user['role'],
            'roll_no' => $user['roll_no'],
            'student_id' => $user['student_id'] ?? null,
            'name' => $user['name'] ?? null,
            'balance' => $user['balance'] !== null ? (float)$user['balance'] : null,
            'paid' => $user['paid'] !== null ? (float)$user['paid'] : null,
        ]]);
    }
}
