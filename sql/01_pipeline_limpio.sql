-- script limpio - estilo del profe
-- proyecto: impacto del desempleo y subempleo en el consumo de los hogares ecuatorianos
-- autores: jose leon veliz / ronald cherrez / daniel flores
-- base de datos: dbProyecto


-- =============================================
-- tabla 1: jefes_hogar_gye
-- personas filtradas: solo jefes de hogar de guayaquil
-- =============================================

create table jefes_hogar_gye (
id int identity(1,1) primary key,
id_hogar varchar(50),
id_vivienda varchar(50),
upm varchar(50),
estrato varchar(50),
fexp varchar(50),
condact varchar(5),
condicion_laboral varchar(50),
ingrl varchar(20),
ingpc varchar(20),
pobreza varchar(5),
es_pobre varchar(50),
epobreza varchar(5),
es_pobre_extremo varchar(50),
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
usuario varchar(25),
fecha datetime,
estado char(1)
)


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

p.condact,
case p.condact
    when '1' then 'Empleo adecuado/pleno'
    when '2' then 'Subempleo por insuf. de horas'
    when '3' then 'Desempleo abierto'
    when '4' then 'Otro empleo no adecuado'
    when '5' then 'Desempleo oculto'
    when '6' then 'Empleo no remunerado'
    when '7' then 'Empleo no remunerado'
    when '8' then 'Empleo no clasificado'
    when '9' then 'Inactivo'
    else 'No definido'
end,

p.ingrl,
p.ingpc,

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

p.p02,
case p.p02
    when '1' then 'Hombre'
    when '2' then 'Mujer'
    else 'Sin dato'
end,

p.p03,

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

p.p07,
case p.p07
    when '1' then 'Si asiste'
    when '2' then 'No asiste'
    else 'Sin dato'
end,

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

p.p11,
case p.p11
    when '1' then 'Si sabe leer y escribir'
    when '2' then 'No sabe leer y escribir'
    else 'Sin dato'
end,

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

p.p44f,
case p.p44f
    when '1' then 'Si tiene IESS'
    when '2' then 'No tiene IESS'
    else 'Sin dato'
end,

p.p44g,
case p.p44g
    when '1' then 'Si tiene seguro medico'
    when '2' then 'No tiene seguro medico'
    else 'Sin dato'
end,

p.p75,
case p.p75
    when '1' then 'Si recibe BDH'
    when '2' then 'No recibe BDH'
    else 'Sin dato'
end,

'josveliz' as usuario,
getdate() as fecha,
'A' as estado

from personas_enemdu_2023 p
where p.ciudad = '90150'
and p.p04 = '1'
and (p.ingrl <> '999999' or p.ingrl is null)


select * from jefes_hogar_gye


-- =============================================
-- tabla 2: vivienda_gye
-- viviendas filtradas: solo guayaquil
-- =============================================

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

v.vi06,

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

v.vi12,
case v.vi12
    when '1' then 'Red empresa electrica publica'
    when '2' then 'Panel solar'
    when '3' then 'Generador de luz'
    when '4' then 'Otro'
    when '5' then 'No tiene'
    else 'Sin dato'
end,

v.vi13,
case v.vi13
    when '1' then 'Si tiene internet'
    when '2' then 'No tiene internet'
    else 'Sin dato'
end,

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

'josveliz' as usuario,
getdate() as fecha,
'A' as estado

from vivienda_enemdu_2023 v
where v.ciudad = '90150'


select * from vivienda_gye


-- =============================================
-- tabla 3: hogar_guayaquil
-- tabla final analitica: cruce jefes + vivienda
-- agrega proxies calculadas: cubre_canasta
-- =============================================

create table hogar_guayaquil (
id int identity(1,1) primary key,
id_hogar varchar(50),
upm varchar(50),
estrato varchar(50),
fexp varchar(50),
condact varchar(5),
condicion_laboral varchar(50),
ingrl varchar(20),
ingpc varchar(20),
cubre_canasta varchar(50),
pobreza varchar(5),
es_pobre varchar(50),
epobreza varchar(5),
es_pobre_extremo varchar(50),
sexo varchar(50),
p03 varchar(5),
afiliacion_seg_social varchar(50),
asiste_clases varchar(50),
nivel_instruccion varchar(50),
sabe_leer_escribir varchar(50),
categoria_ocupacion varchar(50),
tiene_iess varchar(50),
tiene_seguro_medico varchar(50),
recibe_bono_dh varchar(50),
tipo_vivienda varchar(50),
vi06 varchar(5),
material_piso varchar(60),
servicio_sanitario varchar(50),
fuente_agua varchar(50),
tipo_alumbrado varchar(50),
tiene_internet varchar(50),
tenencia_vivienda varchar(50),
usuario varchar(25),
fecha datetime,
estado char(1)
)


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
v.tipo_vivienda,
v.vi06,
v.material_piso,
v.servicio_sanitario,
v.fuente_agua,
v.tipo_alumbrado,
v.tiene_internet,
v.tenencia_vivienda,

'josveliz' as usuario,
getdate() as fecha,
'A' as estado

from jefes_hogar_gye j, vivienda_gye v
where j.id_hogar = v.id_hogar


select * from hogar_guayaquil


-- =============================================
-- consultas de verificacion y analisis basico
-- =============================================

select count(*) as total_hogares from hogar_guayaquil

select condicion_laboral, count(*) as total,
cast(count(*) * 100.0 / sum(count(*)) over() as decimal(5,2)) as porcentaje
from hogar_guayaquil
group by condicion_laboral
order by total desc

select condicion_laboral, es_pobre, count(*) as total
from hogar_guayaquil
group by condicion_laboral, es_pobre
order by condicion_laboral, es_pobre

select condicion_laboral, cubre_canasta, count(*) as total
from hogar_guayaquil
group by condicion_laboral, cubre_canasta
order by condicion_laboral, cubre_canasta

select condicion_laboral, fuente_agua, count(*) as total
from hogar_guayaquil
group by condicion_laboral, fuente_agua
order by condicion_laboral, total desc

select condicion_laboral, nivel_instruccion, count(*) as total
from hogar_guayaquil
group by condicion_laboral, nivel_instruccion
order by condicion_laboral, total desc
