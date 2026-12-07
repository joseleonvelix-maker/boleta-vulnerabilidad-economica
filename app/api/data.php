<?php
/**
 * Endpoint de datos agregados para los gráficos Highcharts
 * Uso: /api/data.php?tipo=condact|brecha|cbf|pobreza_sexo|iess|resumen
 * Estilo mysqli (igual al visto en clase)
 */

require_once 'config.php';

$tipo = $_GET['tipo'] ?? '';
$CBF  = 196.15; // CBF dic-2023 ($784.61, hogar de 4) / 4 = umbral per capita

switch ($tipo) {

    // 1. Distribución de jefes de hogar por condición laboral
    case 'condact':
        $sql = "SELECT condicion_laboral, COUNT(*) AS total
                FROM hogar_guayaquil_v
                WHERE condicion_laboral IS NOT NULL
                GROUP BY condicion_laboral
                ORDER BY total DESC";
        $result = $conn->query($sql);

        $rows = [];
        $suma = 0;
        while ($row = $result->fetch_assoc()) {
            $rows[] = $row;
            $suma += (int)$row['total'];
        }
        foreach ($rows as &$r) {
            $r['porcentaje'] = $suma ? round($r['total'] * 100 / $suma, 1) : 0;
        }
        echo json_encode($rows, JSON_NUMERIC_CHECK);
        break;

    // 2. Brecha de ingreso respecto al empleo adecuado
    case 'brecha':
        $sql = "SELECT condicion_laboral, AVG(ingpc_num) AS ingreso_promedio
                FROM hogar_guayaquil_v
                WHERE ingpc_num IS NOT NULL
                GROUP BY condicion_laboral";
        $result = $conn->query($sql);

        $rows = [];
        while ($row = $result->fetch_assoc()) $rows[] = $row;

        $ref = 0;
        foreach ($rows as $r) {
            if ($r['condicion_laboral'] === 'Empleo adecuado/pleno') {
                $ref = (float)$r['ingreso_promedio'];
            }
        }
        foreach ($rows as &$r) {
            $prom = (float)$r['ingreso_promedio'];
            $r['ingreso_promedio'] = round($prom, 0);
            $r['brecha_pct'] = $ref > 0 ? round(($ref - $prom) / $ref * 100, 1) : 0;
        }
        usort($rows, fn($a, $b) => $b['brecha_pct'] <=> $a['brecha_pct']);
        echo json_encode($rows, JSON_NUMERIC_CHECK);
        break;

    // 3. Cobertura de la Canasta Básica Familiar por condición laboral
    case 'cbf':
        $sql = "SELECT condicion_laboral, cubre_canasta, COUNT(*) AS n
                FROM hogar_guayaquil_v
                WHERE cubre_canasta <> 'Sin dato'
                GROUP BY condicion_laboral, cubre_canasta";
        $result = $conn->query($sql);

        $data = [];
        while ($r = $result->fetch_assoc()) {
            $cl = $r['condicion_laboral'];
            if (!isset($data[$cl])) $data[$cl] = ['si' => 0, 'no' => 0];
            if ($r['cubre_canasta'] === 'Si cubre CBF') $data[$cl]['si'] += (int)$r['n'];
            else $data[$cl]['no'] += (int)$r['n'];
        }
        $out = [];
        foreach ($data as $cl => $v) {
            $tot = $v['si'] + $v['no'];
            $out[] = [
                'condicion_laboral' => $cl,
                'pct_no_cubre' => $tot ? round($v['no'] * 100 / $tot, 1) : 0,
                'pct_si_cubre' => $tot ? round($v['si'] * 100 / $tot, 1) : 0,
            ];
        }
        usort($out, fn($a, $b) => $b['pct_no_cubre'] <=> $a['pct_no_cubre']);
        echo json_encode($out, JSON_NUMERIC_CHECK);
        break;

    // 4. Pobreza por condición laboral y sexo
    case 'pobreza_sexo':
        $sql = "SELECT condicion_laboral, sexo,
                       SUM(CASE WHEN es_pobre='Pobre' THEN 1 ELSE 0 END) AS pobres,
                       COUNT(*) AS total
                FROM hogar_guayaquil_v
                WHERE es_pobre <> 'Sin dato' AND sexo IS NOT NULL
                GROUP BY condicion_laboral, sexo";
        $result = $conn->query($sql);

        $rows = [];
        while ($row = $result->fetch_assoc()) {
            $row['pct_pobre'] = $row['total'] ? round($row['pobres'] * 100 / $row['total'], 1) : 0;
            $rows[] = $row;
        }
        echo json_encode($rows, JSON_NUMERIC_CHECK);
        break;

    // 5. Acceso al IESS por condición laboral
    case 'iess':
        $sql = "SELECT condicion_laboral,
                       SUM(CASE WHEN tiene_iess='Si tiene IESS' THEN 1 ELSE 0 END) AS con_iess,
                       COUNT(*) AS total
                FROM hogar_guayaquil_v
                WHERE tiene_iess <> 'Sin dato'
                GROUP BY condicion_laboral";
        $result = $conn->query($sql);

        $rows = [];
        while ($row = $result->fetch_assoc()) {
            $row['pct_iess'] = $row['total'] ? round($row['con_iess'] * 100 / $row['total'], 1) : 0;
            $rows[] = $row;
        }
        usort($rows, fn($a, $b) => $b['pct_iess'] <=> $a['pct_iess']);
        echo json_encode($rows, JSON_NUMERIC_CHECK);
        break;

    // 6. Indicadores resumen para el encabezado
    case 'resumen':
        $total  = (int)$conn->query("SELECT COUNT(*) AS c FROM hogar_guayaquil_v")->fetch_assoc()['c'];
        $noCbf  = (int)$conn->query("SELECT COUNT(*) AS c FROM hogar_guayaquil_v WHERE cubre_canasta='No cubre CBF'")->fetch_assoc()['c'];
        $pobres = (int)$conn->query("SELECT COUNT(*) AS c FROM hogar_guayaquil_v WHERE es_pobre='Pobre'")->fetch_assoc()['c'];
        $ingpcProm = (float)$conn->query("SELECT AVG(ingpc_num) AS m FROM hogar_guayaquil_v WHERE ingpc_num IS NOT NULL")->fetch_assoc()['m'];

        echo json_encode([
            'total_hogares'  => $total,
            'pct_no_cbf'     => $total ? round($noCbf * 100 / $total, 1) : 0,
            'pct_pobres'     => $total ? round($pobres * 100 / $total, 1) : 0,
            'ingpc_promedio' => round($ingpcProm, 0),
            'cbf'            => $CBF,
        ], JSON_NUMERIC_CHECK);
        break;

    default:
        http_response_code(400);
        echo json_encode(['error' => 'Tipo de consulta no válido. Use: condact, brecha, cbf, pobreza_sexo, iess, resumen']);
}

$conn->close();
