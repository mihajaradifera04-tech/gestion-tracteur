<?php
require __DIR__ . '/../vendor/autoload.php';
require __DIR__ . '/controllers.php';
Flight::set('db', Database::connect());
Flight::route('GET /', ['Pages', 'home']);
Flight::route('GET|POST /intervention', ['Pages', 'intervention']);
Flight::route('GET /jour', ['Pages', 'jour']);
Flight::route('GET|POST /salaires', ['Pages', 'salaires']);
Flight::route('GET /disponibilite', ['Pages', 'disponibilite']);
Flight::start();
