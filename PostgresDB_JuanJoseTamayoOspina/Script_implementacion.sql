-- =====================================================================================================================
-- SISTEMA DE GESTIÓN DE TRANSPORTE PÚBLICO TERRESTRE - MEDELLÍN
-- =====================================================================================================================
--
-- PROYECTO:    Base de Datos para Análisis de Llegadas de Transporte Público
-- AUTOR:       Juan Jose Tamayo Ospina
-- ID:          000193632
-- UNIVERSIDAD: Universidad Pontificia Bolivariana
-- FECHA:       Julio 2025
-- VERSION:     1.0
--
-- DESCRIPCIÓN:
-- Este script implementa una base de datos relacional en PostgreSQL para la gestión y análisis 
-- de información del sistema de transporte público terrestre de Medellín. El modelo permite 
-- almacenar y analizar datos de viajes, empresas, terminales y estadísticas operacionales.
--
-- FUENTE DE DATOS:
-- Datos Abiertos - Terminales de Transportes de Medellín S.A.
-- Período: Diciembre 2024 (82,748 registros de llegadas)
-- URL: https://www.datos.gov.co/Transporte/Llegada-y-Salidas-de-Veh-culos-de-la-Terminal-de-T/pfsr-mdyi
--
-- CARACTERÍSTICAS DEL MODELO:
-- - Normalización en Tercera Forma Normal (3FN)
-- - Integridad referencial garantizada
-- - Optimización para consultas analíticas
-- - Sistema de estadísticas agregadas para reportes gerenciales
-- - Triggers automáticos para mantenimiento de datos
--
-- =====================================================================================================================

-- =====================================================================================================================
-- SECCIÓN 0: CONFIGURACIÓN INICIAL - USUARIO, ESQUEMA Y PRIVILEGIOS
-- =====================================================================================================================
--
-- Esta sección configura el entorno de base de datos necesario para el proyecto, incluyendo:
-- - Creación de usuario dedicado para la aplicación
-- - Creación de esquema específico para organización de objetos
-- - Asignación de privilegios mínimos necesarios para seguridad
-- - Configuración de parámetros de conexión y sesión
--
-- NOTA: Los comandos de esta sección requieren privilegios de superusuario (postgres)
-- =====================================================================================================================

-- Crear base de datos "terminal_db"

CREATE DATABASE terminal_db;

\c terminal_db

-- Crear usuario para la aplicación de transporte público
CREATE USER terminal_usr WITH ENCRYPTED PASSWORD '**************';

-- ASIGNACIÓN DE PRIVILEGIOS MÍNIMOS NECESARIOS
-- PROPÓSITO: Garantizar seguridad mediante principio de menor privilegio
-- CARACTERÍSTICAS: Solo permisos necesarios para operación del sistema

-- Privilegios para establecer conexiones
GRANT CONNECT ON DATABASE terminal_db TO terminal_usr;

-- privilegios para crear tablas temporales
GRANT TEMPORARY ON DATABASE terminal_db TO terminal_usr;

-- Privilegios de uso en el esquema
GRANT USAGE ON SCHEMA PUBLIC TO terminal_usr;

-- privilegios para crear objetos
GRANT CREATE ON SCHEMA PUBLIC TO terminal_usr;

-- Privilegios sobre tablas existentes
GRANT SELECT, INSERT, UPDATE, DELETE, TRIGGER ON ALL TABLES IN SCHEMA PUBLIC TO terminal_usr;

-- privilegios sobre secuencias existentes
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA PUBLIC TO terminal_usr;

-- privilegios sobre funciones existentes
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA PUBLIC TO terminal_usr;

-- privilegios sobre procedimientos existentes
GRANT EXECUTE ON ALL PROCEDURES IN SCHEMA PUBLIC TO terminal_usr;

-- privilegios sobre futuras tablas y secuencias
ALTER DEFAULT PRIVILEGES IN SCHEMA PUBLIC GRANT SELECT, INSERT, UPDATE, DELETE, TRIGGER ON TABLES TO terminal_usr;

ALTER DEFAULT PRIVILEGES IN SCHEMA PUBLIC GRANT SELECT, USAGE ON SEQUENCES TO terminal_usr;

-- privilegios sobre futuras funciones y procedimientos
ALTER DEFAULT PRIVILEGES IN SCHEMA PUBLIC GRANT EXECUTE ON ROUTINES TO terminal_usr;

-- Privilegios de consulta sobre el esquema information_schema
GRANT USAGE ON SCHEMA information_schema TO terminal_usr;

-- ** Privilegios propuestos por el profesor: Juan Dario Rodas Marin, Mil Gracias **

-- ---------------------------------------------------------------------------------------------------------------------
-- VERIFICACIÓN DE CONFIGURACIÓN
-- PROPÓSITO: Comandos para verificar que la configuración se realizó correctamente
-- ---------------------------------------------------------------------------------------------------------------------

SELECT grantee, table_schema, table_name, privilege_type
FROM information_schema.table_privileges
WHERE grantee = 'terminal_usr';

-- Para validar los privilegios sobre los esquemas
SELECT 
    n.nspname AS schema_name,
    CASE WHEN has_schema_privilege('terminal_usr', n.oid, 'CREATE') THEN 'CREATE' ELSE NULL END AS create_privilege,
    CASE WHEN has_schema_privilege('terminal_usr', n.oid, 'USAGE') THEN 'USAGE' ELSE NULL END AS usage_privilege
FROM 
    pg_catalog.pg_namespace n
WHERE 
    n.nspname NOT LIKE 'pg_%'
    AND n.nspname != 'information_schema';


-- Para validar los atributos del usuario
SELECT rolname, rolsuper, rolinherit, rolcreaterole, rolcreatedb, rolcanlogin
FROM pg_roles
WHERE rolname = 'terminal_usr';

-- Para validar privilegios a nivel de base de datos
SELECT grantee, privilege_type
FROM information_schema.usage_privileges
WHERE object_type = 'DATABASE' AND object_name = 'terminal_db';

-- Para validar privilegios sobre rutinas
SELECT grantee, routine_schema, routine_name, privilege_type
FROM information_schema.routine_privileges
WHERE grantee = 'terminal_usr';

-- Para validar privilegios sobre secuencias
select grantee, object_schema, object_name, 
object_type, privilege_type 
FROM information_schema.usage_privileges
WHERE grantee = 'terminal_usr'
AND object_type = 'SEQUENCE';


-- =====================================================================================================================
-- SECCIÓN 1: CREACIÓN DE TABLAS PRINCIPALES
-- =====================================================================================================================
--
-- Las siguientes tablas conforman el modelo de datos normalizado, diseñado para eliminar 
-- redundancias y garantizar la integridad de la información. Cada tabla representa una 
-- entidad específica del dominio del transporte público.
-- =====================================================================================================================

-- ---------------------------------------------------------------------------------------------------------------------
-- TABLA: terminales
-- PROPÓSITO: Almacena la información de las terminales de transporte de Medellín (Norte y Sur)
-- RELACIONES: Relacionada con viajes y estadísticas_diarias
-- CARACTERÍSTICAS: Catálogo maestro con restricción de unicidad en descripción
-- ---------------------------------------------------------------------------------------------------------------------

CREATE TABLE terminales(
    id int PRIMARY KEY NOT NULL generated always as identity ,
    descripcion VARCHAR(50) NOT NULL UNIQUE
);

COMMENT ON TABLE terminales IS 'Catálogo de terminales de transporte público de Medellín';
COMMENT ON COLUMN terminales.id IS 'Identificador único de la terminal';
COMMENT ON COLUMN terminales.descripcion IS 'Nombre oficial de la terminal de transporte';

-- ---------------------------------------------------------------------------------------------------------------------
-- TABLA: empresas
-- PROPÓSITO: Catálogo de empresas operadoras de transporte público
-- RELACIONES: Relacionada con viajes y estadísticas_diarias
-- CARACTERÍSTICAS: Permite análisis de rendimiento por operador
-- ---------------------------------------------------------------------------------------------------------------------

CREATE TABLE empresas(
    id INT PRIMARY KEY NOT NULL generated always as identity,
    descripcion VARCHAR(50) NOT NULL UNIQUE
);

COMMENT ON TABLE empresas IS 'Catálogo de empresas operadoras de transporte público terrestre';
COMMENT ON COLUMN empresas.id IS 'Identificador único de la empresa';
COMMENT ON COLUMN empresas.descripcion IS 'Razón social o nombre comercial de la empresa';

-- ---------------------------------------------------------------------------------------------------------------------
-- TABLA: vehiculos
-- PROPÓSITO: Clasificación de tipos de vehículos utilizados en el transporte
-- RELACIONES: Relacionada con viajes
-- CARACTERÍSTICAS: Permite análisis de capacidad y eficiencia por tipo de vehículo
-- ---------------------------------------------------------------------------------------------------------------------

CREATE TABLE vehiculos(
    id INT PRIMARY KEY NOT NULL generated always as identity,
    descripcion VARCHAR(50) NOT NULL UNIQUE
);

COMMENT ON TABLE vehiculos IS 'Catálogo de tipos de vehículos utilizados en el transporte público';
COMMENT ON COLUMN vehiculos.id IS 'Identificador único del tipo de vehículo';
COMMENT ON COLUMN vehiculos.descripcion IS 'Clasificación del vehículo según su capacidad y características';

-- ---------------------------------------------------------------------------------------------------------------------
-- TABLA: subregiones
-- PROPÓSITO: División geográfica administrativa de Antioquia y otros departamentos
-- RELACIONES: Relacionada con ciudades
-- CARACTERÍSTICAS: Permite análisis geográfico regionalizado
-- ---------------------------------------------------------------------------------------------------------------------

CREATE TABLE subregiones(
    id INT PRIMARY KEY NOT NULL generated always as identity,
    descripcion VARCHAR(50) NOT NULL UNIQUE
);

COMMENT ON TABLE subregiones IS 'División geográfica administrativa por subregiones de Antioquia';
COMMENT ON COLUMN subregiones.id IS 'Identificador único de la subregión';
COMMENT ON COLUMN subregiones.descripcion IS 'Nombre oficial de la subregión geográfica';

-- ---------------------------------------------------------------------------------------------------------------------
-- TABLA: ciudades
-- PROPÓSITO: Catálogo de ciudades y municipios de origen de los viajes
-- RELACIONES: Pertenece a una subregión, relacionada con viajes
-- CARACTERÍSTICAS: Clave compuesta para evitar duplicados por subregión
-- ---------------------------------------------------------------------------------------------------------------------

CREATE TABLE ciudades(
    id INT PRIMARY KEY NOT NULL generated always as identity,
    subregion_id INT NOT NULL CONSTRAINT ciudad_subregion_fk REFERENCES subregiones,
    descripcion VARCHAR(50) NOT NULL,
    UNIQUE (subregion_id,descripcion)
);

COMMENT ON TABLE ciudades IS 'Catálogo de ciudades y municipios de origen de los viajes hacia Medellín';
COMMENT ON COLUMN ciudades.id IS 'Identificador único de la ciudad';
COMMENT ON COLUMN ciudades.subregion_id IS 'Referencia a la subregión geográfica de pertenencia';
COMMENT ON COLUMN ciudades.descripcion IS 'Nombre oficial de la ciudad o municipio';

-- ---------------------------------------------------------------------------------------------------------------------
-- TABLA: viajes
-- PROPÓSITO: Tabla principal que registra cada viaje individual hacia Medellín
-- RELACIONES: Centro del modelo, relaciona todas las entidades
-- CARACTERÍSTICAS: Contiene la información transaccional principal del sistema
-- ---------------------------------------------------------------------------------------------------------------------

CREATE TABLE viajes(
    id INT PRIMARY KEY NOT NULL GENERATED ALWAYS AS IDENTITY,
    terminal_id INT NOT NULL CONSTRAINT viaje_terminal_fk REFERENCES terminales,
    empresa_id INT NOT NULL CONSTRAINT viaje_empresa_fk REFERENCES empresas,
    fecha_salida TIMESTAMP NOT NULL,
    fecha_llegada TIMESTAMP NOT NULL ,
    cantidad_pasajeros INT NOT NULL,
    ciudad_id INT NOT NULL CONSTRAINT viaje_ciudad_fk REFERENCES ciudades,
    vehiculo_id INT NOT NULL CONSTRAINT viajes_vehiculo_fk REFERENCES vehiculos,
    CONSTRAINT UNIQUE (terminal_id,empresa_id,ciudad_id,vehiculo_id, fecha_salida)
);

COMMENT ON TABLE viajes IS 'Registro principal de todos los viajes de llegada a Medellín durante diciembre 2024';
COMMENT ON COLUMN viajes.id IS 'Identificador único del registro de viaje';
COMMENT ON COLUMN viajes.terminal_id IS 'Terminal de Medellín donde arribó el vehículo';
COMMENT ON COLUMN viajes.empresa_id IS 'Empresa responsable de la operación del viaje';
COMMENT ON COLUMN viajes.fecha_salida IS 'Timestamp de salida desde la ciudad de origen';
COMMENT ON COLUMN viajes.fecha_llegada IS 'Timestamp de llegada a la terminal de Medellín';
COMMENT ON COLUMN viajes.cantidad_pasajeros IS 'Número de pasajeros transportados en el viaje';
COMMENT ON COLUMN viajes.ciudad_id IS 'Ciudad o municipio de origen del viaje';
COMMENT ON COLUMN viajes.vehiculo_id IS 'Tipo de vehículo utilizado para el transporte';

-- =====================================================================================================================
-- SECCIÓN 2: TABLA DE ESTADÍSTICAS AGREGADAS
-- =====================================================================================================================
--
-- Esta tabla implementa un patrón de desnormalización controlada para optimizar consultas 
-- gerenciales y reportes. Almacena estadísticas pre-calculadas que se actualizan 
-- automáticamente mediante triggers.
-- =====================================================================================================================

-- ---------------------------------------------------------------------------------------------------------------------
-- TABLA: estadisticas_diarias
-- PROPÓSITO: Almacena estadísticas agregadas por día, terminal y empresa para reportes gerenciales
-- RELACIONES: Agregación de datos de la tabla viajes
-- CARACTERÍSTICAS: Clave compuesta única, actualización automática via triggers
-- ---------------------------------------------------------------------------------------------------------------------

CREATE TABLE estadisticas_diarias (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY NOT NULL,
    fecha_llegada DATE NOT NULL,
    terminal_id INTEGER NOT NULL REFERENCES terminales(id),
    empresa_id INTEGER NOT NULL REFERENCES empresas(id),
    total_viajes INTEGER NOT NULL,
    total_pasajeros INTEGER NOT NULL,
    tiempo_promedio_min NUMERIC(8,2) NOT NULL,
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT uk_estadisticas_diarias UNIQUE (fecha_llegada, terminal_id, empresa_id)
);

COMMENT ON TABLE estadisticas_diarias IS 'Estadísticas diarias agregadas por terminal y empresa para análisis gerencial';
COMMENT ON COLUMN estadisticas_diarias.id IS 'Identificador único del registro estadístico';
COMMENT ON COLUMN estadisticas_diarias.fecha_llegada IS 'Fecha del día para el cual se calculan las estadísticas';
COMMENT ON COLUMN estadisticas_diarias.terminal_id IS 'Terminal de Medellín de referencia para las estadísticas';
COMMENT ON COLUMN estadisticas_diarias.empresa_id IS 'Empresa operadora de referencia para las estadísticas';
COMMENT ON COLUMN estadisticas_diarias.total_viajes IS 'Número total de viajes realizados en la fecha por terminal/empresa';
COMMENT ON COLUMN estadisticas_diarias.total_pasajeros IS 'Suma total de pasajeros transportados en la fecha';
COMMENT ON COLUMN estadisticas_diarias.tiempo_promedio_min IS 'Duración promedio de viajes en minutos';
COMMENT ON COLUMN estadisticas_diarias.fecha_actualizacion IS 'Timestamp de la última actualización de estas estadísticas';

-- =====================================================================================================================
-- SECCIÓN 3: TABLAS TEMPORALES PARA IMPORTACIÓN DE DATOS
-- =====================================================================================================================
--
-- Las siguientes tablas son estructuras temporales utilizadas para facilitar la importación 
-- y transformación de datos desde el archivo CSV original. Permiten manejar formatos de 
-- fecha texto y realizar conversiones controladas.
-- =====================================================================================================================

-- ---------------------------------------------------------------------------------------------------------------------
-- TABLA TEMPORAL: tmp
-- PROPÓSITO: Recepción inicial de datos CSV sin transformaciones
-- CARACTERÍSTICAS: Estructura que replica exactamente el formato del archivo CSV
-- ---------------------------------------------------------------------------------------------------------------------

CREATE TABLE tmp(
  nombre_terminal varchar,
  nombre_empresa varchar,
  fecha_salida varchar,
  fecha_llegada varchar,
  cantidad_pasajeros int,
  subregion varchar,
  nombre_ciudad_origen varchar,
  clase_vehiculo varchar
);

-- ---------------------------------------------------------------------------------------------------------------------
-- TABLA TEMPORAL: tmp2
-- PROPÓSITO: Datos transformados con tipos de dato correctos antes de inserción final
-- CARACTERÍSTICAS: Conversión de fechas de texto a TIMESTAMP
-- ---------------------------------------------------------------------------------------------------------------------

CREATE TABLE tmp2(
  nombre_terminal varchar,
  nombre_empresa varchar,
  fecha_salida timestamp,
  fecha_llegada timestamp,
  cantidad_pasajeros int,
  subregion varchar,
  nombre_ciudad_origen varchar,
  clase_vehiculo varchar
);

-- Transformación de datos: Conversión de fechas de texto a TIMESTAMP
INSERT INTO tmp2 (nombre_terminal, nombre_empresa, fecha_salida, fecha_llegada, cantidad_pasajeros, subregion, nombre_ciudad_origen, clase_vehiculo)
SELECT tmp.nombre_terminal,tmp.nombre_empresa, to_timestamp(tmp.fecha_salida, 'DD/MM/YYYY HH24:MI'),to_timestamp(tmp.fecha_llegada, 'DD/MM/YYYY HH24:MI'), tmp.cantidad_pasajeros,tmp.subregion,tmp.nombre_ciudad_origen,tmp.clase_vehiculo
FROM tmp;

-- Limpieza de tablas temporales
DROP TABLE tmp;
DROP TABLE tmp2;

-- =====================================================================================================================
-- SECCIÓN 4: CARGA DE DATOS MAESTROS
-- =====================================================================================================================
--
-- Esta sección pobla las tablas de catálogos (terminales, empresas, subregiones, etc.) 
-- extrayendo valores únicos de los datos temporales. Utiliza ON CONFLICT para evitar 
-- duplicados en ejecuciones múltiples.
-- =====================================================================================================================

-- Carga de terminales únicos

INSERT INTO terminales(descripcion)
SELECT DISTINCT tmp2.nombre_terminal
FROM tmp2
ON CONFLICT (descripcion) DO NOTHING;

-- Carga de empresas únicas

INSERT INTO empresas(descripcion)
SELECT DISTINCT tmp2.nombre_empresa
FROM tmp2
ON CONFLICT (descripcion) DO NOTHING;

-- Carga de subregiones únicas

INSERT INTO subregiones(descripcion)
SELECT DISTINCT tmp2.subregion
FROM tmp2
ON CONFLICT (descripcion) DO NOTHING;

-- Carga de tipos de vehículos únicos

INSERT INTO vehiculos(descripcion)
SELECT DISTINCT tmp2.clase_vehiculo
FROM tmp2
ON CONFLICT (descripcion) DO NOTHING;

-- Carga de ciudades con su relación a subregiones

INSERT INTO ciudades(subregion_id, descripcion)
SELECT s.id,dt.nombre_ciudad_origen
FROM tmp2 dt
JOIN subregiones s ON s.descripcion = dt.subregion
ON CONFLICT (subregion_id, descripcion) DO NOTHING ;

-- =====================================================================================================================
-- SECCIÓN 5: CARGA DE DATOS TRANSACCIONALES
-- =====================================================================================================================
--
-- Inserción de los registros de viajes principales, relacionando todas las entidades 
-- mediante JOINs con las tablas de catálogos previamente pobladas.
-- =====================================================================================================================

INSERT INTO viajes (
    terminal_id,
    empresa_id,
    fecha_salida,
    fecha_llegada,
    cantidad_pasajeros,
    ciudad_id,
    vehiculo_id
)
SELECT
    t.id AS terminal_id,
    e.id AS empresa_id,
    dt.fecha_salida,
    dt.fecha_llegada,
    dt.cantidad_pasajeros,
    c.id AS ciudad_id,
    v.id AS vehiculo_id
FROM tmp2 dt
JOIN terminales t ON dt.nombre_terminal = t.descripcion
JOIN empresas e ON dt.nombre_empresa = e.descripcion
JOIN ciudades c ON dt.nombre_ciudad_origen = c.descripcion
JOIN vehiculos v ON dt.clase_vehiculo = v.descripcion;

SELECT * FROM terminales;
SELECT * FROM empresas;
SELECT * FROM subregiones;
SELECT * FROM vehiculos;
SELECT * FROM ciudades;
SELECT * FROM viajes;

-- =====================================================================================================================
-- SECCIÓN 6: FUNCIONES Y PROCEDIMIENTOS ALMACENADOS
-- =====================================================================================================================
--
-- Esta sección define la lógica de negocio del sistema mediante funciones y procedimientos 
-- que automatizan el cálculo de estadísticas y el mantenimiento de datos agregados.
-- =====================================================================================================================

-- ---------------------------------------------------------------------------------------------------------------------
-- FUNCIÓN: calcular_duracion_promedio
-- PROPÓSITO: Calcula la duración promedio de viajes para una fecha, terminal y empresa específica
-- PARÁMETROS: p_fecha (fecha), p_terminal_id (terminal), p_empresa_id (empresa)
-- RETORNA: Duración promedio en minutos como NUMERIC(8,2)
-- CARACTERÍSTICAS: Maneja casos NULL y convierte diferencia de timestamps a minutos
-- ---------------------------------------------------------------------------------------------------------------------


CREATE OR REPLACE FUNCTION calcular_duracion_promedio(
    p_fecha DATE,
    p_terminal_id INTEGER,
    p_empresa_id INTEGER
) RETURNS NUMERIC(8,2) AS $$
DECLARE
    promedio NUMERIC(8,2);
BEGIN

    -- Calcula el promedio de duración en minutos para los parámetros dados

    SELECT AVG(EXTRACT(EPOCH FROM (fecha_llegada - fecha_salida)) / 60.0)
    INTO promedio
    FROM viajes
    WHERE DATE(fecha_llegada) = p_fecha
      AND terminal_id = p_terminal_id
      AND empresa_id = p_empresa_id
      AND fecha_salida IS NOT NULL
      AND fecha_llegada IS NOT NULL;

    -- Retorna 0 si no hay datos disponibles

    IF promedio IS NULL THEN
        RETURN 0.00;
    END IF;

    RETURN promedio;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION calcular_duracion_promedio IS 'Calcula la duración promedio de viajes en minutos para una combinación específica de fecha, terminal y empresa';

SELECT calcular_duracion_promedio('2024-12-20', 1, 3); -- Ejemplo caso de uso

-- ---------------------------------------------------------------------------------------------------------------------
-- PROCEDIMIENTO: actualizar_estadisticas_diarias
-- PROPÓSITO: Actualiza o inserta estadísticas agregadas para una fecha específica
-- PARÁMETROS: p_fecha (fecha a procesar)
-- CARACTERÍSTICAS: Utiliza UPSERT para manejar actualizaciones e inserciones
-- ---------------------------------------------------------------------------------------------------------------------

-- actualizar tabla estadisticas diarias
CREATE OR REPLACE PROCEDURE actualizar_estadisticas_diarias(p_fecha DATE)
LANGUAGE plpgsql
AS $$
DECLARE
    r RECORD;
    duracion NUMERIC(8,2);
BEGIN

    -- Itera sobre todas las combinaciones terminal-empresa para la fecha dada
    
    FOR r IN
        SELECT terminal_id, empresa_id,
               COUNT(*) AS total_viajes,
               SUM(cantidad_pasajeros) AS total_pasajeros
        FROM viajes
        WHERE DATE(fecha_llegada) = p_fecha
        GROUP BY terminal_id, empresa_id
    LOOP

        -- Calcula la duración promedio para esta combinación

        duracion := calcular_duracion_promedio(p_fecha, r.terminal_id, r.empresa_id);

        -- Inserta o actualiza el registro estadístico (UPSERT)

        INSERT INTO estadisticas_diarias (
            fecha_llegada,
            terminal_id,
            empresa_id,
            total_viajes,
            total_pasajeros,
            tiempo_promedio_min,
            fecha_actualizacion
        )
        VALUES (
            p_fecha,
            r.terminal_id,
            r.empresa_id,
            r.total_viajes,
            r.total_pasajeros,
            duracion,
            CURRENT_TIMESTAMP
        )
        ON CONFLICT (fecha_llegada, terminal_id, empresa_id)
        DO UPDATE SET
            total_viajes = EXCLUDED.total_viajes,
            total_pasajeros = EXCLUDED.total_pasajeros,
            tiempo_promedio_min = EXCLUDED.tiempo_promedio_min,
            fecha_actualizacion = CURRENT_TIMESTAMP;
    END LOOP;
END;
$$;

COMMENT ON PROCEDURE actualizar_estadisticas_diarias IS 'Actualiza las estadísticas diarias agregadas para una fecha específica, calculando totales por terminal y empresa';

-- =====================================================================================================================
-- SECCIÓN 7: TRIGGERS AUTOMÁTICOS
-- =====================================================================================================================
--
-- Sistema de triggers que garantiza la consistencia automática de las estadísticas 
-- agregadas cuando se modifican los datos transaccionales en la tabla viajes.
-- =====================================================================================================================

-- ---------------------------------------------------------------------------------------------------------------------
-- FUNCIÓN TRIGGER: trg_actualizar_estadisticas
-- PROPÓSITO: Función disparada automáticamente al modificar la tabla viajes
-- CARACTERÍSTICAS: Actualiza estadísticas para la fecha del registro modificado
-- ---------------------------------------------------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION trg_actualizar_estadisticas()
RETURNS TRIGGER AS $$
BEGIN

    -- Actualiza estadísticas para la fecha de llegada del registro modificado
    
    CALL actualizar_estadisticas_diarias(DATE(NEW.fecha_llegada));
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION trg_actualizar_estadisticas IS 'Función trigger que mantiene actualizadas las estadísticas diarias automáticamente';

-- Creación del trigger sobre la tabla viajes

CREATE TRIGGER actualizar_estadisticas_trigger
AFTER INSERT OR DELETE OR UPDATE ON viajes
FOR EACH ROW
EXECUTE FUNCTION trg_actualizar_estadisticas();

COMMENT ON TRIGGER actualizar_estadisticas_trigger ON viajes IS 'Trigger que actualiza automáticamente las estadísticas diarias cuando se modifican los datos de viajes';

-- =====================================================================================================================
-- SECCIÓN 8: PROCEDIMIENTOS DE INICIALIZACIÓN
-- =====================================================================================================================
--
-- Procedimientos para poblado inicial y mantenimiento masivo de las tablas de estadísticas.
-- =====================================================================================================================

-- ---------------------------------------------------------------------------------------------------------------------
-- PROCEDIMIENTO: poblar_estadisticas_diarias
-- PROPÓSITO: Pobla inicialmente la tabla estadisticas_diarias con todos los datos existentes
-- CARACTERÍSTICAS: Procesa todas las fechas únicas presentes en la tabla viajes
-- ---------------------------------------------------------------------------------------------------------------------

CREATE OR REPLACE PROCEDURE poblar_estadisticas_diarias()
LANGUAGE plpgsql
AS $$
DECLARE
    r RECORD;
BEGIN

    -- Itera sobre todas las fechas únicas de llegada en la tabla viajes

    FOR r IN
        SELECT DISTINCT DATE(fecha_llegada) AS fecha
        FROM viajes
    LOOP

        -- Actualiza estadísticas para cada fecha encontrada

        CALL actualizar_estadisticas_diarias(r.fecha);
    END LOOP;
END;
$$;

COMMENT ON PROCEDURE poblar_estadisticas_diarias IS 'Pobla inicialmente la tabla de estadísticas diarias procesando todas las fechas existentes en viajes';

-- Ejecución del poblado inicial de estadísticas

CALL poblar_estadisticas_diarias();

-- =====================================================================================================================
-- FIN DEL SCRIPT DE IMPLEMENTACIÓN
-- =====================================================================================================================
--
-- El sistema está completamente implementado y listo para uso. Las estadísticas se mantendrán 
-- actualizadas automáticamente mediante los triggers configurados. Para consultas y análisis 
-- adicionales, se recomienda crear vistas e índices específicos según las necesidades de reporting.
-- =====================================================================================================================