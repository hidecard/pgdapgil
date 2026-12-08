<?php
// PGDA Phil - Authentication controller

declare(strict_types=1);

require_once __DIR__ . '/../lib/Response.php';

class AuthController
{
    private PDO $pdo;
    private Auth $auth;

    public function __construct(PDO $pdo, Auth $auth)
    {
        $this->pdo = $pdo;
        $this->auth = $auth;
    }

    public function login(): void
    {
        $data = parseBody();
        $username = trim($data['username'] ?? '');
        $password = $data['password'] ?? '';

        if ($username === '' || $password === '') {
            Response::badRequest('Username and password are required.');
        }

        $stmt = $this->pdo->prepare(
            'SELECT id, username, password_hash, role, roll_no FROM users WHERE username = ? LIMIT 1'
        );
        $stmt->execute([$username]);
        $user = $stmt->fetch();

        if ($user === false || !password_verify($password, $user['password_hash'])) {
            http_response_code(401);
            header('Content-Type: application/json; charset=utf-8');
            echo json_encode(['success' => false, 'error' => 'Incorrect username or password.']);
            exit;
        }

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
