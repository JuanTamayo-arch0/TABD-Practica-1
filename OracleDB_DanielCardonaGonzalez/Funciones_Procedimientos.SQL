-- procedimiento tabla estadisticas_diarias ----

CREATE TABLE ESTADISTICAS_DIARIAS
(
    ID                      NUMBER GENERATED AS IDENTITY
        CONSTRAINT ESTADISTICAS_DIARIAS_PK PRIMARY KEY,
    FECHA_LLEGADA          DATE NOT NULL,
    TERMINAL_ID            NUMBER NOT NULL
        CONSTRAINT ESTADISTICAS_TERMINAL_FK
            REFERENCES TERMINALES(ID),
    EMPRESA_ID             NUMBER NOT NULL
        CONSTRAINT ESTADISTICAS_EMPRESA_FK
            REFERENCES EMPRESAS(ID),
    TOTAL_VIAJES           NUMBER NOT NULL,
    TOTAL_PASAJEROS        NUMBER NOT NULL,
    TIEMPO_PROMEDIO_MIN    NUMBER(8,2) NOT NULL,
    FECHA_ACTUALIZACION    TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,

    -- Constraint para evitar duplicados por fecha, terminal y empresa
    CONSTRAINT UK_ESTADISTICAS_DIARIAS
        UNIQUE (FECHA_LLEGADA, TERMINAL_ID, EMPRESA_ID)
);

-- Comentarios de la tabla
COMMENT ON TABLE ESTADISTICAS_DIARIAS IS 'Totalizaciones diarias de viajes por terminal y empresa';
COMMENT ON COLUMN ESTADISTICAS_DIARIAS.ID IS 'Identificador único del registro';
COMMENT ON COLUMN ESTADISTICAS_DIARIAS.FECHA_LLEGADA IS 'Fecha del día de llegada de los viajes';
COMMENT ON COLUMN ESTADISTICAS_DIARIAS.TERMINAL_ID IS 'Terminal de transporte asociada';
COMMENT ON COLUMN ESTADISTICAS_DIARIAS.EMPRESA_ID IS 'Empresa de transporte asociada';
COMMENT ON COLUMN ESTADISTICAS_DIARIAS.TOTAL_VIAJES IS 'Total de viajes realizados en el día';
COMMENT ON COLUMN ESTADISTICAS_DIARIAS.TOTAL_PASAJEROS IS 'Total de pasajeros transportados en el día';
COMMENT ON COLUMN ESTADISTICAS_DIARIAS.TIEMPO_PROMEDIO_MIN IS 'Tiempo promedio de duración de viajes en minutos';
COMMENT ON COLUMN ESTADISTICAS_DIARIAS.FECHA_ACTUALIZACION IS 'Fecha y hora de última actualización';

-- PROCEDIMIENTO PARA CALCULAR ESTADÍSTICAS DIARIAS

CREATE OR REPLACE PROCEDURE SP_ACTUALIZAR_ESTADISTICAS_DIARIAS(
    p_fecha_inicio IN DATE DEFAULT NULL,
    p_fecha_fin IN DATE DEFAULT NULL
) AS
    v_fecha_inicio DATE;
    v_fecha_fin DATE;
    v_count NUMBER;
BEGIN
    -- Si no se proporcionan fechas, procesar el día anterior
    v_fecha_inicio := NVL(p_fecha_inicio, TRUNC(SYSDATE - 1));
    v_fecha_fin := NVL(p_fecha_fin, TRUNC(SYSDATE - 1));

    -- Limpiar estadísticas existentes para el rango de fechas
    DELETE FROM ESTADISTICAS_DIARIAS
    WHERE FECHA_LLEGADA BETWEEN v_fecha_inicio AND v_fecha_fin;

    -- Insertar estadísticas calculadas
    INSERT INTO ESTADISTICAS_DIARIAS (
        FECHA_LLEGADA,
        TERMINAL_ID,
        EMPRESA_ID,
        TOTAL_VIAJES,
        TOTAL_PASAJEROS,
        TIEMPO_PROMEDIO_MIN,
        FECHA_ACTUALIZACION
    )
    SELECT
        TRUNC(v.FECHA_LLEGADA) AS FECHA_LLEGADA,
        v.TERMINAL_ID,
        v.EMPRESA_ID,
        COUNT(*) AS TOTAL_VIAJES,
        SUM(v.CANTIDAD_PASAJEROS) AS TOTAL_PASAJEROS,
        ROUND(AVG((v.FECHA_LLEGADA - v.FECHA_SALIDA) * 24 * 60), 2) AS TIEMPO_PROMEDIO_MIN,
        CURRENT_TIMESTAMP AS FECHA_ACTUALIZACION
    FROM VIAJES v
    WHERE TRUNC(v.FECHA_LLEGADA) BETWEEN v_fecha_inicio AND v_fecha_fin
    GROUP BY
        TRUNC(v.FECHA_LLEGADA),
        v.TERMINAL_ID,
        v.EMPRESA_ID;

    -- Confirmar cambios
    COMMIT;

    -- Log de la operación
    SELECT COUNT(*) INTO v_count FROM ESTADISTICAS_DIARIAS
    WHERE FECHA_LLEGADA BETWEEN v_fecha_inicio AND v_fecha_fin;

    DBMS_OUTPUT.PUT_LINE('Estadísticas actualizadas: ' || v_count || ' registros procesados');

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE_APPLICATION_ERROR(-20001, 'Error actualizando estadísticas: ' || SQLERRM);
END;
/

-- PROCEDIMIENTO PARA ACTUALIZACIÓN INCREMENTAL

CREATE OR REPLACE PROCEDURE SP_ACTUALIZAR_ESTADISTICAS_INCREMENTALES(
    p_viaje_id IN NUMBER
) AS
    v_fecha_llegada DATE;
    v_terminal_id NUMBER;
    v_empresa_id NUMBER;
    v_existe NUMBER;
BEGIN
    -- Obtener datos del viaje
    SELECT TRUNC(FECHA_LLEGADA), TERMINAL_ID, EMPRESA_ID
    INTO v_fecha_llegada, v_terminal_id, v_empresa_id
    FROM VIAJES
    WHERE ID = p_viaje_id;

    -- Verificar si ya existe el registro de estadísticas
    SELECT COUNT(*)
    INTO v_existe
    FROM ESTADISTICAS_DIARIAS
    WHERE FECHA_LLEGADA = v_fecha_llegada
      AND TERMINAL_ID = v_terminal_id
      AND EMPRESA_ID = v_empresa_id;

    IF v_existe > 0 THEN
        -- Actualizar estadísticas existentes
        UPDATE ESTADISTICAS_DIARIAS SET
            TOTAL_VIAJES = (
                SELECT COUNT(*)
                FROM VIAJES v
                WHERE TRUNC(v.FECHA_LLEGADA) = v_fecha_llegada
                  AND v.TERMINAL_ID = v_terminal_id
                  AND v.EMPRESA_ID = v_empresa_id
            ),
            TOTAL_PASAJEROS = (
                SELECT SUM(v.CANTIDAD_PASAJEROS)
                FROM VIAJES v
                WHERE TRUNC(v.FECHA_LLEGADA) = v_fecha_llegada
                  AND v.TERMINAL_ID = v_terminal_id
                  AND v.EMPRESA_ID = v_empresa_id
            ),
            TIEMPO_PROMEDIO_MIN = (
                SELECT ROUND(AVG((v.FECHA_LLEGADA - v.FECHA_SALIDA) * 24 * 60), 2)
                FROM VIAJES v
                WHERE TRUNC(v.FECHA_LLEGADA) = v_fecha_llegada
                  AND v.TERMINAL_ID = v_terminal_id
                  AND v.EMPRESA_ID = v_empresa_id
            ),
            FECHA_ACTUALIZACION = CURRENT_TIMESTAMP
        WHERE FECHA_LLEGADA = v_fecha_llegada
          AND TERMINAL_ID = v_terminal_id
          AND EMPRESA_ID = v_empresa_id;
    ELSE
        -- Crear nuevo registro de estadísticas
        INSERT INTO ESTADISTICAS_DIARIAS (
            FECHA_LLEGADA,
            TERMINAL_ID,
            EMPRESA_ID,
            TOTAL_VIAJES,
            TOTAL_PASAJEROS,
            TIEMPO_PROMEDIO_MIN,
            FECHA_ACTUALIZACION
        )
        SELECT
            TRUNC(v.FECHA_LLEGADA),
            v.TERMINAL_ID,
            v.EMPRESA_ID,
            COUNT(*),
            SUM(v.CANTIDAD_PASAJEROS),
            ROUND(AVG((v.FECHA_LLEGADA - v.FECHA_SALIDA) * 24 * 60), 2),
            CURRENT_TIMESTAMP
        FROM VIAJES v
        WHERE TRUNC(v.FECHA_LLEGADA) = v_fecha_llegada
          AND v.TERMINAL_ID = v_terminal_id
          AND v.EMPRESA_ID = v_empresa_id
        GROUP BY
            TRUNC(v.FECHA_LLEGADA),
            v.TERMINAL_ID,
            v.EMPRESA_ID;
    END IF;

    COMMIT;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20002, 'Viaje no encontrado: ' || p_viaje_id);
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE_APPLICATION_ERROR(-20003, 'Error en actualización incremental: ' || SQLERRM);
END;
/

-- TRIGGERS PARA ACTUALIZACIÓN AUTOMÁTICA

CREATE OR REPLACE TRIGGER TRG_VIAJES_ESTADISTICAS
    AFTER INSERT OR UPDATE OR DELETE ON VIAJES
    FOR EACH ROW
DECLARE
    v_viaje_id NUMBER;
BEGIN
    -- Determinar el ID del viaje afectado
    IF INSERTING OR UPDATING THEN
        v_viaje_id := :NEW.ID;
    ELSE -- DELETING
        v_viaje_id := :OLD.ID;
    END IF;

    -- Actualizar estadísticas de forma asíncrona (sin bloquear la transacción principal)
    BEGIN
        SP_ACTUALIZAR_ESTADISTICAS_INCREMENTALES(v_viaje_id);
    EXCEPTION
        WHEN OTHERS THEN
            -- Log del error sin interrumpir la transacción principal
            INSERT INTO ERROR_LOG (FECHA, MENSAJE, ORIGEN)
            VALUES (SYSDATE, SQLERRM, 'TRG_VIAJES_ESTADISTICAS');
            COMMIT;
    END;
END;
/

-- VISTAS PARA CONSULTAS FRECUENTES

CREATE OR REPLACE VIEW V_ESTADISTICAS_COMPLETAS AS
SELECT
    e.FECHA_LLEGADA,
    t.DESCRIPCION AS TERMINAL,
    em.DESCRIPCION AS EMPRESA,
    e.TOTAL_VIAJES,
    e.TOTAL_PASAJEROS,
    e.TIEMPO_PROMEDIO_MIN,
    ROUND(e.TOTAL_PASAJEROS / NULLIF(e.TOTAL_VIAJES, 0), 2) AS PROMEDIO_PASAJEROS_POR_VIAJE,
    e.FECHA_ACTUALIZACION
FROM ESTADISTICAS_DIARIAS e
JOIN TERMINALES t ON e.TERMINAL_ID = t.ID
JOIN EMPRESAS em ON e.EMPRESA_ID = em.ID
ORDER BY e.FECHA_LLEGADA DESC, t.DESCRIPCION, em.DESCRIPCION;

-- TABLA DE LOG DE ERRORES (OPCIONAL)

CREATE TABLE ERROR_LOG
(
    ID      NUMBER GENERATED AS IDENTITY PRIMARY KEY,
    FECHA   DATE DEFAULT SYSDATE,
    MENSAJE VARCHAR2(4000),
    ORIGEN  VARCHAR2(100)
);

COMMENT ON TABLE ERROR_LOG IS 'Log de errores del sistema de estadísticas';


BEGIN
    DBMS_SCHEDULER.CREATE_JOB (
        job_name        => 'JOB_ESTADISTICAS_DIARIAS',
        job_type        => 'PLSQL_BLOCK',
        job_action      => 'BEGIN SP_ACTUALIZAR_ESTADISTICAS_DIARIAS(); END;',
        start_date      => SYSTIMESTAMP,
        repeat_interval => 'FREQ=DAILY; BYHOUR=1; BYMINUTE=0; BYSECOND=0',
        enabled         => TRUE,
        comments        => 'Procesamiento automático de estadísticas diarias a la 1:00 AM'
    );
END;
/

-- ejecucion para toda la tabla viaje por dias:

DECLARE
    v_fecha_min DATE;
    v_fecha_max DATE;
BEGIN
    -- Obtener el rango de fechas de tus datos
    SELECT MIN(TRUNC(FECHA_LLEGADA)), MAX(TRUNC(FECHA_LLEGADA))
    INTO v_fecha_min, v_fecha_max
    FROM VIAJES;

    -- Ejecutar el procedimiento para todo el rango
    IF v_fecha_min IS NOT NULL THEN
        SP_ACTUALIZAR_ESTADISTICAS_DIARIAS(v_fecha_min, v_fecha_max);
        DBMS_OUTPUT.PUT_LINE('Estadísticas generadas desde ' || v_fecha_min || ' hasta ' || v_fecha_max);
    ELSE
        DBMS_OUTPUT.PUT_LINE('No hay datos en la tabla VIAJES');
    END IF;
END;
/

 ----- funcion calcular duracion promedio -------








CREATE OR REPLACE FUNCTION CALCULAR_DURACION_PROMEDIO(
    p_fecha IN DATE,
    p_terminal_id IN NUMBER,
    p_empresa_id IN NUMBER
) RETURN NUMBER
AS
    v_duracion_promedio NUMBER;
BEGIN
    SELECT AVG((FECHA_LLEGADA - FECHA_SALIDA) * 24 * 60)
    INTO v_duracion_promedio
    FROM VIAJES
    WHERE TRUNC(FECHA_LLEGADA) = TRUNC(p_fecha)
      AND TERMINAL_ID = p_terminal_id
      AND EMPRESA_ID = p_empresa_id;

    RETURN ROUND(v_duracion_promedio, 2);

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN NULL;
    WHEN OTHERS THEN
        RETURN NULL;
END;
/

SELECT CALCULAR_DURACION_PROMEDIO(DATE '2024-12-31', 82749, 1) FROM DUAL; -- ejemplo de uso.

-- funcion para actualizacion diaria ------










CREATE OR REPLACE PROCEDURE ACTUALIZAR_ESTADISTICAS_DIARIAS(
    p_fecha IN DATE
) AS
    v_fecha_procesada DATE;
    v_registros_procesados NUMBER := 0;
    v_registros_insertados NUMBER := 0;
    v_registros_actualizados NUMBER := 0;
    v_savepoint_name VARCHAR2(30) := 'SP_ESTADISTICAS_' || TO_CHAR(SYSDATE, 'HHMMSS');
    v_error_msg VARCHAR2(4000);

    -- Cursor para obtener todas las combinaciones de terminal/empresa para la fecha
    CURSOR c_combinaciones IS
        SELECT DISTINCT
            v.TERMINAL_ID,
            v.EMPRESA_ID,
            COUNT(*) as total_viajes,
            SUM(v.CANTIDAD_PASAJEROS) as total_pasajeros
        FROM VIAJES v
        WHERE TRUNC(v.FECHA_LLEGADA) = v_fecha_procesada
        GROUP BY v.TERMINAL_ID, v.EMPRESA_ID;

    v_duracion_promedio NUMBER;
    v_existe_registro NUMBER;

BEGIN
    -- Validar parámetro de entrada
    IF p_fecha IS NULL THEN
        RAISE_APPLICATION_ERROR(-20100, 'El parámetro fecha es obligatorio');
    END IF;

    v_fecha_procesada := TRUNC(p_fecha);

    -- Crear savepoint para manejo de transacciones
    SAVEPOINT antes_procesamiento;

    DBMS_OUTPUT.PUT_LINE('Iniciando procesamiento de estadísticas para fecha: ' || TO_CHAR(v_fecha_procesada, 'DD/MM/YYYY'));

    -- Verificar si existen viajes para la fecha especificada
    SELECT COUNT(*)
    INTO v_registros_procesados
    FROM VIAJES
    WHERE TRUNC(FECHA_LLEGADA) = v_fecha_procesada;

    IF v_registros_procesados = 0 THEN
        DBMS_OUTPUT.PUT_LINE('No se encontraron viajes para la fecha: ' || TO_CHAR(v_fecha_procesada, 'DD/MM/YYYY'));
        RETURN;
    END IF;

    DBMS_OUTPUT.PUT_LINE('Encontrados ' || v_registros_procesados || ' viajes para procesar');

    -- Procesar cada combinación de terminal/empresa
    FOR rec IN c_combinaciones LOOP
        BEGIN
            -- Calcular duración promedio usando la función creada anteriormente
            v_duracion_promedio := CALCULAR_DURACION_PROMEDIO(
                v_fecha_procesada,
                rec.TERMINAL_ID,
                rec.EMPRESA_ID
            );

            -- Si la función retorna NULL, calcular directamente (fallback)
            IF v_duracion_promedio IS NULL THEN
                SELECT ROUND(AVG((FECHA_LLEGADA - FECHA_SALIDA) * 24 * 60), 2)
                INTO v_duracion_promedio
                FROM VIAJES
                WHERE TRUNC(FECHA_LLEGADA) = v_fecha_procesada
                  AND TERMINAL_ID = rec.TERMINAL_ID
                  AND EMPRESA_ID = rec.EMPRESA_ID
                  AND FECHA_LLEGADA >= FECHA_SALIDA;
            END IF;

            -- Verificar si ya existe un registro para esta combinación
            SELECT COUNT(*)
            INTO v_existe_registro
            FROM ESTADISTICAS_DIARIAS
            WHERE FECHA_LLEGADA = v_fecha_procesada
              AND TERMINAL_ID = rec.TERMINAL_ID
              AND EMPRESA_ID = rec.EMPRESA_ID;

            IF v_existe_registro > 0 THEN
                -- Actualizar registro existente
                UPDATE ESTADISTICAS_DIARIAS
                SET TOTAL_VIAJES = rec.total_viajes,
                    TOTAL_PASAJEROS = rec.total_pasajeros,
                    TIEMPO_PROMEDIO_MIN = NVL(v_duracion_promedio, 0),
                    FECHA_ACTUALIZACION = CURRENT_TIMESTAMP
                WHERE FECHA_LLEGADA = v_fecha_procesada
                  AND TERMINAL_ID = rec.TERMINAL_ID
                  AND EMPRESA_ID = rec.EMPRESA_ID;

                v_registros_actualizados := v_registros_actualizados + 1;

                DBMS_OUTPUT.PUT_LINE('Actualizado - Terminal: ' || rec.TERMINAL_ID ||
                                   ', Empresa: ' || rec.EMPRESA_ID ||
                                   ', Viajes: ' || rec.total_viajes ||
                                   ', Pasajeros: ' || rec.total_pasajeros ||
                                   ', Duración: ' || NVL(v_duracion_promedio, 0) || ' min');
            ELSE
                -- Insertar nuevo registro
                INSERT INTO ESTADISTICAS_DIARIAS (
                    FECHA_LLEGADA,
                    TERMINAL_ID,
                    EMPRESA_ID,
                    TOTAL_VIAJES,
                    TOTAL_PASAJEROS,
                    TIEMPO_PROMEDIO_MIN,
                    FECHA_ACTUALIZACION
                ) VALUES (
                    v_fecha_procesada,
                    rec.TERMINAL_ID,
                    rec.EMPRESA_ID,
                    rec.total_viajes,
                    rec.total_pasajeros,
                    NVL(v_duracion_promedio, 0),
                    CURRENT_TIMESTAMP
                );

                v_registros_insertados := v_registros_insertados + 1;

                DBMS_OUTPUT.PUT_LINE('Insertado - Terminal: ' || rec.TERMINAL_ID ||
                                   ', Empresa: ' || rec.EMPRESA_ID ||
                                   ', Viajes: ' || rec.total_viajes ||
                                   ', Pasajeros: ' || rec.total_pasajeros ||
                                   ', Duración: ' || NVL(v_duracion_promedio, 0) || ' min');
            END IF;

        EXCEPTION
            WHEN OTHERS THEN
                v_error_msg := 'Error procesando Terminal: ' || rec.TERMINAL_ID ||
                              ', Empresa: ' || rec.EMPRESA_ID || ' - ' || SQLERRM;

                -- Log del error específico
                INSERT INTO ERROR_LOG (FECHA, MENSAJE, ORIGEN)
                VALUES (SYSDATE, v_error_msg, 'ACTUALIZAR_ESTADISTICAS_DIARIAS');

                DBMS_OUTPUT.PUT_LINE('ERROR: ' || v_error_msg);
                -- Continuar con el siguiente registro en lugar de abortar todo
        END;
    END LOOP;

    -- Confirmar todas las operaciones
    COMMIT;

    -- Resumen final
    DBMS_OUTPUT.PUT_LINE('=== RESUMEN DEL PROCESAMIENTO ===');
    DBMS_OUTPUT.PUT_LINE('Fecha procesada: ' || TO_CHAR(v_fecha_procesada, 'DD/MM/YYYY'));
    DBMS_OUTPUT.PUT_LINE('Viajes encontrados: ' || v_registros_procesados);
    DBMS_OUTPUT.PUT_LINE('Registros insertados: ' || v_registros_insertados);
    DBMS_OUTPUT.PUT_LINE('Registros actualizados: ' || v_registros_actualizados);
    DBMS_OUTPUT.PUT_LINE('Total estadísticas procesadas: ' || (v_registros_insertados + v_registros_actualizados));
    DBMS_OUTPUT.PUT_LINE('Procesamiento completado exitosamente a las: ' || TO_CHAR(SYSDATE, 'DD/MM/YYYY HH24:MI:SS'));

EXCEPTION
    WHEN OTHERS THEN
        -- Rollback en caso de error crítico
        ROLLBACK TO antes_procesamiento;

        v_error_msg := 'Error crítico en ACTUALIZAR_ESTADISTICAS_DIARIAS: ' || SQLERRM;

        -- Log del error crítico
        INSERT INTO ERROR_LOG (FECHA, MENSAJE, ORIGEN)
        VALUES (SYSDATE, v_error_msg || ' - Fecha: ' || TO_CHAR(p_fecha, 'DD/MM/YYYY'), 'ACTUALIZAR_ESTADISTICAS_DIARIAS');
        COMMIT; -- Solo confirmar el log de error

        DBMS_OUTPUT.PUT_LINE('ERROR CRÍTICO: ' || v_error_msg);
        RAISE_APPLICATION_ERROR(-20101, v_error_msg);
END ACTUALIZAR_ESTADISTICAS_DIARIAS;
/

-- PROCEDIMIENTO AUXILIAR PARA VALIDAR INTEGRIDAD

CREATE OR REPLACE PROCEDURE VALIDAR_ESTADISTICAS_FECHA(
    p_fecha IN DATE
) AS
    v_fecha_procesada DATE;
    v_viajes_originales NUMBER;
    v_viajes_estadisticas NUMBER;
    v_pasajeros_originales NUMBER;
    v_pasajeros_estadisticas NUMBER;
    v_diferencias NUMBER := 0;
BEGIN
    v_fecha_procesada := TRUNC(p_fecha);

    -- Obtener totales de la tabla original
    SELECT
        COUNT(*),
        SUM(CANTIDAD_PASAJEROS)
    INTO v_viajes_originales, v_pasajeros_originales
    FROM VIAJES
    WHERE TRUNC(FECHA_LLEGADA) = v_fecha_procesada;

    -- Obtener totales de la tabla de estadísticas
    SELECT
        NVL(SUM(TOTAL_VIAJES), 0),
        NVL(SUM(TOTAL_PASAJEROS), 0)
    INTO v_viajes_estadisticas, v_pasajeros_estadisticas
    FROM ESTADISTICAS_DIARIAS
    WHERE FECHA_LLEGADA = v_fecha_procesada;

    DBMS_OUTPUT.PUT_LINE('=== VALIDACIÓN DE INTEGRIDAD ===');
    DBMS_OUTPUT.PUT_LINE('Fecha: ' || TO_CHAR(v_fecha_procesada, 'DD/MM/YYYY'));
    DBMS_OUTPUT.PUT_LINE('Viajes - Original: ' || v_viajes_originales || ', Estadísticas: ' || v_viajes_estadisticas);
    DBMS_OUTPUT.PUT_LINE('Pasajeros - Original: ' || v_pasajeros_originales || ', Estadísticas: ' || v_pasajeros_estadisticas);

    IF v_viajes_originales != v_viajes_estadisticas THEN
        DBMS_OUTPUT.PUT_LINE('¡ADVERTENCIA! Diferencia en total de viajes');
        v_diferencias := v_diferencias + 1;
    END IF;

    IF v_pasajeros_originales != v_pasajeros_estadisticas THEN
        DBMS_OUTPUT.PUT_LINE('¡ADVERTENCIA! Diferencia en total de pasajeros');
        v_diferencias := v_diferencias + 1;
    END IF;

    IF v_diferencias = 0 THEN
        DBMS_OUTPUT.PUT_LINE('✓ Validación exitosa - Los datos coinciden');
    ELSE
        DBMS_OUTPUT.PUT_LINE('✗ Se encontraron ' || v_diferencias || ' diferencias');
    END IF;

END VALIDAR_ESTADISTICAS_FECHA;
/

DECLARE
    v_fecha_prueba DATE := SYSDATE - 1; -- Ayer
BEGIN
    DBMS_OUTPUT.ENABLE(1000000);

    -- 1. Procesar estadísticas
    DBMS_OUTPUT.PUT_LINE('=== INICIANDO PROCESAMIENTO ===');
    ACTUALIZAR_ESTADISTICAS_DIARIAS(v_fecha_prueba);

    -- 2. Validar integridad
    DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== VALIDANDO INTEGRIDAD ===');
    VALIDAR_ESTADISTICAS_FECHA(v_fecha_prueba);

    -- 3. Mostrar resultados
    DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== RESULTADOS GENERADOS ===');
    FOR rec IN (
        SELECT
            t.DESCRIPCION AS TERMINAL,
            e.DESCRIPCION AS EMPRESA,
            ed.TOTAL_VIAJES,
            ed.TOTAL_PASAJEROS,
            ed.TIEMPO_PROMEDIO_MIN,
            TO_CHAR(ed.FECHA_ACTUALIZACION, 'DD/MM/YYYY HH24:MI:SS') AS ACTUALIZADO
        FROM ESTADISTICAS_DIARIAS ed
        JOIN TERMINALES t ON ed.TERMINAL_ID = t.ID
        JOIN EMPRESAS e ON ed.EMPRESA_ID = e.ID
        WHERE ed.FECHA_LLEGADA = TRUNC(v_fecha_prueba)
        ORDER BY t.DESCRIPCION, e.DESCRIPCION
    ) LOOP
        DBMS_OUTPUT.PUT_LINE(rec.TERMINAL || ' - ' || rec.EMPRESA ||
                           ': ' || rec.TOTAL_VIAJES || ' viajes, ' ||
                           rec.TOTAL_PASAJEROS || ' pasajeros, ' ||
                           rec.TIEMPO_PROMEDIO_MIN || ' min promedio');
    END LOOP;

END;
/
