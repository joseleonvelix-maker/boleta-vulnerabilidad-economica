<?php
/**
 * Simulador de Vulnerabilidad Económica
 * Aplica los coeficientes REALES de los modelos ajustados en R
 * (MCO sobre log(ingpc) y LOGIT sobre probabilidad de pobreza)
 * entrenados con hogar_guayaquil - Guayaquil 2023 (n=10,477)
 *
 * Referencia de categorías (nivel base = 0 en cada variable):
 *   condicion_laboral = "Empleo adecuado/pleno"
 *   sexo               = "Hombre"
 *   nivel_instruccion  = "Ninguno"
 *   formal (IESS)      = 0 (No tiene IESS)
 */

require_once 'config.php';

$CBF = 196.15; // CBF dic-2023 ($784.61, hogar de 4) / 4 = umbral per capita, comparable con ingpc

// ---------- Leer datos del formulario (POST JSON) ----------
$input = json_decode(file_get_contents('php://input'), true);

$condicion   = $input['condicion_laboral'] ?? 'Empleo adecuado/pleno';
$sexo        = $input['sexo'] ?? 'Hombre';
$edad        = isset($input['edad']) ? (float)$input['edad'] : 30;
$instruccion = $input['nivel_instruccion'] ?? 'Ninguno';
$tieneIess   = isset($input['tiene_iess']) ? (bool)$input['tiene_iess'] : false;
$viviendaAd  = isset($input['vivienda_adecuada']) ? (bool)$input['vivienda_adecuada'] : true;
$personas    = isset($input['n_personas']) ? (float)$input['n_personas'] : 4;
$cuartos     = isset($input['n_cuartos']) ? (float)$input['n_cuartos'] : 3;

if ($cuartos <= 0) $cuartos = 1;
$hacinamiento = $personas / $cuartos;

// ============================================================
// MODELO MCO — variable dependiente: log(ingpc)
// Coeficientes reales del modelo ajustado en R (ver r/modelo_guayaquil.R)
// ============================================================
$mco_intercepto = 5.3092588;

$mco_condicion = [
    'Empleo adecuado/pleno'          => 0.0,
    'Otro empleo no adecuado'        => -0.4939232,
    'Subempleo por insuf. de horas'  => -0.6011642,
    'Desempleo oculto'               => -0.2219699,
    'Desempleo abierto'              => -0.8306726,
    'Empleo no remunerado'           => -0.7453091,
    'Inactivo'                       => -0.4386343,
];

$mco_sexo = ['Hombre' => 0.0, 'Mujer' => -0.0371333];

$mco_instruccion = [
    'Ninguno'                    => 0.0,
    'Educacion basica'           => 0.3417881,
    'Secundaria'                 => 0.0993677,
    'Bachillerato'               => 0.2145712,
    'Superior no universitario'  => 0.4717165,
    'Superior universitario'     => 0.5300635,
    'Posgrado'                   => 0.6025139,
];

$mco_edad_coef              = 0.0100655;
$mco_formal_coef            = 0.0276558;
$mco_vivienda_adecuada_coef = -0.0727656;
$mco_hacinamiento_coef      = -0.2480161;

$log_ingpc = $mco_intercepto
    + ($mco_condicion[$condicion]     ?? 0)
    + ($mco_sexo[$sexo]               ?? 0)
    + ($mco_instruccion[$instruccion] ?? 0)
    + $mco_edad_coef * $edad
    + $mco_formal_coef * ($tieneIess ? 1 : 0)
    + $mco_vivienda_adecuada_coef * ($viviendaAd ? 1 : 0)
    + $mco_hacinamiento_coef * $hacinamiento;

$ingpc_estimado = exp($log_ingpc);

// ============================================================
// MODELO LOGIT — variable dependiente: probabilidad de pobreza
// Coeficientes reales del modelo ajustado en R
// ============================================================
$logit_intercepto = -0.797030;

$logit_condicion = [
    'Empleo adecuado/pleno'          => 0.0,
    'Otro empleo no adecuado'        => 2.268137,
    'Subempleo por insuf. de horas'  => 2.758781,
    'Desempleo oculto'               => 0.539711,
    'Desempleo abierto'              => 2.695669,
    'Empleo no remunerado'           => 3.396668,
    'Inactivo'                       => 2.448803,
];

$logit_sexo = ['Hombre' => 0.0, 'Mujer' => 0.240561];

$logit_instruccion = [
    'Ninguno'                    => 0.0,
    'Educacion basica'           => -1.247636,
    'Secundaria'                 => -0.713881,
    'Bachillerato'               => -1.323514,
    'Superior no universitario'  => -2.282815,
    'Superior universitario'     => -2.953735,
    'Posgrado'                   => -2.929539,
];

$logit_edad_coef   = -0.046859;
$logit_formal_coef = -0.605602;

$logit_z = $logit_intercepto
    + ($logit_condicion[$condicion]     ?? 0)
    + ($logit_sexo[$sexo]               ?? 0)
    + ($logit_instruccion[$instruccion] ?? 0)
    + $logit_edad_coef * $edad
    + $logit_formal_coef * ($tieneIess ? 1 : 0);

$prob_pobreza = 1 / (1 + exp(-$logit_z));

// ============================================================
// Comparación con el promedio real del grupo (consulta a MySQL)
// ============================================================
$condicion_esc = $conn->real_escape_string($condicion);
$sqlGrupo = "SELECT AVG(ingpc_num) AS prom, COUNT(*) AS n
             FROM hogar_guayaquil_v
             WHERE condicion_laboral = '{$condicion_esc}' AND ingpc_num IS NOT NULL";
$grupo = $conn->query($sqlGrupo)->fetch_assoc();
$conn->close();

// ============================================================
// Respuesta
// ============================================================
$cubreCanasta = $ingpc_estimado >= $CBF;

echo json_encode([
    'ingpc_estimado'      => round($ingpc_estimado, 2),
    'cubre_canasta'       => $cubreCanasta,
    'brecha_cbf'          => round($CBF - $ingpc_estimado, 2),
    'porcentaje_cbf'      => round($ingpc_estimado / $CBF * 100, 1),
    'probabilidad_pobreza'=> round($prob_pobreza * 100, 1),
    'nivel_riesgo'        => $prob_pobreza >= 0.5 ? 'alto' :
                              ($prob_pobreza >= 0.2 ? 'medio' : 'bajo'),
    'hacinamiento'        => round($hacinamiento, 2),
    'grupo_comparacion'   => [
        'condicion_laboral' => $condicion,
        'ingreso_promedio_real' => $grupo['prom'] ? round($grupo['prom'], 2) : null,
        'n_hogares_grupo'   => (int)($grupo['n'] ?? 0),
    ],
    'cbf_referencia' => $CBF,
]);
