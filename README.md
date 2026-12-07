# Boleta de Vulnerabilidad Económica · Guayaquil 2023
### Impacto del desempleo y subempleo en el consumo de los hogares ecuatorianos

Proyecto de **Ingeniería de Datos** (ESPOL, prof. Sergio Bauz) · Datos: ENEMDU 2023 (INEC)
**Autores:** José León Veliz, Ronald Cherrez, Daniel Flores

**Stack:** SQL Server · R (DBI/odbc, MCO, LOGIT, PCA) · MySQL · PHP · JavaScript · Highcharts

<p align="center"><img src="docs/img/captura_simulador.png" width="80%"></p>

## En pocas palabras
Construimos un pipeline completo de datos: de los microdatos crudos de la ENEMDU a un modelo estadístico y a una app web. La app, **Boleta de Vulnerabilidad Económica**, recibe las características de un hogar (condición laboral del jefe, educación, afiliación al IESS, etc.) y estima su probabilidad de estar en pobreza con un modelo LOGIT entrenado en R.

**Hallazgo principal:** la condición laboral del jefe de hogar marca la diferencia. El 77,9 % de los hogares con empleo adecuado cubre la canasta básica per cápita, frente a solo el 26,9 % cuando el jefe está en desempleo abierto.

## Contexto
Analiza cómo la condición laboral del jefe de hogar (empleo adecuado, subempleo, desempleo, no remunerado) se relaciona con la capacidad de gasto del hogar. ENEMDU no mide gasto directamente, por lo que se usan variables proxy: ingreso per cápita (`ingpc`), pobreza, cobertura de canasta, vivienda y afiliación IESS. Muestra: 10.477 jefes de hogar de Guayaquil (ciudad 90150, p04 = 1).

## Estructura
| Carpeta | Contenido |
|---|---|
| `sql/` | Pipeline SQL Server (3 tablas) y consultas avanzadas, versión limpia y comentada |
| `r/` | Análisis estadístico (univariado, bivariado, MCO, LOGIT, PCA) y entrenamiento del modelo del simulador |
| `app/` | Aplicación web (XAMPP: PHP + MySQL + Highcharts) con simulador |
| `docs/` | Informes (técnico, no técnico, fase 2), presentaciones, guiones, cronograma y revisión bibliográfica |
| `data/` | Instrucciones para obtener los datos (no incluidos) |

## Cómo reproducir
1. Descargar ENEMDU 2023 (ver `data/README.md`) e importar a SQL Server.
2. Ejecutar `sql/01_pipeline_limpio.sql` (crea `jefes_hogar_gye`, `vivienda_gye`, `hogar_guayaquil`).
3. R: definir variables de entorno `DB_USER` y `DB_PASS` (DSN `dsn_talleres`) y correr `r/analisis_proyecto.R`.
4. App: ver `app/README.md` (importar `app/sql/migracion_mysql.sql` en MySQL, copiar `app/` a `htdocs`).

## Nota metodológica: indicador de cobertura de canasta
`ingpc` es ingreso **per cápita**; la Canasta Básica Familiar ($784,61, dic-2023) es de un hogar de 4 miembros. Por eso `cubre_canasta` compara `ingpc` con **$196,15 = 784,61 / 4**. (Una versión anterior comparaba contra $784,61 y sobreestimaba la falta de cobertura: 92,2 %.)
Resultado corregido (Guayaquil, jefes de hogar con dato, sin ponderar): **37,1 % no cubre** la canasta per cápita. Sensibilidad usando el tamaño real del hogar (media 3,44 personas, ingreso total vs. $784,61): 51,6 %.
Cubren la canasta per cápita: empleo adecuado 77,9 %, otro no adecuado 46,9 %, subempleo por horas 40,0 %, no remunerado 36,5 %, desempleo abierto 26,9 %.
La pobreza oficial (`es_pobre`) usa la línea per cápita de $90,08; el modelo LOGIT se entrena con esa variable.

Los informes, presentaciones y guiones de `docs/` ya usan las cifras corregidas. La captura `docs/img/captura_simulador.png` se generó ejecutando el código real de la app (`simulate.php`) con un caso de prueba; puedes reemplazarla por una captura propia de XAMPP.

Para regenerar los PDF: `docs/informes/figs/` contiene las figuras y cada `.tex` se compila con `pdflatex` (dos pasadas).

## Seguridad
No subir credenciales: el acceso a BD en R usa variables de entorno; `app/api/config.php` usa los valores por defecto de XAMPP.
