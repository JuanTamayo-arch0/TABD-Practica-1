-- "Mostrar las 10 ciudades que más pasajeros enviaron a Medellín en diciembre, con su posición en el ranking y el porcentaje que representa del total"

WITH viajes_a_medellin AS (
    SELECT
        v.ciudad_id,
        c.descripcion AS ciudad_origen,
        s.descripcion AS subregion,
        SUM(v.cantidad_pasajeros) AS total_pasajeros
    FROM viajes v
    JOIN ciudades c ON v.ciudad_id = c.id
    JOIN subregiones s ON c.subregion_id = s.id
    WHERE EXTRACT(MONTH FROM v.fecha_salida) = 12
    GROUP BY v.ciudad_id, c.descripcion, s.descripcion
),
ranking_ciudades AS (
    SELECT
        ciudad_origen,
        subregion,
        total_pasajeros,
        ROW_NUMBER() OVER (ORDER BY total_pasajeros DESC) AS posicion,
        ROUND(100.0 * total_pasajeros / SUM(total_pasajeros) OVER (), 2) AS porcentaje_total
    FROM viajes_a_medellin
)
SELECT
    posicion,
    ciudad_origen,
    subregion,
    total_pasajeros,
    porcentaje_total
FROM ranking_ciudades
WHERE ROWNUM <= 10
ORDER BY posicion;

-- "Comparar cuántos pasajeros llegaron cada día a cada terminal, mostrando la diferencia con el día anterior"

WITH pasajeros_dia AS (
    SELECT
        v.fecha_llegada AS fecha,
        t.descripcion AS terminal,
        SUM(v.cantidad_pasajeros) AS pasajeros
    FROM viajes v
    JOIN terminales t ON v.terminal_id = t.id
    GROUP BY v.fecha_llegada, t.descripcion
),
con_diferencias AS (
    SELECT
        fecha,
        terminal,
        pasajeros,
        LAG(pasajeros) OVER (PARTITION BY terminal ORDER BY fecha) AS pasajeros_dia_anterior,
        pasajeros - LAG(pasajeros) OVER (PARTITION BY terminal ORDER BY fecha) AS diferencia
    FROM pasajeros_dia
)
SELECT
    fecha,
    terminal,
    pasajeros,
    pasajeros_dia_anterior,
    diferencia
FROM con_diferencias
ORDER BY terminal, fecha;
