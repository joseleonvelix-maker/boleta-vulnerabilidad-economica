-- Corrige cubre_canasta en MySQL (XAMPP) sin repetir la migracion.
-- Umbral per capita: CBF $784.61 / 4 = $196.15 (antes se comparaba contra $784.61).
-- Ejecutar en phpMyAdmin -> base economia_guayaquil -> pestaña SQL.

UPDATE hogar_guayaquil
SET cubre_canasta = CASE
    WHEN CAST(REPLACE(ingpc, ',', '.') AS DECIMAL(10,2)) >= 196.15 THEN 'Si cubre CBF'
    ELSE 'No cubre CBF'
END
WHERE cubre_canasta <> 'Sin dato';

-- Verificacion: debe dar No cubre = 3877 (37.1 %) y Si cubre = 6565 (62.9 %)
SELECT cubre_canasta, COUNT(*) AS n,
       ROUND(COUNT(*) * 100 / SUM(COUNT(*)) OVER (), 1) AS pct
FROM hogar_guayaquil
WHERE cubre_canasta <> 'Sin dato'
GROUP BY cubre_canasta;
