
# AVANCE PROYECTO: Impacto del desempleo y subempleo en el consumo
#           de los hogares ecuatorianos
# Alcance:  Ciudad de Guayaquil - ENEMDU 2023
# Autores:  José León Veliz / Ronald Cherrez / Daniel Flores


#  1: INSTALACION Y CARGA DE LIBRERIAS


 #Instalar paquetes 
 install.packages("DBI")
 install.packages("odbc")
 install.packages("ggplot2")
 install.packages("dplyr")
 install.packages("tidyr")
 install.packages("scales")
 install.packages("FactoMineR")
 install.packages("factoextra")
 install.packages("corrplot")
 install.packages("car")
 install.packages("lmtest")
 install.packages("nortest")
 install.packages("ggcorrplot")
 install.packages("RColorBrewer")

library(DBI)
library(odbc)
library(ggplot2)
library(dplyr)
library(tidyr)
library(scales)
library(FactoMineR)
library(factoextra)
library(corrplot)
library(car)
library(lmtest)
library(nortest)
library(ggcorrplot)
library(RColorBrewer)

#  2: CONEXION A SQL SERVER

con <- dbConnect(odbc::odbc(),
                 dsn = "dsn_talleres",
                 uid = Sys.getenv("DB_USER"),
                 pwd = Sys.getenv("DB_PASS"))

# Cargar tabla final desde SQL Server
 dat <- dbGetQuery(con, "select * from dbProyecto.dbo.hogar_guayaquil")

# Ver estructura general
str(dat)
dim(dat)
head(dat)



#  3: LIMPIEZA Y PREPARACION DE VARIABLES EN R

# Convertir ingpc e ingrl a numerico
# ingpc viene con coma decimal desde SQL → reemplazar
dat$ingpc_num <- as.numeric(gsub(",", ".", dat$ingpc))
dat$ingrl_num <- as.numeric(gsub(",", ".", dat$ingrl))
dat$fexp_num  <- as.numeric(gsub(",", ".", dat$fexp))
dat$edad      <- as.numeric(dat$p03)
dat$cuartos   <- as.numeric(dat$vi06)

# Calcular número de personas por hogar
# y hacinamiento (personas / cuartos)
personas_hogar <- dbGetQuery(con,
                             "select id_hogar, count(*) as n_personas
   from dbProyecto.dbo.personas_enemdu_2023
   where ciudad = '90150'
   group by id_hogar")

dat <- merge(dat, personas_hogar, by = "id_hogar", all.x = TRUE)
dat$hacinamiento <- dat$n_personas / dat$cuartos

# Variable dummy pobreza (1 = pobre, 0 = no pobre)
dat$pobre_bin <- ifelse(dat$es_pobre == "Pobre", 1, 0)

# Variable dummy pobreza extrema
dat$pobre_ext_bin <- ifelse(dat$es_pobre_extremo == "Pobre extremo", 1, 0)

# Canasta básica familiar dic 2023
CBF <- 784.61 / 4  # umbral per capita: CBF del hogar ($784.61, 4 miembros) / 4 = $196.15

# Reordenar condicion_laboral como factor ordenado
dat$condicion_laboral <- factor(dat$condicion_laboral,
                                levels = c("Empleo adecuado/pleno",
                                           "Otro empleo no adecuado",
                                           "Subempleo por insuf. de horas",
                                           "Desempleo oculto",
                                           "Desempleo abierto",
                                           "Empleo no remunerado",
                                           "Inactivo"))

# Nivel instruccion como factor ordenado
dat$nivel_instruccion <- factor(dat$nivel_instruccion,
                                levels = c("Ninguno", "Centro de alfabetizacion", "Primaria",
                                           "Educacion basica", "Secundaria", "Bachillerato",
                                           "Superior no universitario", "Superior universitario",
                                           "Posgrado", "Se ignora"))

# Subconjunto solo con condiciones laborales principales para análisis
dat_activos <- dat %>%
  filter(condicion_laboral %in% c("Empleo adecuado/pleno",
                                  "Subempleo por insuf. de horas",
                                  "Otro empleo no adecuado",
                                  "Desempleo abierto"))

cat("Total de hogares cargados:", nrow(dat), "\n")
cat("Hogares con ingpc válido:", sum(!is.na(dat$ingpc_num)), "\n")
cat("Rango de ingpc:", min(dat$ingpc_num, na.rm=TRUE),
    "-", max(dat$ingpc_num, na.rm=TRUE), "\n")


# 4: ANALISIS UNIVARIANTE


# 4.1 Distribucion de la condicion laboral
tabla_condact <- dat %>%
  count(condicion_laboral) %>%
  mutate(porcentaje = round(n / sum(n) * 100, 1)) %>%
  arrange(desc(n))

print(tabla_condact)

ggplot(tabla_condact, aes(x = reorder(condicion_laboral, n), y = porcentaje,
                          fill = condicion_laboral)) +
  geom_bar(stat = "identity") +
  geom_text(aes(label = paste0(porcentaje, "%")), hjust = -0.1, size = 3.5) +
  coord_flip() +
  scale_fill_brewer(palette = "Blues", direction = -1) +
  labs(title = "Distribución de jefes de hogar por condición laboral",
       subtitle = "Guayaquil 2023 - ENEMDU",
       x = "", y = "Porcentaje (%)",
       caption = "Fuente: INEC - ENEMDU 2023") +
  theme_minimal() +
  theme(legend.position = "none",
        plot.title = element_text(face = "bold", size = 13))


# 4.2 Distribucion del ingreso per capita
summary(dat$ingpc_num)

ggplot(dat %>% filter(!is.na(ingpc_num) & ingpc_num < 2000),
       aes(x = ingpc_num)) +
  geom_histogram(bins = 40, fill = "#2E74B5", color = "white", alpha = 0.8) +
  geom_vline(xintercept = CBF, color = "red", linetype = "dashed", linewidth = 1) +
  annotate("text", x = CBF + 30, y = 300,
           label = paste0("CBF: $", CBF), color = "red", size = 3.5) +
  labs(title = "Distribución del ingreso per cápita del hogar",
       subtitle = "Guayaquil 2023 - ENEMDU | Línea roja = CBF per cápita ($196.15 = $784.61 / 4)",
       x = "Ingreso per cápita (USD)", y = "Frecuencia",
       caption = "Fuente: INEC - ENEMDU 2023") +
  theme_minimal() +
  theme(plot.title = element_text(face = "bold", size = 13))


#4.3 Distribucion de pobreza
tabla_pobreza <- dat %>%
  filter(es_pobre != "Sin dato") %>%
  count(es_pobre) %>%
  mutate(porcentaje = round(n / sum(n) * 100, 1))

print(tabla_pobreza)

ggplot(tabla_pobreza, aes(x = es_pobre, y = porcentaje, fill = es_pobre)) +
  geom_bar(stat = "identity", width = 0.5) +
  geom_text(aes(label = paste0(porcentaje, "%")), vjust = -0.5, size = 4) +
  scale_fill_manual(values = c("Pobre" = "#E74C3C", "No pobre" = "#2E74B5")) +
  labs(title = "Situación de pobreza por ingresos",
       subtitle = "Jefes de hogar - Guayaquil 2023",
       x = "", y = "Porcentaje (%)",
       caption = "Fuente: INEC - ENEMDU 2023") +
  theme_minimal() +
  theme(legend.position = "none",
        plot.title = element_text(face = "bold", size = 13))


#  4.4 Cobertura de la Canasta Basica Familiar 
tabla_cbf <- dat %>%
  filter(cubre_canasta != "Sin dato") %>%
  count(cubre_canasta) %>%
  mutate(porcentaje = round(n / sum(n) * 100, 1))

print(tabla_cbf)

ggplot(tabla_cbf, aes(x = "", y = porcentaje, fill = cubre_canasta)) +
  geom_bar(stat = "identity", width = 1) +
  coord_polar("y") +
  geom_text(aes(label = paste0(porcentaje, "%\n(", n, " hogares)")),
            position = position_stack(vjust = 0.5), size = 4, color = "white", fontface = "bold") +
  scale_fill_manual(values = c("No cubre CBF" = "#E74C3C", "Si cubre CBF" = "#2E74B5")) +
  labs(title = "Hogares según cobertura de la Canasta Básica Familiar",
       subtitle = "CBF per cápita = $196.15 (784.61/4) | Guayaquil - ENEMDU 2023",
       fill = "", caption = "Fuente: INEC - ENEMDU 2023") +
  theme_void() +
  theme(plot.title = element_text(face = "bold", size = 13))


# 4.5 Nivel de instruccion
tabla_educ <- dat %>%
  filter(!is.na(nivel_instruccion) & nivel_instruccion != "Se ignora") %>%
  count(nivel_instruccion) %>%
  mutate(porcentaje = round(n / sum(n) * 100, 1))

ggplot(tabla_educ, aes(x = nivel_instruccion, y = porcentaje, fill = porcentaje)) +
  geom_bar(stat = "identity") +
  geom_text(aes(label = paste0(porcentaje, "%")), hjust = -0.1, size = 3) +
  coord_flip() +
  scale_fill_gradient(low = "#BDD7EE", high = "#1F3864") +
  labs(title = "Nivel de instrucción del jefe de hogar",
       subtitle = "Guayaquil 2023 - ENEMDU",
       x = "", y = "Porcentaje (%)",
       caption = "Fuente: INEC - ENEMDU 2023") +
  theme_minimal() +
  theme(legend.position = "none",
        plot.title = element_text(face = "bold", size = 13))


#  4.6 Acceso a IESS 
tabla_iess <- dat %>%
  filter(tiene_iess != "Sin dato") %>%
  count(tiene_iess) %>%
  mutate(porcentaje = round(n / sum(n) * 100, 1))

print(tabla_iess)



# 5: ANALISIS BIVARIANTE

#  5.1 Ingreso per capita por condicion laboral (boxplot) 
ggplot(dat %>% filter(!is.na(ingpc_num) & !is.na(condicion_laboral)),
       aes(x = condicion_laboral, y = ingpc_num, fill = condicion_laboral)) +
  geom_boxplot(outlier.shape = 21, outlier.size = 1.5, alpha = 0.8) +
  geom_hline(yintercept = CBF, color = "red", linetype = "dashed", linewidth = 1) +
  annotate("text", x = 1, y = CBF + 40,
           label = paste0("CBF $", CBF), color = "red", size = 3.5) +
  coord_flip() +
  scale_fill_brewer(palette = "Blues", direction = -1) +
  scale_y_continuous(limits = c(0, 2000)) +
  labs(title = "Ingreso per cápita del hogar según condición laboral del jefe",
       subtitle = "Guayaquil 2023 | Línea roja = Canasta Básica Familiar",
       x = "", y = "Ingreso per cápita (USD)",
       caption = "Fuente: INEC - ENEMDU 2023") +
  theme_minimal() +
  theme(legend.position = "none",
        plot.title = element_text(face = "bold", size = 12))


#5.2 Brecha de ingreso respecto al empleo adecuado 
ingreso_ref <- mean(dat$ingpc_num[dat$condicion_laboral == "Empleo adecuado/pleno"],
                    na.rm = TRUE)

brecha <- dat %>%
  filter(!is.na(ingpc_num) & !is.na(condicion_laboral)) %>%
  group_by(condicion_laboral) %>%
  summarise(ingreso_promedio = mean(ingpc_num, na.rm = TRUE)) %>%
  mutate(brecha_pct = round((ingreso_ref - ingreso_promedio) / ingreso_ref * 100, 1))

print(brecha)

ggplot(brecha, aes(x = reorder(condicion_laboral, -brecha_pct),
                   y = brecha_pct, fill = brecha_pct)) +
  geom_bar(stat = "identity") +
  geom_text(aes(label = paste0(brecha_pct, "%")), hjust = -0.1, size = 3.5) +
  coord_flip() +
  scale_fill_gradient(low = "#BDD7EE", high = "#C0392B") +
  labs(title = "Brecha de ingreso respecto al empleo adecuado/pleno",
       subtitle = "% de ingreso que cada grupo gana menos que el empleo adecuado | Guayaquil 2023",
       x = "", y = "Brecha porcentual (%)",
       caption = "Fuente: INEC - ENEMDU 2023") +
  theme_minimal() +
  theme(legend.position = "none",
        plot.title = element_text(face = "bold", size = 12))


#  5.3 Cobertura CBF por condicion laboral
cbf_condact <- dat %>%
  filter(cubre_canasta != "Sin dato" & !is.na(condicion_laboral)) %>%
  group_by(condicion_laboral, cubre_canasta) %>%
  summarise(n = n(), .groups = "drop") %>%
  group_by(condicion_laboral) %>%
  mutate(pct = round(n / sum(n) * 100, 1))

ggplot(cbf_condact, aes(x = condicion_laboral, y = pct, fill = cubre_canasta)) +
  geom_bar(stat = "identity") +
  geom_text(aes(label = paste0(pct, "%")),
            position = position_stack(vjust = 0.5), size = 3, color = "white") +
  coord_flip() +
  scale_fill_manual(values = c("No cubre CBF" = "#E74C3C", "Si cubre CBF" = "#2E74B5")) +
  labs(title = "Cobertura de la Canasta Básica Familiar según condición laboral",
       subtitle = "Guayaquil 2023 - ENEMDU | CBF per cápita = $196.15 (784.61/4)",
       x = "", y = "Porcentaje (%)", fill = "",
       caption = "Fuente: INEC - ENEMDU 2023") +
  theme_minimal() +
  theme(plot.title = element_text(face = "bold", size = 12))


#  5.4 Pobreza por condicion laboral y sexo 
pobreza_sexo <- dat %>%
  filter(es_pobre != "Sin dato" & !is.na(condicion_laboral)) %>%
  group_by(condicion_laboral, sexo) %>%
  summarise(pct_pobre = round(mean(pobre_bin, na.rm=TRUE) * 100, 1),
            n = n(), .groups = "drop")

ggplot(pobreza_sexo, aes(x = condicion_laboral, y = pct_pobre, fill = sexo)) +
  geom_bar(stat = "identity", position = "dodge") +
  geom_text(aes(label = paste0(pct_pobre, "%")),
            position = position_dodge(width = 0.9), vjust = -0.3, size = 3) +
  scale_fill_manual(values = c("Hombre" = "#2E74B5", "Mujer" = "#E74C3C")) +
  coord_flip() +
  labs(title = "Tasa de pobreza por condición laboral y sexo del jefe de hogar",
       subtitle = "Guayaquil 2023 - ENEMDU",
       x = "", y = "% en situación de pobreza", fill = "Sexo",
       caption = "Fuente: INEC - ENEMDU 2023") +
  theme_minimal() +
  theme(plot.title = element_text(face = "bold", size = 12))


#  5.5 IESS por condicion laboral 
iess_condact <- dat %>%
  filter(tiene_iess != "Sin dato" & !is.na(condicion_laboral)) %>%
  group_by(condicion_laboral) %>%
  summarise(pct_iess = round(mean(tiene_iess == "Si tiene IESS") * 100, 1))

ggplot(iess_condact, aes(x = reorder(condicion_laboral, pct_iess),
                         y = pct_iess, fill = pct_iess)) +
  geom_bar(stat = "identity") +
  geom_text(aes(label = paste0(pct_iess, "%")), hjust = -0.1, size = 3.5) +
  coord_flip() +
  scale_fill_gradient(low = "#BDD7EE", high = "#1F3864") +
  labs(title = "Acceso al IESS según condición laboral del jefe de hogar",
       subtitle = "Proxy de formalidad laboral | Guayaquil 2023",
       x = "", y = "% con afiliación al IESS",
       caption = "Fuente: INEC - ENEMDU 2023") +
  theme_minimal() +
  theme(legend.position = "none",
        plot.title = element_text(face = "bold", size = 12))


# 5.6 Hacinamiento por condicion laboral
hacin_condact <- dat %>%
  filter(!is.na(hacinamiento) & !is.na(condicion_laboral) & hacinamiento < 10) %>%
  group_by(condicion_laboral) %>%
  summarise(promedio_hacinamiento = round(mean(hacinamiento, na.rm=TRUE), 2))

ggplot(hacin_condact, aes(x = reorder(condicion_laboral, promedio_hacinamiento),
                          y = promedio_hacinamiento, fill = promedio_hacinamiento)) +
  geom_bar(stat = "identity") +
  geom_text(aes(label = promedio_hacinamiento), hjust = -0.1, size = 3.5) +
  coord_flip() +
  scale_fill_gradient(low = "#BDD7EE", high = "#C0392B") +
  labs(title = "Promedio de hacinamiento por condición laboral",
       subtitle = "Hacinamiento = personas / cuartos | Guayaquil 2023",
       x = "", y = "Personas por cuarto (promedio)",
       caption = "Fuente: INEC - ENEMDU 2023") +
  theme_minimal() +
  theme(legend.position = "none",
        plot.title = element_text(face = "bold", size = 12))


# 5.7 Correlacion entre variables numericas 
vars_numericas <- dat %>%
  select(ingpc_num, ingrl_num, edad, hacinamiento, pobre_bin, pobre_ext_bin) %>%
  rename("Ingreso per capita" = ingpc_num,
         "Ingreso laboral" = ingrl_num,
         "Edad" = edad,
         "Hacinamiento" = hacinamiento,
         "Pobreza" = pobre_bin,
         "Pobreza extrema" = pobre_ext_bin) %>%
  na.omit()

matriz_cor <- cor(vars_numericas)
print(round(matriz_cor, 3))

ggcorrplot(matriz_cor,
           method = "circle",
           type = "lower",
           lab = TRUE,
           lab_size = 3,
           colors = c("#C0392B", "white", "#2E74B5"),
           title = "Matriz de correlación entre variables numéricas",
           ggtheme = theme_minimal())


# 6: MODELO MCO - REGRESION LINEAL MULTIPLE

# Variable dependiente: ingpc_num (ingreso per capita)
# Variable independiente principal: condicion_laboral
# Variables de control: sexo, edad, nivel instruccion,
#                       tiene_iess, tipo_vivienda, hacinamiento
# Ponderación: fexp_num (factor de expansión INEC)


# Preparar datos para el modelo
dat_modelo <- dat %>%
  filter(!is.na(ingpc_num) &
           !is.na(condicion_laboral) &
           !is.na(sexo) &
           !is.na(edad) &
           !is.na(nivel_instruccion) &
           !is.na(fexp_num) &
           ingpc_num > 0 &
           nivel_instruccion != "Se ignora") %>%
  mutate(
    # Log del ingreso para corregir asimetría
    log_ingpc = log(ingpc_num),
    # Dummy de empleo formal (tiene IESS)
    formal = ifelse(tiene_iess == "Si tiene IESS", 1, 0),
    # Dummy vivienda adecuada
    vivienda_adecuada = ifelse(tipo_vivienda %in%
                                 c("Casa o villa", "Departamento en edificio"), 1, 0)
  )

cat("Observaciones para el modelo:", nrow(dat_modelo), "\n")

# Modelo MCO con log del ingreso
modelo_mco <- lm(log_ingpc ~ condicion_laboral + sexo + edad +
                   nivel_instruccion + formal + vivienda_adecuada +
                   hacinamiento,
                 data = dat_modelo,
                 weights = fexp_num)

summary(modelo_mco)


# 6.1 Validacion del modelo 

# Graficos de diagnostico
par(mfrow = c(2, 2))
plot(modelo_mco)
par(mfrow = c(1, 1))

# Test de normalidad de residuos
residuos <- residuals(modelo_mco)
ad.test(residuos)  # Anderson-Darling

# Test de homocedasticidad (Breusch-Pagan)
bptest(modelo_mco)

# Factor de inflacion de varianza (multicolinealidad)
vif(modelo_mco)


# 6.2 Grafico de coeficientes del modelo 
coefs <- as.data.frame(summary(modelo_mco)$coefficients)
coefs$variable <- rownames(coefs)
coefs <- coefs[-1, ]  # Quitar intercepto
names(coefs) <- c("estimado", "error_std", "t_value", "p_value", "variable")

# Marcar significancia
coefs$significativo <- ifelse(coefs$p_value < 0.05, "Significativo", "No significativo")

ggplot(coefs, aes(x = reorder(variable, estimado),
                  y = estimado, color = significativo)) +
  geom_point(size = 3) +
  geom_errorbar(aes(ymin = estimado - 1.96 * error_std,
                    ymax = estimado + 1.96 * error_std), width = 0.3) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "gray50") +
  coord_flip() +
  scale_color_manual(values = c("Significativo" = "#2E74B5",
                                "No significativo" = "#E74C3C")) +
  labs(title = "Coeficientes del modelo MCO (variable dependiente: log ingpc)",
       subtitle = "Intervalos de confianza al 95% | Guayaquil 2023",
       x = "", y = "Coeficiente estimado", color = "",
       caption = "Fuente: INEC - ENEMDU 2023") +
  theme_minimal() +
  theme(plot.title = element_text(face = "bold", size = 11))



# 7: MODELO LOGIT - PROBABILIDAD DE POBREZA
# Variable dependiente: pobre_bin (1=pobre, 0=no pobre)
# Responde: ¿la condición laboral predice la probabilidad
#           de ser pobre por ingresos?


dat_logit <- dat %>%
  filter(!is.na(pobre_bin) &
           !is.na(condicion_laboral) &
           !is.na(sexo) &
           !is.na(edad) &
           !is.na(nivel_instruccion) &
           nivel_instruccion != "Se ignora") %>%
  mutate(formal = ifelse(tiene_iess == "Si tiene IESS", 1, 0))


modelo_logit <- glm(pobre_bin ~ condicion_laboral + sexo + edad +
                      nivel_instruccion + formal,
                    data = dat_logit,
                    family = binomial())

summary(modelo_logit)

# Odds ratios con intervalos de confianza
odds_ratios <- data.frame(
  variable = names(exp(coef(modelo_logit))),
  OR = round(exp(coef(modelo_logit)), 3),
  IC_inferior = round(exp(confint(modelo_logit))[,1], 3),
  IC_superior = round(exp(confint(modelo_logit))[,2], 3)
)
print(odds_ratios)



# 8: ANALISIS MULTIVARIANTE - PCA

# Reduce las variables numéricas a componentes principales
# para identificar patrones de bienestar en los hogares



dat_pca <- dat %>%
  select(ingpc_num, ingrl_num, edad, hacinamiento,
         pobre_bin, pobre_ext_bin) %>%
  na.omit()

# Estandarizar
dat_scaled <- scale(dat_pca)

# PCA sobre todos los datos 
res.pca <- PCA(dat_scaled, scale.unit = TRUE, ncp = 6, graph = FALSE)

# Valores propios
eig.val <- get_eigenvalue(res.pca)
print(eig.val)

# Gráfico de varianza explicada (scree plot)
fviz_eig(res.pca, addlabels = TRUE, ylim = c(0, 100),
         barfill = "#2E74B5", barcolor = "#1F3864") +
  labs(title = "Varianza explicada por componente principal",
       subtitle = "Análisis de bienestar económico - Guayaquil 2023")

# Correlación variables-componentes
var_pca <- get_pca_var(res.pca)
corrplot(var_pca$cos2, is.corr = FALSE)

# Gráfico de variables en el plano PCA
fviz_pca_var(res.pca, col.var = "cos2",
             gradient.cols = c("#BDD7EE", "#2E74B5", "#1F3864"),
             repel = TRUE) +
  labs(title = "Variables en el espacio PCA - Guayaquil 2023")


# Biplot individuos y variables
fviz_pca_biplot(res.pca, repel = FALSE,
                col.var = "#1F3864",
                col.ind = "#BDD7EE",
                alpha.ind = 0.3) +
  labs(title = "Biplot PCA - Hogares y variables de bienestar")





#  9: TABLA RESUMEN FINAL


resumen_final <- dat %>%
  filter(!is.na(condicion_laboral) & !is.na(ingpc_num)) %>%
  group_by(condicion_laboral) %>%
  summarise(
    n_hogares       = n(),
    pct_hogares     = round(n() / nrow(dat) * 100, 1),
    ingpc_promedio  = round(mean(ingpc_num, na.rm = TRUE), 0),
    pct_no_cbf      = round(mean(ingpc_num < CBF, na.rm = TRUE) * 100, 1),
    pct_pobres      = round(mean(pobre_bin, na.rm = TRUE) * 100, 1),
    pct_con_iess    = round(mean(tiene_iess == "Si tiene IESS",
                                 na.rm = TRUE) * 100, 1)
  ) %>%
  arrange(desc(ingpc_promedio))

print(resumen_final)


# CERRAR CONEXION

dbDisconnect(con)
cat("Análisis completado. Conexión cerrada.\n")