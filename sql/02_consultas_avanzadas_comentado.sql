-- =====================================================
-- consultas analiticas avanzadas - script comentado
-- proyecto: impacto del desempleo y subempleo
-- base: hogar_guayaquil - guayaquil 2023
-- =====================================================
-- NOTA TECNICA:
-- ingpc viene como varchar con coma decimal (ej: '132,5')
-- por eso usamos replace(ingpc,',','.') antes de cada cast
-- esto convierte '132,5' en '132.5' que sql server si entiende
-- isnumeric() y ltrim/rtrim filtran valores vacios o nulos
-- =====================================================


-- =====================================================
-- CONSULTA 1: ingreso promedio y desviacion por condicion laboral
-- =====================================================
-- Muestra la brecha económica entre tipos de empleo.
-- El subempleo gana en promedio 55% menos que el empleo adecuado.
-- El desempleo abierto gana 64% menos.
-- Hallazgo clave: incluso el empleo adecuado ($463 promedio)
-- no cubre la canasta básica per cápita ($196.15 = CBF $784.61 / 4)
-- =====================================================
select
    condicion_laboral,
    count(*) as total_hogares,
    cast(avg(cast(replace(ingpc,',','.') as float)) as decimal(10,2)) as ingreso_promedio,
    cast(stdev(cast(replace(ingpc,',','.') as float)) as decimal(10,2)) as desviacion_std
from hogar_guayaquil
where isnumeric(replace(ingpc,',','.')) = 1
and ltrim(rtrim(ingpc)) <> ''
group by condicion_laboral
order by ingreso_promedio desc


-- =====================================================
-- CONSULTA 2: brecha de ingreso vs empleo adecuado
-- =====================================================
-- Calcula cuánto menos gana cada grupo comparado con
-- el empleo adecuado, en valor absoluto y porcentual.
-- Usa subconsulta para obtener el ingreso de referencia
-- del empleo adecuado y lo resta a cada grupo.
-- Hallazgo: subempleo tiene brecha del 55%, desempleo 64%
-- =====================================================
select
    condicion_laboral,
    cast(avg(cast(replace(ingpc,',','.') as float)) as decimal(10,2)) as ingreso_promedio,
    -- brecha en dolares: cuanto menos gana vs empleo adecuado
    cast(
        (select avg(cast(replace(ingpc,',','.') as float))
         from hogar_guayaquil
         where condicion_laboral = 'Empleo adecuado/pleno'
         and isnumeric(replace(ingpc,',','.')) = 1)
        - avg(cast(replace(ingpc,',','.') as float))
    as decimal(10,2)) as brecha_en_dolares,
    -- brecha en porcentaje
    cast(
        ((select avg(cast(replace(ingpc,',','.') as float))
          from hogar_guayaquil
          where condicion_laboral = 'Empleo adecuado/pleno'
          and isnumeric(replace(ingpc,',','.')) = 1)
         - avg(cast(replace(ingpc,',','.') as float)))
        * 100.0 /
        (select avg(cast(replace(ingpc,',','.') as float))
         from hogar_guayaquil
         where condicion_laboral = 'Empleo adecuado/pleno'
         and isnumeric(replace(ingpc,',','.')) = 1)
    as decimal(10,1)) as brecha_porcentual
from hogar_guayaquil
where isnumeric(replace(ingpc,',','.')) = 1
and ltrim(rtrim(ingpc)) <> ''
group by condicion_laboral
order by ingreso_promedio desc


-- =====================================================
-- CONSULTA 3: cobertura de canasta basica por condicion y sexo
-- =====================================================
-- Cruza condicion laboral + sexo del jefe de hogar con
-- la proxy cubre_canasta que ya calculamos en SQL.
-- Revela si las jefas de hogar tienen mayor vulnerabilidad
-- que los jefes hombres dentro de cada grupo laboral.
-- Hallazgo esperado: mujeres subempleadas son las más vulnerables
-- =====================================================
select
    condicion_laboral,
    sexo,
    count(*) as total,
    sum(case when cubre_canasta = 'No cubre CBF' then 1 else 0 end) as no_cubre,
    cast(
        sum(case when cubre_canasta = 'No cubre CBF' then 1 else 0 end) * 100.0
        / count(*)
    as decimal(5,1)) as pct_no_cubre_cbf
from hogar_guayaquil
where cubre_canasta <> 'Sin dato'
group by condicion_laboral, sexo
order by condicion_laboral, sexo


-- =====================================================
-- CONSULTA 4: perfil de pobreza extrema
-- =====================================================
-- Triple cruce: condicion laboral + educacion + sexo
-- vs tasa de pobreza extrema.
-- having count(*) >= 10 elimina grupos muy pequeños
-- que darían porcentajes poco representativos.
-- Responde: ¿qué combinación de factores concentra
-- la mayor pobreza extrema en Guayaquil 2023?
-- =====================================================
select
    condicion_laboral,
    nivel_instruccion,
    sexo,
    count(*) as total,
    sum(case when es_pobre_extremo = 'Pobre extremo' then 1 else 0 end) as n_pobres_extremos,
    cast(
        sum(case when es_pobre_extremo = 'Pobre extremo' then 1 else 0 end) * 100.0
        / count(*)
    as decimal(5,1)) as pct_pobreza_extrema
from hogar_guayaquil
where es_pobre_extremo <> 'Sin dato'
group by condicion_laboral, nivel_instruccion, sexo
having count(*) >= 10
order by pct_pobreza_extrema desc


-- =====================================================
-- CONSULTA 5: indice de precariedad habitacional
-- =====================================================
-- Cuenta cuántos de los 4 servicios básicos le faltan
-- a los hogares de cada condición laboral:
--   1. agua de red pública
--   2. alcantarillado público
--   3. electricidad de red pública
--   4. acceso a internet
-- Si tiene el servicio = 0 carencias, si no tiene = 1 carencia
-- Promedio de carencias por hogar revela precariedad habitacional
-- Hallazgo: a mayor precariedad laboral, más carencias de servicios
-- =====================================================
select
    condicion_laboral,
    -- suma total de carencias en todos los hogares del grupo
    sum(case when fuente_agua = 'Red publica' then 0 else 1 end +
        case when servicio_sanitario = 'Red publica de alcantarillado' then 0 else 1 end +
        case when tipo_alumbrado = 'Red empresa electrica publica' then 0 else 1 end +
        case when tiene_internet = 'Si tiene internet' then 0 else 1 end) as total_carencias,
    count(*) as total_hogares,
    -- promedio de carencias por hogar (entre 0 y 4)
    cast(
        sum(case when fuente_agua = 'Red publica' then 0 else 1 end +
            case when servicio_sanitario = 'Red publica de alcantarillado' then 0 else 1 end +
            case when tipo_alumbrado = 'Red empresa electrica publica' then 0 else 1 end +
            case when tiene_internet = 'Si tiene internet' then 0 else 1 end) * 1.0
        / count(*)
    as decimal(5,2)) as promedio_carencias_por_hogar
from hogar_guayaquil
group by condicion_laboral
order by promedio_carencias_por_hogar desc


-- =====================================================
-- CONSULTA 6: acceso a proteccion social
-- =====================================================
-- Compara el porcentaje de hogares con IESS, seguro médico
-- y bono de desarrollo humano por condición laboral.
-- Revela la brecha de protección social entre formales e informales.
-- El IESS es el proxy más fuerte de empleo formal.
-- Esperado: empleo adecuado tiene casi 100% de IESS,
-- subempleo y cuenta propia tienen muy bajo porcentaje.
-- =====================================================
select
    condicion_laboral,
    count(*) as total,
    sum(case when tiene_iess = 'Si tiene IESS' then 1 else 0 end) as con_iess,
    cast(sum(case when tiene_iess = 'Si tiene IESS' then 1 else 0 end) * 100.0
         / count(*) as decimal(5,1)) as pct_con_iess,
    sum(case when tiene_seguro_medico = 'Si tiene seguro medico' then 1 else 0 end) as con_seguro,
    cast(sum(case when tiene_seguro_medico = 'Si tiene seguro medico' then 1 else 0 end) * 100.0
         / count(*) as decimal(5,1)) as pct_con_seguro,
    sum(case when recibe_bono_dh = 'Si recibe BDH' then 1 else 0 end) as recibe_bono,
    cast(sum(case when recibe_bono_dh = 'Si recibe BDH' then 1 else 0 end) * 100.0
         / count(*) as decimal(5,1)) as pct_recibe_bono
from hogar_guayaquil
group by condicion_laboral
order by pct_con_iess desc


-- =====================================================
-- CONSULTA 7: condicion laboral segun nivel educativo
-- =====================================================
-- Usa OVER(PARTITION BY) para calcular porcentajes
-- dentro de cada nivel educativo.
-- Responde: dentro de los que tienen primaria, ¿cuántos
-- tienen empleo adecuado vs subempleo vs desempleo?
-- OVER(PARTITION BY) es una función de ventana (window function)
-- permite calcular totales por grupo sin usar subqueries
-- =====================================================
select
    nivel_instruccion,
    condicion_laboral,
    count(*) as total,
    cast(count(*) * 100.0 /
        sum(count(*)) over (partition by nivel_instruccion)
    as decimal(5,1)) as pct_dentro_nivel
from hogar_guayaquil
group by nivel_instruccion, condicion_laboral
order by nivel_instruccion, total desc


-- =====================================================
-- CONSULTA 8: triple vulnerabilidad
-- =====================================================
-- Identifica los hogares que sufren las tres dimensiones
-- de vulnerabilidad simultáneamente:
--   1. Precariedad laboral (subempleo, desempleo, no adecuado)
--   2. Pobreza por ingresos
--   3. Sin servicios básicos adecuados (agua o alcantarillado)
-- Este es el grupo más vulnerable de Guayaquil 2023.
-- El porcentaje del total revela la magnitud del problema.
-- =====================================================
select
    condicion_laboral,
    count(*) as total_triple_vulnerabilidad,
    cast(count(*) * 100.0 /
        (select count(*) from hogar_guayaquil)
    as decimal(5,2)) as pct_del_total_guayaquil
from hogar_guayaquil
where condicion_laboral in ('Subempleo por insuf. de horas',
                             'Desempleo abierto',
                             'Otro empleo no adecuado',
                             'Desempleo oculto')
and es_pobre = 'Pobre'
and (fuente_agua <> 'Red publica'
     or servicio_sanitario <> 'Red publica de alcantarillado')
group by condicion_laboral
order by total_triple_vulnerabilidad desc


-- =====================================================
-- CONSULTA 9: calidad de vivienda por condicion laboral
-- =====================================================
-- Clasifica las viviendas en adecuadas vs precarias vs inquilinato
-- y calcula el porcentaje de vivienda precaria por grupo laboral.
-- Vivienda precaria = mediagua, rancho, covacha, choza
-- Vivienda adecuada = casa/villa, departamento
-- Revela si la precariedad laboral se traduce en
-- precariedad habitacional.
-- =====================================================
select
    condicion_laboral,
    sum(case when tipo_vivienda in ('Casa o villa',
        'Departamento en edificio') then 1 else 0 end) as vivienda_adecuada,
    sum(case when tipo_vivienda in ('Mediagua','Rancho',
        'Covacha','Choza') then 1 else 0 end) as vivienda_precaria,
    sum(case when tipo_vivienda = 'Cuarto en casa de inquilinato'
        then 1 else 0 end) as inquilinato,
    cast(
        sum(case when tipo_vivienda in ('Mediagua','Rancho',
            'Covacha','Choza') then 1 else 0 end) * 100.0
        / count(*)
    as decimal(5,1)) as pct_vivienda_precaria
from hogar_guayaquil
group by condicion_laboral
order by pct_vivienda_precaria desc


-- =====================================================
-- CONSULTA 10: resumen ejecutivo del proyecto
-- =====================================================
-- Una sola tabla que consolida los indicadores clave
-- del proyecto por condicion laboral.
-- Esta tabla puede ir directamente en el informe final.
-- Incluye: n hogares, % del total, ingreso promedio,
-- % que no cubre CBF, % pobres, % con IESS.
-- nullif() evita division por cero en grupos sin dato.
-- =====================================================
select
    condicion_laboral,
    count(*) as n_hogares,
    -- porcentaje que representa cada grupo del total
    cast(count(*) * 100.0 / sum(count(*)) over() as decimal(5,1)) as pct_hogares,
    -- ingreso per capita promedio
    cast(avg(cast(replace(ingpc,',','.') as float)) as decimal(10,0)) as ingpc_promedio,
    -- porcentaje que no cubre la canasta basica familiar
    cast(sum(case when cubre_canasta = 'No cubre CBF' then 1 else 0 end) * 100.0
         / nullif(sum(case when cubre_canasta <> 'Sin dato' then 1 else 0 end),0)
    as decimal(5,1)) as pct_no_cubre_cbf,
    -- porcentaje en situacion de pobreza por ingresos
    cast(sum(case when es_pobre = 'Pobre' then 1 else 0 end) * 100.0
         / nullif(sum(case when es_pobre <> 'Sin dato' then 1 else 0 end),0)
    as decimal(5,1)) as pct_pobres,
    -- porcentaje con acceso a iess (proxy de formalidad)
    cast(sum(case when tiene_iess = 'Si tiene IESS' then 1 else 0 end) * 100.0
         / count(*)
    as decimal(5,1)) as pct_con_iess
from hogar_guayaquil
where isnumeric(replace(ingpc,',','.')) = 1
group by condicion_laboral
order by ingpc_promedio desc
