<?php
/**
 * Conexión a MySQL (XAMPP) — estilo mysqli visto en clase
 * Proyecto: Impacto del desempleo y subempleo - Guayaquil 2023
 */

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');

$servername = "localhost";
$username   = "root";
$password   = "";              // cambiar si su MySQL tiene contraseña
$dbname     = "economia_guayaquil";

$conn = new mysqli($servername, $username, $password, $dbname);

if ($conn->connect_error) {
    http_response_code(500);
    echo json_encode([
        'error'   => 'No se pudo conectar a la base de datos',
        'detalle' => $conn->connect_error
    ]);
    exit;
}

$conn->set_charset("utf8mb4");
