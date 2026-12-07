# Datos
Los datos crudos NO se suben al repositorio (pesan >100 MB).
Descargar de INEC: ENEMDU anual 2023 (CSV, personas y vivienda) en https://www.ecuadorencifras.gob.ec/enemdu-anual/
Importar a SQL Server como `personas_enemdu_2023` y `vivienda_enemdu_2023` (todas las columnas VARCHAR) y ejecutar `sql/01_pipeline_limpio.sql`.
