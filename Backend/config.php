<?php
// PGDA Phil - PHP Backend Configuration
// Copy config.php.dist to config.php and adjust credentials as needed.

declare(strict_types=1);

return [
    'db' => [
        'host'     => $_ENV['DB_HOST'] ?? 'localhost',
        'port'     => (int)($_ENV['DB_PORT'] ?? 3306),
        'name'     => $_ENV['DB_NAME'] ?? 'pgda_phil',
        'user'     => $_ENV['DB_USER'] ?? 'root',
        'pass'     => $_ENV['DB_PASS'] ?? 'admin123',
        'charset'  => 'utf8mb4',
    ],
    'api' => [
        'base_url' => $_ENV['API_BASE_URL'] ?? 'http://localhost/pgda_phil/backend/api',
        'token_ttl_seconds' => (int)($_ENV['TOKEN_TTL_SECONDS'] ?? 7 * 24 * 60 * 60), // 7 days
    ],
];
