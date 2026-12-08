<?php
$path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
if (preg_match('/\.(?:png|jpg|jpeg|gif|css|js|ico|svg)$/', $path)) {
    return false;
}
require 'api/index.php';
