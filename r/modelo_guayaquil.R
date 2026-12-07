# ============================================================
# MODELOS FUENTE DE LA APP "Boleta de Vulnerabilidad Económica"
# Proyecto: Impacto del desempleo y subempleo en el consumo
#           de los hogares ecuatorianos - Guayaquil 2023
# Autores: José León Veliz / Ronald Cherrez / Daniel Flores
#
# Este script entrena los dos modelos (MCO y LOGIT) sobre
# hogar_guayaquil y exporta sus coeficientes a JSON, los mismos
# que están replicados manualmente en api/simulate.php para
# que el simulador de la app funcione sin depender de R en vivo.
# ============================================================

library(DBI)
library(odbc)
library(dplyr)
library(jsonlite)

# ---------------- Conexión y carga de datos ----------------
con <- dbConnect(odbc::odbc(),
                 dsn = "dsn_talleres",
                 uid = Sys.getenv("DB_USER"),
                 pwd = Sys.getenv("DB_PASS"))

dat <- dbGetQuery(con, "select * from dbProyecto.dbo.hogar_guayaquil")

dat$ingpc_num <- as.numeric(gsub(",", ".", dat$ingpc))
dat$fexp_num  <- as.numeric(gsub(",", ".", dat$fexp))
dat$edad      <- as.numeric(dat$p03)
dat$cuartos   <- as.numeric(dat$vi06)
dat$pobre_bin <- ifelse(dat$es_pobre == "Pobre", 1, 0)

personas_hogar <- dbGetQuery(con,
  "select id_hogar, count(*) as n_personas
   from dbProyecto.dbo.personas_enemdu_2023
   where ciudad = '90150'
   group by id_hogar")
dat <- merge(dat, personas_hogar, by = "id_hogar", all.x = TRUE)
dat$hacinamiento <- dat$n_personas / dat$cuartos

dat$condicion_laboral <- factor(dat$condicion_laboral,
  levels = c("Empleo adecuado/pleno","Otro empleo no adecuado",
             "Subempleo por insuf. de horas","Desempleo oculto",
             "Desempleo abierto","Empleo no remunerado","Inactivo"))
dat$nivel_instruccion <- factor(dat$nivel_instruccion,
  levels = c("Ninguno","Educacion basica","Secundaria","Bachillerato",
             "Superior no universitario","Superior universitario",
             "Posgrado","Se ignora"))

# ---------------- MODELO MCO: log(ingpc) ----------------
dat_mco <- dat %>%
  filter(!is.na(ingpc_num) & !is.na(condicion_laboral) &
         !is.na(sexo) & !is.na(edad) & !is.na(nivel_instruccion) &
         !is.na(fexp_num) & ingpc_num > 0 &
         nivel_instruccion != "Se ignora") %>%
  mutate(log_ingpc = log(ingpc_num),
         formal = ifelse(tiene_iess == "Si tiene IESS", 1, 0),
         vivienda_adecuada = ifelse(tipo_vivienda %in%
           c("Casa o villa","Departamento en edificio"), 1, 0))

modelo_mco <- lm(log_ingpc ~ condicion_laboral + sexo + edad +
                   nivel_instruccion + formal + vivienda_adecuada + hacinamiento,
                 data = dat_mco, weights = fexp_num)
summary(modelo_mco)

# ---------------- MODELO LOGIT: probabilidad de pobreza ----------------
dat_logit <- dat %>%
  filter(!is.na(pobre_bin) & !is.na(condicion_laboral) &
         !is.na(sexo) & !is.na(edad) & !is.na(nivel_instruccion) &
         nivel_instruccion != "Se ignora") %>%
  mutate(formal = ifelse(tiene_iess == "Si tiene IESS", 1, 0))

modelo_logit <- glm(pobre_bin ~ condicion_laboral + sexo + edad +
                      nivel_instruccion + formal,
                    data = dat_logit, family = binomial())
summary(modelo_logit)

# ---------------- Exportar coeficientes a JSON ----------------
# Estos son los mismos valores hardcodeados en api/simulate.php
coef_mco   <- as.list(coef(modelo_mco))
coef_logit <- as.list(coef(modelo_logit))

exportar <- list(
  modelo_mco   = coef_mco,
  modelo_logit = coef_logit,
  cbf_referencia = 196.15,
  fecha_entrenamiento = as.character(Sys.Date()),
  n_observaciones_mco   = nrow(dat_mco),
  n_observaciones_logit = nrow(dat_logit)
)

write_json(exportar, "coeficientes_modelo.json", pretty = TRUE, auto_unbox = TRUE)
cat("Coeficientes exportados a coeficientes_modelo.json\n")
cat("Estos valores son los que replica api/simulate.php\n")

dbDisconnect(con)
