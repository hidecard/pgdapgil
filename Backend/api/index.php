<?php
// PGDA Phil - API front controller
// All Flutter requests go through this file (e.g. http://localhost/pgda_phil/backend/api/index.php/...)

declare(strict_types=1);

require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/lib/Response.php';
require_once __DIR__ . '/lib/Auth.php';

$cfg = require __DIR__ . '/../config.php';
$api = $cfg['api'];

// ---------- CORS ----------
// Only the origins configured in config.php (ALLOWED_ORIGINS) may call
// the API from a browser. '*' (the default) allows any origin.
$allowedOrigins = $cfg['api']['allowed_origins'] ?? ['*'];
$requestOrigin = $_SERVER['HTTP_ORIGIN'] ?? '';
if (in_array('*', $allowedOrigins, true)) {
    header('Access-Control-Allow-Origin: *');
} elseif ($requestOrigin !== '' && in_array($requestOrigin, $allowedOrigins, true)) {
    header('Access-Control-Allow-Origin: ' . $requestOrigin);
    header('Vary: Origin');
}
header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');
header('Content-Type: application/json; charset=utf-8');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

// ---------- Helpers ----------
function parseBody(): array
{
    $raw = file_get_contents('php://input');
    $data = json_decode($raw, true);
    return is_array($data) ? $data : [];
}

function pathParts(): array
{
    $uri = $_SERVER['REQUEST_URI'] ?? '/';
    $path = parse_url($uri, PHP_URL_PATH) ?? '/';
    $path = trim($path, '/');
    // Normalize common deployment path prefixes so the router works whether PHP
    // is served as /api/..., /Backend/api/..., /index.php/..., or under a subfolder
    // such as /pgda_phil/backend/api/....
    $prefixes = [
        'pgda_phil/backend/api/',
        'Backend/api/',
        'index.php/',
        'api/',
    ];
    foreach ($prefixes as $prefix) {
        if (str_starts_with($path, $prefix)) {
            $path = substr($path, strlen($prefix));
            break;
        }
    }
    return $path === '' ? [] : explode('/', $path);
}

function method(): string
{
    // support X-HTTP-Method-Override for PUT/PATCH/DELETE via POST
    $override = $_SERVER['HTTP_X_HTTP_METHOD_OVERRIDE'] ?? null;
    if ($override !== null && $_SERVER['REQUEST_METHOD'] === 'POST') {
        return strtoupper($override);
    }
    return strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');
}

// ---------- Controllers ----------
require_once __DIR__ . '/controllers/AuthController.php';
require_once __DIR__ . '/controllers/StudentController.php';
require_once __DIR__ . '/controllers/IncomeController.php';
require_once __DIR__ . '/controllers/ExpenseController.php';
require_once __DIR__ . '/controllers/MessageController.php';
require_once __DIR__ . '/controllers/ReportController.php';
require_once __DIR__ . '/controllers/GroupController.php';

$pdo  = $pdo; // from config/database.php
$auth = new Auth($pdo, $api['token_ttl_seconds']);

$segments = pathParts();
$method = method();

    // resource is the first segment (e.g. 'auth', 'students')
$resource = $segments[0] ?? '';
$id       = $segments[1] ?? null;
$sub      = $segments[2] ?? null; // e.g. 'response' for messages/{id}/response

    // Serve uploaded voucher files (e.g. /api/uploads/vouchers/xxx.jpg)
    if ($resource === 'uploads') {
        // Reject path traversal: only files inside the uploads directory
        // may be served, never '..' or absolute paths.
        $relative = array_slice($segments, 1);
        foreach ($relative as $part) {
            if ($part === '' || $part === '.' || $part === '..') {
                Response::notFound('File not found.');
            }
        }
        $uploadsDir = realpath(__DIR__ . '/../../uploads');
        $filePath = $uploadsDir === false
            ? null
            : realpath($uploadsDir . '/' . implode('/', $relative));
        if ($filePath !== false && $filePath !== null
            && str_starts_with($filePath, $uploadsDir . DIRECTORY_SEPARATOR)
            && is_file($filePath)) {
            $mime = mime_content_type($filePath);
            header('Content-Type: ' . $mime);
            header('Content-Length: ' . filesize($filePath));
            readfile($filePath);
            exit;
        }
        Response::notFound('File not found.');
    }

try {
    // ============ AUTH ============
    if ($resource === 'auth') {
        $ctrl = new AuthController($pdo, $auth, $cfg['api'] ?? []);
        if ($method === 'POST' && $id === 'login') {
            $ctrl->login();
        } elseif ($method === 'POST' && $id === 'logout') {
            $ctrl->logout($auth);
        } elseif ($method === 'GET' && $id === 'me') {
            $ctrl->me($auth);
        } else {
            Response::notFound('Auth endpoint not found.');
        }
        exit;
    }

    // All other endpoints require authentication.
    $user = $auth->requireAuth();

    // ============ STUDENTS ============
    if ($resource === 'students') {
        $ctrl = new StudentController($pdo, $auth, $user);
        if ($method === 'GET' && $id === null) {
            $ctrl->list();
        } elseif ($method === 'GET' && $id !== null) {
            if ($id === 'me') {
                $ctrl->me();
            } else {
                $ctrl->get((int)$id);
            }
        } elseif ($method === 'POST' && $id === null) {
            $ctrl->create();
        } elseif ($method === 'PUT' && $id !== null) {
            $ctrl->update((int)$id);
        } elseif ($method === 'DELETE' && $id !== null) {
            $ctrl->delete((int)$id);
        } else {
            Response::notFound('Student endpoint not found.');
        }
        exit;
    }

    // ============ INCOMES ============
    if ($resource === 'incomes') {
        $ctrl = new IncomeController($pdo, $auth, $user);
        if ($method === 'GET' && $id === null) {
            $ctrl->list();
        } elseif ($method === 'GET' && $id === 'mine') {
            $ctrl->mine();
        } elseif ($method === 'POST' && $id === null) {
            $ctrl->create();
        } elseif ($method === 'PUT' && $id !== null) {
            $ctrl->update((int)$id);
        } elseif ($method === 'DELETE' && $id !== null) {
            $ctrl->delete((int)$id);
        } else {
            Response::notFound('Income endpoint not found.');
        }
        exit;
    }

    // ============ EXPENSES ============
    if ($resource === 'expenses') {
        $ctrl = new ExpenseController($pdo, $auth, $user);
        if ($method === 'GET' && $id === null) {
            $ctrl->list();
        } elseif ($method === 'POST' && $id === null) {
            $ctrl->create();
        } elseif ($method === 'PUT' && $id !== null) {
            $ctrl->update((int)$id);
        } elseif ($method === 'DELETE' && $id !== null) {
            $ctrl->delete((int)$id);
        } else {
            Response::notFound('Expense endpoint not found.');
        }
        exit;
    }

    // ============ MESSAGES ============
    if ($resource === 'messages') {
        $ctrl = new MessageController($pdo, $auth, $user);
        if ($method === 'GET' && $id === null) {
            $ctrl->list();
        } elseif ($method === 'POST' && $id === null) {
            $ctrl->create();
        } elseif ($method === 'POST' && $id !== null && $sub === 'response') {
            $ctrl->respond((int)$id);
        } else {
            Response::notFound('Message endpoint not found.');
        }
        exit;
    }

    // ============ GROUPS ============
    if ($resource === 'groups') {
        $ctrl = new GroupController($pdo, $auth, $user);
        if ($method === 'GET' && $id === null) {
            $ctrl->list();
        } elseif ($method === 'GET' && $id !== null) {
            $ctrl->get((int)$id);
        } elseif ($method === 'POST' && $id === null) {
            $ctrl->create();
        } elseif ($method === 'PUT' && $id !== null) {
            $ctrl->update((int)$id);
        } elseif ($method === 'DELETE' && $id !== null) {
            $ctrl->delete((int)$id);
        } else {
            Response::notFound('Group endpoint not found.');
        }
        exit;
    }

    // ============ REPORTS ============
    if ($resource === 'reports') {
        $ctrl = new ReportController($pdo, $auth, $user);
        if ($method === 'GET' && $id === null) {
            $ctrl->list();
        } elseif ($method === 'GET' && $id === 'all-students') {
            $ctrl->allStudents();
        } elseif ($method === 'GET' && $id === 'export') {
            $ctrl->exportCsv();
        } elseif ($method === 'GET' && $id === 'monthly') {
            $ctrl->monthly();
        } elseif ($method === 'GET' && $id === 'student-contributions') {
            $ctrl->studentContributions();
        } else {
            Response::notFound('API resource not found.');
        }
        exit;
    }

    Response::notFound('API resource not found.');
} catch (Throwable $e) {
    error_log('PGDA API error: ' . $e->getMessage());
    Response::error('Internal server error.', 500);
}
