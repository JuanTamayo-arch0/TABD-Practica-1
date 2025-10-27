# 🚌 Sistema de Gestión de Transporte Público Terrestre - Medellín

![PostgreSQL](https://img.shields.io/badge/PostgreSQL-316192?style=for-the-badge&logo=postgresql&logoColor=white)
![ORACLE](https://img.shields.io/badge/Oracle-F80000?style=for-the-badge&logo=oracle&logoColor=white)
![SQL](https://img.shields.io/badge/SQL-CC2927?style=for-the-badge&logo=microsoft-sql-server&logoColor=white)
![GitHub](https://img.shields.io/badge/GitHub-181717?style=for-the-badge&logo=github&logoColor=white)

## 📋 Descripción del Proyecto

Este repositorio contiene la implementación completa de una base de datos relacional en **PostgreSQL** y **ORACLE** para la gestión y análisis del sistema de transporte público terrestre de Medellín. El proyecto está basado en datos reales de llegadas y salidas de vehículos de las Terminales de Transporte de Medellín S.A. durante diciembre de 2024.

### 🎯 Objetivo

Desarrollar un sistema de base de datos normalizado que permita el análisis eficiente de:
- ✅ Flujo de pasajeros entre ciudades y terminales
- ✅ Rendimiento operacional de empresas transportadoras
- ✅ Patrones temporales de demanda de transporte
- ✅ Estadísticas agregadas para reportes gerenciales

---

## 👥 Equipo de Desarrollo

### 👨‍💻 Integrantes

| Estudiante | ID | Correo Institucional | Rol |
|------------|----|--------------------|-----|
| **Juan José Tamayo Ospina** | 000193632 | juan.tamayoo@upb.edu.co | ESTUDIANTE |
| **Daniel Cardona Gonzalez** | 000414882 | daniel.cardonag.col@upb.edu.co | ESTUDIANTE |

### 🏫 Información Académica
- **Universidad:** Universidad Pontificia Bolivariana
- **Programa:** Ingenieria en Sistemas e Informatica
- **Materia:** Topicos Avanzados de Bases de Datos
- **Período:** 2025-1
- **Fecha de Entrega:** Julio 2025

---

## 📊 Datos del Proyecto

### 📈 Estadísticas de la Base de Datos
- **Registros procesados:** 82,748 viajes de llegada
- **Período de análisis:** Diciembre 2024
- **Terminales:** Norte y Sur de Medellín
- **Empresas registradas:** [114]
- **Ciudades origen:** [180]

### 🌐 Fuente de Datos
- **Proveedor:** Terminales de Transportes de Medellín S.A.
- **Plataforma:** Datos Abiertos de Colombia
- **URL:** [https://www.datos.gov.co/Transporte/Llegada-y-Salidas-de-Veh-culos-de-la-Terminal-de-T/pfsr-mdyi](https://www.datos.gov.co/Transporte/Llegada-y-Salidas-de-Veh-culos-de-la-Terminal-de-T/pfsr-mdyi)

---

## 🏗️ Arquitectura del Sistema

### 🎨 Modelo de Datos
El sistema implementa un **modelo relacional normalizado en 3FN** que incluye:

#### 📋 Tablas Principales
- **`terminales`** - Catálogo de terminales de Medellín
- **`empresas`** - Empresas operadoras de transporte
- **`vehiculos`** - Clasificación de tipos de vehículos
- **`subregiones`** - División geográfica de Antioquia
- **`ciudades`** - Ciudades y municipios de origen
- **`viajes`** - Registro principal de viajes (tabla de hechos)

#### 📊 Tablas de Análisis
- **`estadisticas_diarias`** - Estadísticas agregadas por día/terminal/empresa

### ⚙️ Funcionalidades Implementadas
- **🔧 Funciones:** Cálculo de duración promedio de viajes
- **📝 Procedimientos:** Actualización automática of estadísticas
- **🔄 Triggers:** Mantenimiento automático de datos agregados
- **👤 Seguridad:** Usuario dedicado con privilegios mínimos

---

## 📊 Consultas de Análisis Implementadas

### 🏆 Consulta 1: Ranking de Ciudades por Volumen de Pasajeros
**Objetivo:** Identificar las 10 ciudades que más pasajeros enviaron a la Terminal del Sur

**Métricas generadas:**
- Ranking por volumen de pasajeros
- Participación porcentual del total
- Distribución por subregiones

### 📈 Consulta 2: Análisis Temporal de Variaciones Diarias
**Objetivo:** Comparar flujo diario de pasajeros entre terminales

**Métricas generadas:**
- Variaciones día a día por terminal
- Tendencias de crecimiento/declive
- Detección de anomalías operacionales

---

## 📁 Entregables del Proyecto

### 📄 Documentación
- [x] **proceso_infraestructura.pdf** - Proceso de configuración de infraestructura y conectividad desde IDE
- [x] **interaccion_ia.pdf** - Documentación de uso de herramientas de IA en el desarrollo

### 🖼️ Diagramas
- [x] **diagrama_relacional.png** - Diagrama ER completo con nomenclatura y relaciones

### 💻 Scripts
- [x] **Script_implementacion.sql** - Implementación completa del modelo (UTF-8)
- [x] **Scripts_consultas_sql.sql** - Consultas de análisis operacional (UTF-8)

### 📊 Resultados
- [x] **Archivos de salida** - Resultados de ejecución de consultas en Excel/texto

### ⚙️ Configuración
- [x] **.gitignore** - Configuración para repositorio de base de datos

---

## 🛠️ Tecnologías Utilizadas

| Tecnología | Versión | Propósito |
|-----------|---------|-----------|
| **PostgreSQL** | 12+ | Sistema de gestión de base de datos |
| **ORACLE** | 23 free version | Sistema de gestión de base de datos |
| **SQL** | ANSI SQL | Lenguaje de consulta y manipulación de datos |
| **Git** | 2.0+ | Control de versiones |
| **DataGrip/DBeaver** | Última | IDE para desarrollo y testing |

---


## 📞 Contacto

Para consultas sobre este proyecto académico:

- **Juan José Tamayo Ospina:** juan.tamayoo@upb.edu.co
- **Daniel Cardona Gonzalez:** daniel.cardonag.col@upb.edu.co

---

## 📜 Licencia

Este proyecto es desarrollado con fines académicos para la Universidad Pontificia Bolivariana. Los datos utilizados provienen de fuentes públicas del gobierno colombiano.

---

**📅 Desarrollado en Julio 2025**

**🎓 Universidad Pontificia Bolivariana - Medellín, Colombia**

