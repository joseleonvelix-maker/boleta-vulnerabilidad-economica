# Boleta de Vulnerabilidad Económica — Guayaquil 2023

App web (PHP + MySQL + Highcharts) que visualiza y **simula** la vulnerabilidad
económica de los hogares de Guayaquil, usando los modelos MCO y LOGIT
entrenados en R sobre la ENEMDU 2023.

---

## 1. Requisitos

- XAMPP (Apache + MySQL + PHP 8+)
- La tabla `hogar_guayaquil` exportada desde SQL Server

---

## 2. Instalación paso a paso

### 2.1 Exportar desde SQL Server

1. SQL Server Management Studio → clic derecho en `dbProyecto` → **Tasks → Export Data**
2. Origen: `dbo.hogar_guayaquil`
3. Destino: **Flat File Destination** → guardar como `hogar_guayaquil.csv`
4. Delimitador: coma `,` | Incluir encabezados: **Sí**

### 2.2 Crear la base en MySQL

1. Abrir XAMPP → iniciar **Apache** y **MySQL**
2. Ir a `http://localhost/phpmyadmin`
3. Abrir la pestaña **SQL** y ejecutar el archivo `sql/migracion_mysql.sql`
   (esto crea la base `economia_guayaquil`, la tabla y la vista limpia)

### 2.3 Importar los datos

1. En phpMyAdmin, entrar a la base `economia_guayaquil` → tabla `hogar_guayaquil`
2. Pestaña **Importar** → seleccionar `hogar_guayaquil.csv`
3. Formato: CSV | Columnas separadas por: `,` | Primera línea = encabezados: **Sí**
4. Verificar con:
   ```sql
   SELECT COUNT(*) FROM hogar_guayaquil;
   ```
   Debe mostrar ~10,477 filas.

### 2.4 Colocar el proyecto en XAMPP

Copiar toda esta carpeta (`app_guayaquil/`) dentro de:

```
C:\xampp\htdocs\boleta-guayaquil\
```

### 2.5 Configurar la conexión

Editar `api/config.php` si su usuario/contraseña de MySQL no son los de
XAMPP por defecto (`root` sin contraseña):

```php
$DB_USER = 'root';
$DB_PASS = '';
```

### 2.6 Abrir la app

```
http://localhost/boleta-guayaquil/
```

---

## 3. Estructura del proyecto

```
app_guayaquil/
├── index.html              → página principal
├── assets/
│   ├── css/style.css        → sistema de diseño "boleta"
│   └── js/app.js             → Highcharts + lógica del simulador
├── api/
│   ├── config.php            → conexión PDO a MySQL
│   ├── data.php               → endpoints JSON para los 5 gráficos
│   └── simulate.php           → simulador (aplica coeficientes MCO/LOGIT reales)
├── sql/
│   └── migracion_mysql.sql    → creación de tabla + vista limpia
└── README.md
```

---

## 4. Endpoints de la API

| Endpoint | Método | Descripción |
|---|---|---|
| `api/data.php?tipo=resumen` | GET | Indicadores del encabezado |
| `api/data.php?tipo=condact` | GET | Distribución por condición laboral |
| `api/data.php?tipo=brecha` | GET | Brecha de ingreso vs. empleo adecuado |
| `api/data.php?tipo=cbf` | GET | Cobertura de la Canasta Básica Familiar |
| `api/data.php?tipo=pobreza_sexo` | GET | Pobreza cruzada con sexo |
| `api/data.php?tipo=iess` | GET | Acceso al IESS |
| `api/simulate.php` | POST (JSON) | Simulador — recibe perfil del usuario, devuelve predicción |

### Ejemplo de body para `simulate.php`:
```json
{
  "condicion_laboral": "Subempleo por insuf. de horas",
  "sexo": "Mujer",
  "edad": 35,
  "nivel_instruccion": "Bachillerato",
  "n_personas": 4,
  "n_cuartos": 2,
  "tiene_iess": false,
  "vivienda_adecuada": true
}
```

---

## 5. Por qué es innovador

A diferencia de los dashboards estáticos del INEC o el BCE, esta app permite
que **una persona sin conocimientos estadísticos** ingrese su propio perfil
laboral y reciba, en segundos, una estimación personalizada de:

- Su ingreso per cápita esperado (modelo MCO)
- Si ese ingreso cubre la Canasta Básica Familiar
- Su probabilidad de estar en situación de pobreza (modelo LOGIT)
- Cómo se compara con el promedio real de hogares en su misma condición laboral

Todo calculado con los **coeficientes reales** de los modelos ajustados sobre
los 10,477 hogares de Guayaquil — no son valores simulados ni de ejemplo.
