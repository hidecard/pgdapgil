<?php
// PGDA Phil - PHP Backend Configuration
// Copy config.php.dist to config.php and adjust credentials as needed.

declare(strict_types=1);

// $_ENV is empty on some PHP setups, so also check getenv().
function pgda_env(string $key, string $default = ''): string
{
    $value = $_ENV[$key] ?? getenv($key);
    return $value === false || $value === '' ? $default : (string)$value;
}

return [
    'db' => [
        'host'     => pgda_env('DB_HOST', 'localhost'),
        'port'     => (int)pgda_env('DB_PORT', '3306'),
        'name'     => pgda_env('DB_NAME', 'pgda_phil'),
        'user'     => pgda_env('DB_USER', 'root'),
        // No password is baked in here: set DB_PASS in the environment
        // (or .env on the server). See Backend/.env.example.
        'pass'     => pgda_env('DB_PASS'),
        'charset'  => 'utf8mb4',
    ],
    'api' => [
        'base_url' => pgda_env('API_BASE_URL', 'http://localhost/pgda_phil/backend/api'),
        'token_ttl_seconds' => (int)pgda_env('TOKEN_TTL_SECONDS', (string)(7 * 24 * 60 * 60)), // 7 days
        // Comma-separated list of origins allowed to call the API, or '*'
        // to allow any origin (development only). Set ALLOWED_ORIGINS in
        // production, e.g. 'https://app.example.com,https://admin.example.com'.
        'allowed_origins' => array_values(array_filter(array_map(
            'trim',
            explode(',', pgda_env('ALLOWED_ORIGINS', '*'))
        ))),
        // Login rate limiting: at most this many failed logins per username
        // within the window below, then HTTP 429 until the window passes.
        'login_max_attempts' => (int)pgda_env('LOGIN_MAX_ATTEMPTS', '5'),
        'login_window_minutes' => (int)pgda_env('LOGIN_WINDOW_MINUTES', '15'),
    ],
];
