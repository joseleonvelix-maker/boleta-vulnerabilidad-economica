-- ============================================================
-- PROYECTO: Impacto del desempleo y subempleo en el consumo
--           de los hogares ecuatorianos
-- Alcance:  Ciudad de Guayaquil - ENEMDU 2023
-- Autores:  José León Veliz / Ronald Cherrez / Daniel Flores
-- ============================================================
-- ESTRUCTURA DEL SCRIPT - 3 TABLAS:
--
-- TABLA 1: jefes_hogar_gye
--   → filtra de 345,174 personas nacionales
--   → a solo 10,527 jefes de hogar de Guayaquil
--   → contiene todas las variables de personas del modelo
--
-- TABLA 2: vivienda_gye
--   → filtra de 105,237 viviendas nacionales
--   → a solo 10,527 viviendas de Guayaquil
--   → contiene todas las variables de condiciones habitacionales
--
-- TABLA 3: hogar_guayaquil
--   → tabla final analítica
--   → cruza jefes_hogar_gye + vivienda_gye por id_hogar
--   → agrega la proxy calculada: cubre_canasta
--   → esta es la tabla que se exporta a R para el análisis
--
-- ¿POR QUÉ 3 TABLAS Y NO 1?
--   → se trabaja primero con volúmenes pequeños (10,527 vs 345,174)
--   → sigue el mismo patrón metodológico visto en clase
--   → más ordenado: separar filtrado de cruce final
-- ============================================================



-- ============================================================
-- TABLA 1: jefes_hogar_gye
-- ============================================================
-- Filtra de personas_enemdu_2023 (345,174 filas nacionales)
-- a solo los jefes de hogar de Guayaquil (~10,527 filas)
--
-- FILTROS APLICADOS:
--   ciudad = '90150' → código oficial INEC para Guayaquil
--   p04 = '1'        → parentesco = jefe de hogar
--   ingrl <> '999999'→ elimina no-respuesta según guía INEC
--                      (999999 = no sabe/no informa/no responde)
--   or ingrl is null → conserva nulls: son desempleados e
--                      inactivos que sí queremos analizar
--
-- NOTA SOBRE LAS ETIQUETAS (case when):
--   Los códigos numéricos del CSV son categóricos.
--   Usamos case when para ponerles etiquetas legibles.
--   Así la tabla final es entendible sin el diccionario.
-- ============================================================

create table jefes_hogar_gye (

-- clave primaria propia (identity como el profe)
-- no usamos id_hogar del csv como pk porque en la tabla
-- personas_enemdu_2023 un mismo id_hogar aparece varias veces
-- (una fila por cada miembro del hogar)
id int identity(1,1) primary key,

-- identificadores de la encuesta
-- id_hogar: llave que une esta tabla con vivienda_gye
-- upm + estrato + fexp: requeridos para el diseño muestral en R
-- sin fexp los resultados no son representativos de Guayaquil
id_hogar varchar(50),
id_vivienda varchar(50),
upm varchar(50),
estrato varchar(50),
fexp varchar(50),

-- variable independiente principal del modelo
-- condact: código original (1,2,3,4,5,6,7,8,9)
-- condicion_laboral: etiqueta legible generada con case when
condact varchar(5),
condicion_laboral varchar(50),

-- proxies de bienestar económico (variables dependientes)
-- ingrl: ingreso laboral mensual del jefe de hogar
-- ingpc: ingreso per cápita del hogar
--        → se compara en tabla 3 contra la CBF per capita 2023 ($196.15 = $784.61 / 4)
-- pobreza/epobreza: calculadas por el INEC con línea de pobreza
ingrl varchar(20),
ingpc varchar(20),
pobreza varchar(5),
es_pobre varchar(50),
epobreza varchar(5),
es_pobre_extremo varchar(50),

-- características sociodemográficas (variables de control)
-- p02: sexo
-- p03: edad en años
-- p05a: afiliación a seguridad social (proxy de formalidad y salud)
-- p07: asiste a clases (proxy de acceso a educación)
-- p10a: nivel de instrucción alcanzado
-- p11: sabe leer y escribir (proxy de alfabetismo)
-- p42: categoría de ocupación (asalariado, cuenta propia...)
-- p44f: tiene IESS (proxy de empleo formal)
-- p44g: tiene seguro médico privado (proxy de bienestar en salud)
-- p75: recibe bono de desarrollo humano (proxy de vulnerabilidad)
p02 varchar(5),
sexo varchar(50),
p03 varchar(5),
p05a varchar(5),
afiliacion_seg_social varchar(50),
p07 varchar(5),
asiste_clases varchar(50),
p10a varchar(5),
nivel_instruccion varchar(50),
p11 varchar(5),
sabe_leer_escribir varchar(50),
p42 varchar(5),
categoria_ocupacion varchar(50),
p44f varchar(5),
tiene_iess varchar(50),
p44g varchar(5),
tiene_seguro_medico varchar(50),
p75 varchar(5),
recibe_bono_dh varchar(50),

-- auditoría (igual que en clase)
usuario varchar(25),
fecha datetime,
estado char(1)
)


-- poblar jefes_hogar_gye
-- select directo desde personas_enemdu_2023
-- sin cruce con vivienda todavía (eso va en la tabla 3)
insert into jefes_hogar_gye (id_hogar,id_vivienda,upm,estrato,fexp,
condact,condicion_laboral,
ingrl,ingpc,
pobreza,es_pobre,epobreza,es_pobre_extremo,
p02,sexo,p03,
p05a,afiliacion_seg_social,
p07,asiste_clases,
p10a,nivel_instruccion,
p11,sabe_leer_escribir,
p42,categoria_ocupacion,
p44f,tiene_iess,
p44g,tiene_seguro_medico,
p75,recibe_bono_dh,
usuario,fecha,estado)

select
p.id_hogar,
p.id_vivienda,
p.upm,
p.estrato,
p.fexp,

-- condición laboral con etiquetas del diccionario INEC 2023
p.condact,
case p.condact
    when '1' then 'Empleo adecuado/pleno'         -- 40h+ y gana >= SBU ($450 en 2023)
    when '2' then 'Subempleo por insuf. de horas'  -- trabaja menos horas de las que quiere
    when '3' then 'Desempleo abierto'              -- busca trabajo activamente
    when '4' then 'Otro empleo no adecuado'        -- gana menos del SBU
    when '5' then 'Desempleo oculto'               -- quiere trabajar pero no busca
    when '6' then 'Empleo no remunerado'
    when '7' then 'Empleo no remunerado'
    when '8' then 'Empleo no clasificado'
    when '9' then 'Inactivo'                       -- no trabaja ni busca
    else 'No definido'
end,

-- ingresos
p.ingrl,
p.ingpc,

-- pobreza por ingresos (calculada por el INEC)
p.pobreza,
case p.pobreza
    when '1' then 'Pobre'
    when '0' then 'No pobre'
    else 'Sin dato'
end,
p.epobreza,
case p.epobreza
    when '1' then 'Pobre extremo'
    when '0' then 'No pobre extremo'
    else 'Sin dato'
end,

-- sexo
p.p02,
case p.p02
    when '1' then 'Hombre'
    when '2' then 'Mujer'
    else 'Sin dato'
end,

-- edad (variable de control numérica)
p.p03,

-- afiliación a seguridad social
-- proxy de formalidad laboral y acceso a salud
-- categorías según guía oficial INEC 2023
p.p05a,
case p.p05a
    when '1'  then 'IESS seguro general'
    when '2'  then 'IESS seguro voluntario'
    when '3'  then 'Seguro campesino'
    when '4'  then 'ISSFA o ISSPOL'
    when '5'  then 'Seguro privado con hosp.'
    when '6'  then 'Seguro privado sin hosp.'
    when '7'  then 'AUS'
    when '8'  then 'Seguros municipales'
    when '9'  then 'Seguro MSP'
    when '10' then 'Ninguno'
    else 'Sin dato'
end,

-- asiste a clases
p.p07,
case p.p07
    when '1' then 'Si asiste'
    when '2' then 'No asiste'
    else 'Sin dato'
end,

-- nivel de instrucción más alto alcanzado
p.p10a,
case p.p10a
    when '1'  then 'Ninguno'
    when '2'  then 'Centro de alfabetizacion'
    when '3'  then 'Primaria'
    when '4'  then 'Secundaria'
    when '5'  then 'Educacion basica'
    when '6'  then 'Bachillerato'
    when '7'  then 'Superior no universitario'
    when '8'  then 'Superior universitario'
    when '9'  then 'Posgrado'
    when '10' then 'Se ignora'
    else 'Sin dato'
end,

-- alfabetismo
p.p11,
case p.p11
    when '1' then 'Si sabe leer y escribir'
    when '2' then 'No sabe leer y escribir'
    else 'Sin dato'
end,

-- categoría de ocupación
-- distingue tipo de inserción laboral
p.p42,
case p.p42
    when '1' then 'Patrono o socio activo'
    when '2' then 'Cuenta propia'
    when '3' then 'Asalariado sector publico'
    when '4' then 'Asalariado sector privado'
    when '5' then 'Trabajador del hogar remunerado'
    when '6' then 'Trabajador no remunerado'
    when '7' then 'Ayudante no remunerado'
    else 'Sin dato'
end,

-- IESS: proxy de empleo formal
p.p44f,
case p.p44f
    when '1' then 'Si tiene IESS'
    when '2' then 'No tiene IESS'
    else 'Sin dato'
end,

-- seguro médico privado
p.p44g,
case p.p44g
    when '1' then 'Si tiene seguro medico'
    when '2' then 'No tiene seguro medico'
    else 'Sin dato'
end,

-- bono de desarrollo humano
-- proxy de vulnerabilidad social extrema
p.p75,
case p.p75
    when '1' then 'Si recibe BDH'
    when '2' then 'No recibe BDH'
    else 'Sin dato'
end,

-- auditoría
'josveliz' as usuario,
getdate() as fecha,
'A' as estado

-- solo una tabla en el from (sin cruce todavía)
from personas_enemdu_2023 p
where p.ciudad = '90150'    -- guayaquil
and   p.p04   = '1'        -- jefe de hogar
and   (p.ingrl <> '999999' -- elimina no-respuesta
       or p.ingrl is null)  -- conserva nulls (desempleados)


-- verificar tabla 1
-- debería mostrar ~10,527 registros
select * from jefes_hogar_gye



-- ============================================================
-- TABLA 2: vivienda_gye
-- ============================================================
-- Filtra de vivienda_enemdu_2023 (105,237 filas nacionales)
-- a solo las viviendas de Guayaquil (~10,527 filas)
--
-- VARIABLES DE VIVIENDA = PROXIES DE BIENESTAR HABITACIONAL:
--   vi02: tipo de vivienda (casa, mediagua, rancho...)
--   vi06: número de cuartos
--         → en R se calcula hacinamiento = personas / cuartos
--   vi08: material del piso (proxy de calidad estructural)
--   vi09: servicio sanitario/alcantarillado
--   vi10: fuente de agua potable
--   vi12: tipo de alumbrado/electricidad
--   vi13: tiene internet (proxy de nivel socioeconómico)
--   vi14: tenencia de la vivienda (arriendo, propia, cedida...)
--
-- NOTA: id_hogar en vivienda_enemdu_2023 es ÚNICO
--   → verificado: 10,527 filas = 10,527 id_hogar distintos
--   → no hay duplicados → cruce 1 a 1 con jefes_hogar_gye
-- ============================================================

create table vivienda_gye (
id int identity(1,1) primary key,
id_hogar varchar(50),
id_vivienda varchar(50),
vi02 varchar(5),
tipo_vivienda varchar(50),
vi06 varchar(5),
vi08 varchar(5),
material_piso varchar(60),
vi09 varchar(5),
servicio_sanitario varchar(50),
vi10 varchar(5),
fuente_agua varchar(50),
vi12 varchar(5),
tipo_alumbrado varchar(50),
vi13 varchar(5),
tiene_internet varchar(50),
vi14 varchar(5),
tenencia_vivienda varchar(50),
usuario varchar(25),
fecha datetime,
estado char(1)
)


-- poblar vivienda_gye
-- select directo desde vivienda_enemdu_2023
-- solo filtro de ciudad, sin cruce con personas
insert into vivienda_gye (id_hogar,id_vivienda,
vi02,tipo_vivienda,
vi06,
vi08,material_piso,
vi09,servicio_sanitario,
vi10,fuente_agua,
vi12,tipo_alumbrado,
vi13,tiene_internet,
vi14,tenencia_vivienda,
usuario,fecha,estado)

select
v.id_hogar,
v.id_vivienda,

-- tipo de vivienda
v.vi02,
case v.vi02
    when '1' then 'Casa o villa'
    when '2' then 'Departamento en edificio'
    when '3' then 'Cuarto en casa de inquilinato'
    when '4' then 'Mediagua'
    when '5' then 'Rancho'
    when '6' then 'Covacha'
    when '7' then 'Choza'
    when '8' then 'Otra vivienda particular'
    else 'Sin dato'
end,

-- número de cuartos (proxy de hacinamiento, se calcula en R)
v.vi06,

-- material del piso según guía oficial INEC 2023
v.vi08,
case v.vi08
    when '1' then 'Duela/parquet/tabloncillo/piso flotante'
    when '2' then 'Ceramica, baldosa, vinyl'
    when '3' then 'Marmol, marmeton'
    when '4' then 'Cemento, ladrillo'
    when '5' then 'Tabla, tablon no tratado'
    when '6' then 'Cana'
    when '7' then 'Tierra'
    when '8' then 'Otro'
    else 'Sin dato'
end,

-- servicio sanitario/alcantarillado
v.vi09,
case v.vi09
    when '1' then 'Red publica de alcantarillado'
    when '2' then 'Pozo septico'
    when '3' then 'Pozo ciego'
    when '4' then 'Descarga directa mar/rio/quebrada'
    when '5' then 'Letrina'
    when '6' then 'No tiene'
    else 'Sin dato'
end,

-- fuente de agua potable según guía oficial INEC 2023
v.vi10,
case v.vi10
    when '1' then 'Red publica'
    when '2' then 'Pila o llave publica'
    when '3' then 'Otra fuente por tuberia'
    when '4' then 'Carro repartidor, triciclo'
    when '5' then 'Pozo'
    when '6' then 'Rio, vertiente, acequia'
    when '7' then 'Otro'
    else 'Sin dato'
end,

-- tipo de alumbrado/electricidad
v.vi12,
case v.vi12
    when '1' then 'Red empresa electrica publica'
    when '2' then 'Panel solar'
    when '3' then 'Generador de luz'
    when '4' then 'Otro'
    when '5' then 'No tiene'
    else 'Sin dato'
end,

-- acceso a internet
v.vi13,
case v.vi13
    when '1' then 'Si tiene internet'
    when '2' then 'No tiene internet'
    else 'Sin dato'
end,

-- tenencia de la vivienda según guía oficial INEC 2023
v.vi14,
case v.vi14
    when '1' then 'En arriendo'
    when '2' then 'Anticresis y/o arriendo'
    when '3' then 'Propia y la esta pagando'
    when '4' then 'Propia y totalmente pagada'
    when '5' then 'Cedida'
    when '6' then 'Recibida por servicios'
    when '7' then 'Otro'
    else 'Sin dato'
end,

-- auditoría
'josveliz' as usuario,
getdate() as fecha,
'A' as estado

from vivienda_enemdu_2023 v
where v.ciudad = '90150'    -- solo guayaquil


-- verificar tabla 2
-- debería mostrar ~10,527 registros
select * from vivienda_gye



-- ============================================================
-- TABLA 3: hogar_guayaquil
-- ============================================================
-- Tabla final analítica del proyecto.
-- Cruza jefes_hogar_gye + vivienda_gye por id_hogar.
-- Agrega la proxy calculada: cubre_canasta
--
-- ¿POR QUÉ CRUZAR AQUÍ Y NO ANTES?
--   → las tablas 1 y 2 ya están filtradas a Guayaquil
--   → el cruce es sobre ~10,527 filas (no sobre 345,174)
--   → más eficiente y ordenado
--
-- CRUCE AL ESTILO DEL PROFE:
--   from jefes_hogar_gye j, vivienda_gye v
--   where j.id_hogar = v.id_hogar
--   (equivalente a un inner join, sin usar join explícito)
--
-- PROXY CALCULADA EN ESTA TABLA:
--   cubre_canasta: compara ingpc (per capita) contra CBF per capita dic 2023 = $784.61 / 4 = $196.15
--   Fuente: INEC https://www.ecuadorencifras.gob.ec/canasta/
--
-- NOTA SOBRE COLUMNAS:
--   Se usan las etiquetas ya creadas en tablas 1 y 2
--   No se repiten los códigos originales (ya están en tablas anteriores)
--   Solo se toman los campos necesarios para el análisis en R
-- ============================================================

create table hogar_guayaquil (
id int identity(1,1) primary key,
id_hogar varchar(50),

-- diseño muestral (obligatorio para R)
upm varchar(50),
estrato varchar(50),
fexp varchar(50),

-- variable independiente principal
condact varchar(5),
condicion_laboral varchar(50),

-- proxies de bienestar económico
ingrl varchar(20),
ingpc varchar(20),
cubre_canasta varchar(50),       -- proxy calculada: ingpc vs CBF 2023
pobreza varchar(5),
es_pobre varchar(50),
epobreza varchar(5),
es_pobre_extremo varchar(50),

-- características del jefe de hogar (variables de control)
sexo varchar(50),
p03 varchar(5),                  -- edad
afiliacion_seg_social varchar(50),
asiste_clases varchar(50),
nivel_instruccion varchar(50),
sabe_leer_escribir varchar(50),
categoria_ocupacion varchar(50),
tiene_iess varchar(50),
tiene_seguro_medico varchar(50),
recibe_bono_dh varchar(50),

-- proxies de bienestar habitacional (de vivienda_gye)
tipo_vivienda varchar(50),
vi06 varchar(5),                 -- num. cuartos (hacinamiento en R)
material_piso varchar(60),
servicio_sanitario varchar(50),
fuente_agua varchar(50),
tipo_alumbrado varchar(50),
tiene_internet varchar(50),
tenencia_vivienda varchar(50),

-- auditoría
usuario varchar(25),
fecha datetime,
estado char(1)
)


-- poblar hogar_guayaquil
-- cruce de las dos tablas intermedias
insert into hogar_guayaquil (id_hogar,upm,estrato,fexp,
condact,condicion_laboral,
ingrl,ingpc,cubre_canasta,
pobreza,es_pobre,epobreza,es_pobre_extremo,
sexo,p03,
afiliacion_seg_social,
asiste_clases,
nivel_instruccion,
sabe_leer_escribir,
categoria_ocupacion,
tiene_iess,
tiene_seguro_medico,
recibe_bono_dh,
tipo_vivienda,
vi06,
material_piso,
servicio_sanitario,
fuente_agua,
tipo_alumbrado,
tiene_internet,
tenencia_vivienda,
usuario,fecha,estado)

select
j.id_hogar,
j.upm,
j.estrato,
j.fexp,
j.condact,
j.condicion_laboral,
j.ingrl,
j.ingpc,

-- proxy calculada: ¿el ingreso per cápita cubre la canasta básica?
-- CBF diciembre 2023 = $784.61 (hogar de 4 miembros, INEC) -> umbral per capita = 784.61 / 4 = 196.15, comparable con ingpc
-- se usa isnumeric() porque ingpc viene como varchar
case
    when isnumeric(j.ingpc) = 1 and cast(replace(j.ingpc,',','.') as float) >= 196.15 then 'Si cubre CBF'
    when isnumeric(j.ingpc) = 1 and cast(replace(j.ingpc,',','.') as float) < 196.15 then 'No cubre CBF'
    else 'Sin dato'
end,

j.pobreza,
j.es_pobre,
j.epobreza,
j.es_pobre_extremo,
j.sexo,
j.p03,
j.afiliacion_seg_social,
j.asiste_clases,
j.nivel_instruccion,
j.sabe_leer_escribir,
j.categoria_ocupacion,
j.tiene_iess,
j.tiene_seguro_medico,
j.recibe_bono_dh,

-- variables de vivienda desde vivienda_gye
v.tipo_vivienda,
v.vi06,
v.material_piso,
v.servicio_sanitario,
v.fuente_agua,
v.tipo_alumbrado,
v.tiene_internet,
v.tenencia_vivienda,

-- auditoría
'josveliz' as usuario,
getdate() as fecha,
'A' as estado

-- cruce al estilo del profe (sin join explícito)
from jefes_hogar_gye j, vivienda_gye v
where j.id_hogar = v.id_hogar


-- verificar tabla 3
-- debería mostrar ~10,527 registros
select * from hogar_guayaquil


-- ============================================================
-- CONSULTAS DE VERIFICACIÓN Y ANÁLISIS BÁSICO
-- estas consultas son el inicio del análisis univariante
-- y bivariante que se completará en R
-- ============================================================

-- total de hogares en la tabla final
select count(*) as total_hogares from hogar_guayaquil


-- distribución por condición laboral con porcentaje
-- análisis univariante de la variable independiente principal
select
    condicion_laboral,
    count(*) as total,
    cast(count(*) * 100.0 / sum(count(*)) over() as decimal(5,2)) as porcentaje
from hogar_guayaquil
group by condicion_laboral
order by total desc


-- pobreza cruzada con condición laboral
-- análisis bivariante: ¿los desempleados son más pobres?
select
    condicion_laboral,
    es_pobre,
    count(*) as total
from hogar_guayaquil
group by condicion_laboral, es_pobre
order by condicion_laboral, es_pobre


-- cobertura de canasta básica por condición laboral
-- análisis bivariante principal del proyecto
-- ¿cuántos hogares con subempleo/desempleo no cubren la CBF?
select
    condicion_laboral,
    cubre_canasta,
    count(*) as total
from hogar_guayaquil
group by condicion_laboral, cubre_canasta
order by condicion_laboral, cubre_canasta


-- acceso a agua potable por condición laboral
-- análisis bivariante de proxy habitacional
select
    condicion_laboral,
    fuente_agua,
    count(*) as total
from hogar_guayaquil
group by condicion_laboral, fuente_agua
order by condicion_laboral, total desc


-- nivel de instrucción por condición laboral
-- análisis bivariante de capital humano
select
    condicion_laboral,
    nivel_instruccion,
    count(*) as total
from hogar_guayaquil
group by condicion_laboral, nivel_instruccion
order by condicion_laboral, total desc
