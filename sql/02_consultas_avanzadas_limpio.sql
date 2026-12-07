-- =====================================================
-- consultas analiticas avanzadas - script limpio
-- proyecto: impacto del desempleo y subempleo
-- base: hogar_guayaquil - guayaquil 2023
-- =====================================================


-- consulta 1: ingreso promedio, mediana y desviacion por condicion laboral
-- muestra la brecha economica entre tipos de empleo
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


-- consulta 2: brecha de ingreso respecto al empleo adecuado
-- cuanto menos gana cada grupo comparado con el empleo adecuado
select
    condicion_laboral,
    cast(avg(cast(replace(ingpc,',','.') as float)) as decimal(10,2)) as ingreso_promedio,
    cast(
        (select avg(cast(replace(ingpc,',','.') as float))
         from hogar_guayaquil
         where condicion_laboral = 'Empleo adecuado/pleno'
         and isnumeric(replace(ingpc,',','.')) = 1)
        - avg(cast(replace(ingpc,',','.') as float))
    as decimal(10,2)) as brecha_vs_empleo_adecuado,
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


-- consulta 3: porcentaje de hogares que no cubren la canasta basica
-- desglosado por condicion laboral y sexo del jefe de hogar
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


-- consulta 4: perfil de pobreza extrema
-- condicion laboral + nivel de instruccion + sexo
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


-- consulta 5: indice de precariedad habitacional
-- cuenta cuantos servicios basicos le faltan a cada hogar
-- y lo cruza con la condicion laboral
select
    condicion_laboral,
    sum(case when fuente_agua = 'Red publica' then 0 else 1 end +
        case when servicio_sanitario = 'Red publica de alcantarillado' then 0 else 1 end +
        case when tipo_alumbrado = 'Red empresa electrica publica' then 0 else 1 end +
        case when tiene_internet = 'Si tiene internet' then 0 else 1 end) as total_carencias,
    count(*) as total_hogares,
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


-- consulta 6: acceso a seguridad social por condicion laboral
-- proxy de formalidad: iess + seguro medico + bono
select
    condicion_laboral,
    count(*) as total,
    sum(case when tiene_iess = 'Si tiene IESS' then 1 else 0 end) as con_iess,
    cast(sum(case when tiene_iess = 'Si tiene IESS' then 1 else 0 end) * 100.0 / count(*) as decimal(5,1)) as pct_con_iess,
    sum(case when tiene_seguro_medico = 'Si tiene seguro medico' then 1 else 0 end) as con_seguro,
    cast(sum(case when tiene_seguro_medico = 'Si tiene seguro medico' then 1 else 0 end) * 100.0 / count(*) as decimal(5,1)) as pct_con_seguro,
    sum(case when recibe_bono_dh = 'Si recibe BDH' then 1 else 0 end) as recibe_bono,
    cast(sum(case when recibe_bono_dh = 'Si recibe BDH' then 1 else 0 end) * 100.0 / count(*) as decimal(5,1)) as pct_recibe_bono
from hogar_guayaquil
group by condicion_laboral
order by pct_con_iess desc


-- consulta 7: ranking de condicion laboral por nivel educativo
-- que condicion laboral predomina segun el nivel de instruccion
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


-- consulta 8: hogares en triple vulnerabilidad
-- desempleados/subempleados + pobres + sin servicios basicos
select
    condicion_laboral,
    count(*) as total_triple_vulnerabilidad,
    cast(count(*) * 100.0 /
        (select count(*) from hogar_guayaquil)
    as decimal(5,2)) as pct_del_total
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


-- consulta 9: tipo de vivienda segun condicion laboral
-- proporcion de viviendas precarias por tipo de empleo
select
    condicion_laboral,
    sum(case when tipo_vivienda in ('Casa o villa','Departamento en edificio') then 1 else 0 end) as vivienda_adecuada,
    sum(case when tipo_vivienda in ('Mediagua','Rancho','Covacha','Choza') then 1 else 0 end) as vivienda_precaria,
    sum(case when tipo_vivienda = 'Cuarto en casa de inquilinato' then 1 else 0 end) as inquilinato,
    cast(
        sum(case when tipo_vivienda in ('Mediagua','Rancho','Covacha','Choza') then 1 else 0 end) * 100.0
        / count(*)
    as decimal(5,1)) as pct_vivienda_precaria
from hogar_guayaquil
group by condicion_laboral
order by pct_vivienda_precaria desc


-- consulta 10: resumen ejecutivo del proyecto
-- tabla unica con los indicadores clave por condicion laboral
select
    condicion_laboral,
    count(*) as n_hogares,
    cast(count(*) * 100.0 / sum(count(*)) over() as decimal(5,1)) as pct_hogares,
    cast(avg(cast(replace(ingpc,',','.') as float)) as decimal(10,0)) as ingpc_promedio,
    cast(sum(case when cubre_canasta = 'No cubre CBF' then 1 else 0 end) * 100.0
         / nullif(sum(case when cubre_canasta <> 'Sin dato' then 1 else 0 end),0)
    as decimal(5,1)) as pct_no_cubre_cbf,
    cast(sum(case when es_pobre = 'Pobre' then 1 else 0 end) * 100.0
         / nullif(sum(case when es_pobre <> 'Sin dato' then 1 else 0 end),0)
    as decimal(5,1)) as pct_pobres,
    cast(sum(case when tiene_iess = 'Si tiene IESS' then 1 else 0 end) * 100.0
         / count(*)
    as decimal(5,1)) as pct_con_iess
from hogar_guayaquil
where isnumeric(replace(ingpc,',','.')) = 1
group by condicion_laboral
order by ingpc_promedio desc
