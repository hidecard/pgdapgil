<?php
// PGDA Phil - Simple token-based authentication

declare(strict_types=1);

require_once __DIR__ . '/../../config/database.php';

final class Auth
{
    private PDO $pdo;
    private int $ttl;

    public function __construct(PDO $pdo, int $ttl)
    {
        $this->pdo = $pdo;
        $this->ttl = $ttl;
    }

    /** Read Bearer token from Authorization header. */
    public function getToken(): ?string
    {
        $headers = getallheaders() ?: [];
        $auth = $headers['Authorization'] ?? $headers['authorization'] ?? null;
        error_log("AUTH GETTOKEN: headers=" . json_encode($headers) . ", auth=$auth");
        if ($auth === null || !preg_match('/^Bearer\s+(.+)$/i', $auth, $m)) {
            return null;
        }
        return $m[1];
    }

    /** Validate token and return the authenticated user row, or null. */
    public function user(): ?array
    {
        $token = $this->getToken();
        if ($token === null) {
            error_log("AUTH USER: no token");
            return null;
        }

        $stmt = $this->pdo->prepare(
            'SELECT u.id, u.username, u.role, u.roll_no, s.id AS student_id, s.name, s.balance, s.paid
             FROM api_tokens t
             JOIN users u ON u.id = t.user_id
             LEFT JOIN students s ON s.user_id = u.id
             WHERE t.token = ? AND t.expires_at > NOW()'
        );
        $stmt->execute([$token]);
        $user = $stmt->fetch() ?: null;
        error_log("AUTH USER: token=$token, user=" . json_encode($user));
        return $user;
    }

    /** Require authentication; send 401 if not logged in. */
    public function requireAuth(): array
    {
        $user = $this->user();
        if ($user === null) {
            Response::unauthorized('Please sign in.');
        }
        return $user;
    }

    /** Require admin role; send 403 if not admin. */
    public function requireAdmin(): array
    {
        $user = $this->requireAuth();
        if ($user['role'] !== 'admin') {
            Response::forbidden('Admin access required.');
        }
        return $user;
    }

    /** Issue a token for a user. */
    public function issueToken(int $userId): string
    {
        $token = bin2hex(random_bytes(32));
        $expires = date('Y-m-d H:i:s', time() + $this->ttl);
        $stmt = $this->pdo->prepare(
            'INSERT INTO api_tokens (user_id, token, expires_at) VALUES (?, ?, ?)'
        );
        $stmt->execute([$userId, $token, $expires]);
        return $token;
    }

    /** Revoke current token (logout). */
    public function revoke(): void
    {
        $token = $this->getToken();
        if ($token !== null) {
            $stmt = $this->pdo->prepare('DELETE FROM api_tokens WHERE token = ?');
            $stmt->execute([$token]);
        }
    }
}
