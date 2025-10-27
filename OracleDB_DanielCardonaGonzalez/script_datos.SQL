INSERT INTO subregiones (descripcion)
SELECT DISTINCT subregion
FROM temp_viajes
WHERE subregion IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM subregiones s WHERE s.descripcion = temp_viajes.subregion
);
select * from subregiones;


INSERT INTO terminales (descripcion)
SELECT DISTINCT nombre_terminal
FROM temp_viajes
WHERE nombre_terminal IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM terminales t WHERE t.descripcion = temp_viajes.nombre_terminal
);
select * from TERMINALES;

INSERT INTO empresas (descripcion)
SELECT DISTINCT nombre_empresa
FROM temp_viajes
WHERE nombre_empresa IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM empresas e WHERE e.descripcion = temp_viajes.nombre_empresa
);
select * from EMPRESAS;

INSERT INTO vehiculos (descripcion)
SELECT DISTINCT clase_vehiculo
FROM temp_viajes
WHERE clase_vehiculo IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM vehiculos v WHERE v.descripcion = temp_viajes.clase_vehiculo
);
select * from vehiculos;

INSERT INTO ciudades (DESCRIPCION, subregion_id)
SELECT DISTINCT t.nombre_ciudad_origen,
       (SELECT s.id FROM subregiones s WHERE s.descripcion = t.subregion)
FROM temp_viajes t
WHERE NOT EXISTS (
  SELECT 1 FROM ciudades c
  WHERE c.descripcion = t.nombre_ciudad_origen
    AND c.subregion_id = (SELECT s.id FROM subregiones s WHERE s.descripcion = t.subregion)
);
select * from CIUDADES;

INSERT INTO viajes (
  terminal_id,
  empresa_id,
  ciudad_id,
  vehiculo_id,
  fecha_salida,
  fecha_llegada,
  cantidad_pasajeros
)
SELECT
  (SELECT t.id FROM terminales t WHERE t.descripcion = tv.nombre_terminal),
  (SELECT e.id FROM empresas e WHERE e.descripcion = tv.nombre_empresa),
  (SELECT c.id FROM ciudades c
     JOIN subregiones s ON c.subregion_id = s.id
     WHERE c.descripcion = tv.nombre_ciudad_origen AND s.descripcion = tv.subregion),
  (SELECT v.id FROM vehiculos v WHERE v.descripcion = tv.clase_vehiculo),
  TO_DATE(tv.fecha_salida, 'DD/MM/YYYY HH24:MI'),
  TO_DATE(tv.fecha_llegada, 'DD/MM/YYYY HH24:MI'),
  tv.cantidad_pasajeros
FROM temp_viajes tv;
select * from VIAJES;

drop table temp_viajes;
