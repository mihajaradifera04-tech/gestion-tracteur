<?php

$uri = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$fichier = __DIR__ . $uri;

if ($uri !== '/' && is_file($fichier)) {
    return false;
}

require __DIR__ . '/index.php';