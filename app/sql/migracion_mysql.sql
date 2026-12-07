-- ============================================================
-- MIGRACION: SQL Server (dbProyecto.hogar_guayaquil) -> MySQL (XAMPP)
-- Proyecto: Impacto del desempleo y subempleo en el consumo
--           de los hogares ecuatorianos - Guayaquil 2023
-- ============================================================
--
-- PASO 1 (en SQL Server Management Studio):
--   Clic derecho sobre la base dbProyecto -> Tasks -> Export Data
--   Origen: dbo.hogar_guayaquil
--   Destino: Flat File Destination -> hogar_guayaquil.csv
--   Delimitador: coma (,)
--   Incluir encabezados: Sí
--
-- PASO 2 (en phpMyAdmin de XAMPP):
--   1) Crear base de datos: economia_guayaquil
--   2) Ejecutar este script completo (crea la tabla)
--   3) Ir a la tabla hogar_guayaquil -> pestaña "Importar"
--      -> seleccionar hogar_guayaquil.csv
--      -> Formato: CSV, columnas separadas por coma
--      -> Primera línea contiene encabezados: Sí
-- ============================================================

CREATE DATABASE IF NOT EXISTS economia_guayaquil
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

USE economia_guayaquil;

DROP TABLE IF EXISTS hogar_guayaquil;

CREATE TABLE hogar_guayaquil (
  id                     INT AUTO_INCREMENT PRIMARY KEY,
  id_hogar               VARCHAR(50),
  upm                    VARCHAR(50),
  estrato                VARCHAR(10),
  fexp                   VARCHAR(50),
  condact                VARCHAR(5),
  condicion_laboral      VARCHAR(50),
  ingrl                  VARCHAR(20),
  ingpc                  VARCHAR(20),
  cubre_canasta          VARCHAR(20),
  pobreza                VARCHAR(5),
  es_pobre               VARCHAR(20),
  epobreza               VARCHAR(5),
  es_pobre_extremo       VARCHAR(20),
  sexo                   VARCHAR(10),
  p03                    VARCHAR(5),
  afiliacion_seg_social  VARCHAR(50),
  asiste_clases          VARCHAR(20),
  nivel_instruccion      VARCHAR(50),
  sabe_leer_escribir     VARCHAR(30),
  categoria_ocupacion    VARCHAR(50),
  tiene_iess             VARCHAR(30),
  tiene_seguro_medico    VARCHAR(30),
  recibe_bono_dh         VARCHAR(30),
  tipo_vivienda          VARCHAR(50),
  vi06                   VARCHAR(5),
  material_piso          VARCHAR(60),
  servicio_sanitario     VARCHAR(50),
  fuente_agua            VARCHAR(50),
  tipo_alumbrado         VARCHAR(50),
  tiene_internet         VARCHAR(30),
  tenencia_vivienda      VARCHAR(50),
  usuario                VARCHAR(25),
  fecha                  DATETIME,
  estado                 CHAR(1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- VISTA: hogar_guayaquil_v
-- Limpia los campos numéricos (coma decimal -> punto) para
-- que el backend PHP los use directamente en los gráficos.
-- ============================================================

CREATE OR REPLACE VIEW hogar_guayaquil_v AS
SELECT
  id, id_hogar,
  condicion_laboral,
  CAST(REPLACE(ingrl, ',', '.') AS DECIMAL(10,2)) AS ingrl_num,
  CAST(REPLACE(ingpc, ',', '.') AS DECIMAL(10,2)) AS ingpc_num,
  cubre_canasta,
  es_pobre,
  es_pobre_extremo,
  sexo,
  CAST(p03 AS UNSIGNED)                            AS edad,
  nivel_instruccion,
  tiene_iess,
  tiene_seguro_medico,
  recibe_bono_dh,
  tipo_vivienda,
  CAST(vi06 AS UNSIGNED)                           AS cuartos,
  material_piso,
  servicio_sanitario,
  fuente_agua,
  tenencia_vivienda
FROM hogar_guayaquil;

-- Verificación rápida
SELECT COUNT(*) AS total_hogares FROM hogar_guayaquil;
SELECT condicion_laboral, COUNT(*) AS n
FROM hogar_guayaquil
GROUP BY condicion_laboral
ORDER BY n DESC;
