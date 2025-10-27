-- =====================================================================================================================
-- ANÁLISIS OPERACIONAL DEL SISTEMA DE TRANSPORTE PÚBLICO TERRESTRE - MEDELLÍN
-- =====================================================================================================================
--
-- PROYECTO:    Consultas de Inteligencia de Negocio para Terminales de Transporte
-- AUTOR:       Juan Jose Tamayo Ospina
-- ID:          000193632
-- UNIVERSIDAD: Universidad Pontificia Bolivariana
-- FECHA:       Julio 2025
-- VERSION:     1.0
--
-- DESCRIPCIÓN GENERAL:
-- Este archivo contiene consultas SQL especializadas para el análisis de la dimensión operacional
-- de las terminales de transporte público de Medellín. Las consultas están diseñadas para 
-- proporcionar insights estratégicos que apoyen la toma de decisiones gerenciales y la 
-- optimización de operaciones.
--
-- ALCANCE DEL ANÁLISIS:
-- - Análisis de flujo de pasajeros por origen geográfico
-- - Evaluación comparativa de rendimiento entre terminales
-- - Análisis temporal de variaciones operacionales
-- - Identificación de patrones de demanda y tendencias
--
-- PERÍODO DE ANÁLISIS: Diciembre 2024 (82,748 registros de llegadas)
-- FUENTE DE DATOS: Terminales de Transportes de Medellín S.A. - Datos Abiertos
--
-- =====================================================================================================================

-- =====================================================================================================================
-- CONSULTA 1: RANKING DE CIUDADES ORIGEN POR VOLUMEN DE PASAJEROS - TERMINAL DEL SUR
-- =====================================================================================================================
--
-- █████████████████████████████████████████████████████████████████████████████████████████████████████████████████
-- ██                                    ANÁLISIS DE PARTICIPACIÓN GEOGRÁFICA                                     ██
-- █████████████████████████████████████████████████████████████████████████████████████████████████████████████████
--
-- OBJETIVO DE NEGOCIO:
-- Identificar las ciudades que generan mayor demanda de transporte hacia la Terminal del Sur,
-- estableciendo un ranking detallado que permita la asignación estratégica de recursos y la
-- planificación de rutas con base en el volumen real de pasajeros.
--
-- APLICACIONES ESTRATÉGICAS:
-- • Planificación de capacidad de recepción en Terminal del Sur
-- • Negociación de tarifas y frecuencias con empresas operadoras
-- • Identificación de mercados prioritarios para inversión en infraestructura
-- • Análisis de concentración geográfica de la demanda
-- • Desarrollo de estrategias de marketing territorial
--
-- INDICADORES CLAVE GENERADOS:
-- ✓ Ranking absoluto por volumen de pasajeros
-- ✓ Participación porcentual en el total de llegadas
-- ✓ Distribución geográfica por subregiones
-- ✓ Identificación del top 10 de ciudades más relevantes
--
-- METODOLOGÍA TÉCNICA:
-- La consulta utiliza funciones de ventana (ROW_NUMBER, SUM OVER) para generar rankings
-- dinámicos y cálculos de participación porcentual. Se implementa una estructura CTE
-- (Common Table Expression) para optimizar el rendimiento y mejorar la legibilidad.
--
-- INTERPRETACIÓN DE RESULTADOS:
-- - Posición 1-3: Ciudades estratégicas críticas (alta prioridad operacional)
-- - Posición 4-7: Ciudades importantes (prioridad media)
-- - Posición 8-10: Ciudades complementarias (monitoreo continuo)
-- - Porcentaje >10%: Dependencia significativa de la ciudad
-- - Porcentaje 5-10%: Contribución importante
-- - Porcentaje <5%: Contribución complementaria
--
-- =====================================================================================================================

WITH viajes_a_medellin AS (

    -- ═══════════════════════════════════════════════════════════════════════════════════════════════════════════════
    -- SUBCONSULTA 1: AGREGACIÓN DE PASAJEROS POR CIUDAD ORIGEN
    -- ═══════════════════════════════════════════════════════════════════════════════════════════════════════════════
    -- Agrupa y suma los pasajeros transportados desde cada ciudad hacia la Terminal del Sur
    -- durante el mes de diciembre, incluyendo información geográfica contextual

    SELECT
        v.ciudad_id,
        c.descripcion AS ciudad_origen,
        s.descripcion AS subregion,
        t.descripcion AS terminal,
        SUM(v.cantidad_pasajeros) AS total_pasajeros
    FROM viajes v
    JOIN ciudades c ON v.ciudad_id = c.id
    JOIN subregiones s ON c.subregion_id = s.id
    JOIN terminales t on v.terminal_id = t.id
    WHERE t.descripcion = 'TERMINAL DEL SUR'
      AND EXTRACT(MONTH FROM v.fecha_salida) = 12
    GROUP BY v.ciudad_id, c.descripcion, s.descripcion, t.descripcion
),
ranking_ciudades AS (

    -- ═══════════════════════════════════════════════════════════════════════════════════════════════════════════════
    -- SUBCONSULTA 2: GENERACIÓN DE RANKING Y CÁLCULO DE PARTICIPACIÓN PORCENTUAL
    -- ═══════════════════════════════════════════════════════════════════════════════════════════════════════════════
    -- Aplica funciones de ventana para crear el ranking ordenado y calcular la participación
    -- porcentual de cada ciudad en el total de pasajeros recibidos por la terminal

    SELECT
        ciudad_origen,
        subregion,
        total_pasajeros,
        terminal,
        ROW_NUMBER() OVER (ORDER BY total_pasajeros DESC) AS posicion,
        ROUND(100.0 * total_pasajeros / SUM(total_pasajeros) OVER (), 2) AS porcentaje_total
    FROM viajes_a_medellin
)

-- ═══════════════════════════════════════════════════════════════════════════════════════════════════════════════════
-- CONSULTA PRINCIPAL: PRESENTACIÓN DEL TOP 10 DE CIUDADES ORIGEN
-- ═══════════════════════════════════════════════════════════════════════════════════════════════════════════════════
-- Presenta los resultados finales ordenados por volumen de pasajeros, limitando a las 10
-- ciudades más importantes para facilitar el análisis y la toma de decisiones estratégicas

SELECT
    posicion,
    terminal,
    ciudad_origen,
    subregion,
    total_pasajeros,
    porcentaje_total
FROM ranking_ciudades
ORDER BY posicion
LIMIT 10;

-- =====================================================================================================================
-- CONSULTA 2: ANÁLISIS TEMPORAL DE VARIACIONES DIARIAS DE FLUJO DE PASAJEROS
-- =====================================================================================================================
--
-- █████████████████████████████████████████████████████████████████████████████████████████████████████████████████
-- ██                                   MONITOREO DE TENDENCIAS OPERACIONALES                                    ██
-- █████████████████████████████████████████████████████████████████████████████████████████████████████████████████
--
-- OBJETIVO DE NEGOCIO:
-- Analizar las variaciones diarias en el flujo de pasajeros hacia ambas terminales,
-- identificando patrones de crecimiento, declive o estabilidad que permitan optimizar
-- la asignación de recursos operacionales y detectar anomalías en el servicio.
--
-- APLICACIONES ESTRATÉGICAS:
-- • Detección temprana de anomalías operacionales
-- • Planificación de personal y recursos por terminal
-- • Análisis de estacionalidad y patrones de demanda
-- • Evaluación de impacto de eventos externos en la operación
-- • Optimización de horarios de mayor demanda
-- • Monitoreo de performance comparativo entre terminales
--
-- INDICADORES CLAVE GENERADOS:
-- ✓ Volumen diario de pasajeros por terminal
-- ✓ Variación absoluta día a día (diferencias)
-- ✓ Tendencias de crecimiento o declive
-- ✓ Comparación de patrones entre Terminal Norte y Sur
-- ✓ Identificación de días con comportamiento atípico
--
-- METODOLOGÍA TÉCNICA:
-- Implementa la función LAG() para análisis de series temporales, permitiendo comparar
-- cada día con el anterior. La función COALESCE maneja valores nulos del primer día
-- de cada terminal, garantizando integridad en los cálculos.
--
-- INTERPRETACIÓN DE RESULTADOS:
-- - Diferencia positiva: Incremento en llegadas (mayor demanda)
-- - Diferencia negativa: Reducción en llegadas (menor demanda)
-- - Diferencia cercana a 0: Estabilidad operacional
-- - Variaciones >±500 pasajeros: Requieren análisis detallado
-- - Patrones consistentes: Operación predecible
-- - Variaciones erráticas: Posibles problemas operacionales
--
-- ALERTAS SUGERIDAS:
-- 🔴 Caída >30% vs día anterior: Alerta crítica
-- 🟡 Variación 15-30%: Alerta media - investigar causas
-- 🟢 Variación <15%: Operación normal
--
-- =====================================================================================================================

WITH pasajeros_dia AS (

    -- ═══════════════════════════════════════════════════════════════════════════════════════════════════════════════
    -- SUBCONSULTA 1: AGREGACIÓN DIARIA DE PASAJEROS POR TERMINAL
    -- ═══════════════════════════════════════════════════════════════════════════════════════════════════════════════
    -- Consolida el total de pasajeros que llegaron cada día a cada terminal,
    -- creando la base temporal para el análisis de variaciones

    SELECT
        DATE(v.fecha_llegada) AS fecha,
        t.descripcion AS terminal,
        SUM(v.cantidad_pasajeros) AS pasajeros
    FROM viajes v
    JOIN terminales t ON v.terminal_id = t.id
    GROUP BY DATE(v.fecha_llegada), t.descripcion
),
con_diferencias AS (

    -- ═══════════════════════════════════════════════════════════════════════════════════════════════════════════════
    -- SUBCONSULTA 2: CÁLCULO DE VARIACIONES DÍA A DÍA POR TERMINAL
    -- ═══════════════════════════════════════════════════════════════════════════════════════════════════════════════
    -- Utiliza función LAG() con PARTITION BY terminal para comparar cada día con el anterior
    -- dentro de la misma terminal, calculando diferencias absolutas y relativas

    SELECT
        fecha,
        terminal,
        pasajeros,
        LAG(pasajeros) OVER (PARTITION BY terminal ORDER BY fecha) AS pasajeros_dia_anterior,
        pasajeros - LAG(pasajeros) OVER (PARTITION BY terminal ORDER BY fecha) AS diferencia
    FROM pasajeros_dia
)

-- ═══════════════════════════════════════════════════════════════════════════════════════════════════════════════════
-- CONSULTA PRINCIPAL: REPORTE DE VARIACIONES TEMPORALES CON TRATAMIENTO DE NULOS
-- ═══════════════════════════════════════════════════════════════════════════════════════════════════════════════════
-- Presenta el análisis temporal completo, manejando valores nulos del primer día de cada
-- terminal y proporcionando una vista clara de las tendencias operacionales

SELECT
    fecha,
    terminal,
    pasajeros,
    COALESCE(pasajeros_dia_anterior, 0) AS pasajeros_dia_anterior,
    COALESCE(diferencia, 0) AS diferencia
FROM con_diferencias
ORDER BY terminal, fecha;