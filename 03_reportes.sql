USE hostal_bahia;
SET lc_time_names = 'es_MX';

-- R1: Reservaciones con llegada en el mes en curso: huésped, habitación, tipo, llegada, salida y canal.
SELECT r.id AS reservacion, g.nombre AS huesped, h.numero AS habitacion, h.tipo,
       r.fecha_llegada, r.fecha_salida, r.canal
FROM Reservaciones r
INNER JOIN Huespedes g ON g.id = r.id_huesped
INNER JOIN Reservacion_Habitacion rh ON rh.id_reservacion = r.id
INNER JOIN Habitaciones h ON h.id = rh.id_habitacion
WHERE YEAR(r.fecha_llegada) = YEAR(CURDATE())
  AND MONTH(r.fecha_llegada) = MONTH(CURDATE())
ORDER BY r.fecha_llegada;

-- R2: Todas las habitaciones con el huésped que la ocupa hoy; las libres muestran "Disponible".
SELECT h.numero, h.tipo, IFNULL(o.nombre, 'Disponible') AS huesped_hoy
FROM Habitaciones h
LEFT JOIN (
  SELECT rh.id_habitacion, g.nombre
  FROM Reservacion_Habitacion rh
  INNER JOIN Reservaciones r ON r.id = rh.id_reservacion
  INNER JOIN Huespedes g ON g.id = r.id_huesped
  WHERE r.estado <> 'cancelada'
    AND r.fecha_llegada <= CURDATE()
    AND r.fecha_salida > CURDATE()
) o ON o.id_habitacion = h.id
ORDER BY h.numero;

-- R3: Por reservación: noches, día de la semana de llegada, país del huésped en mayúsculas e importe (noches x tarifa).
SELECT r.id AS reservacion,
       DATEDIFF(r.fecha_salida, r.fecha_llegada) AS noches,
       DAYNAME(r.fecha_llegada) AS dia_llegada,
       UPPER(g.pais) AS pais,
       DATEDIFF(r.fecha_llegada, CURDATE()) AS dias_desde_hoy_a_llegada,
       DATEDIFF(r.fecha_salida, r.fecha_llegada) * SUM(rh.tarifa_aplicada) AS importe
FROM Reservaciones r
INNER JOIN Huespedes g ON g.id = r.id_huesped
INNER JOIN Reservacion_Habitacion rh ON rh.id_reservacion = r.id
GROUP BY r.id, r.fecha_llegada, r.fecha_salida, g.pais
ORDER BY r.id;

-- R4: Países con más de 2 huéspedes en el año y el total de noches, de mayor a menor.
SELECT g.pais,
       COUNT(DISTINCT g.id) AS huespedes,
       SUM(DATEDIFF(r.fecha_salida, r.fecha_llegada)) AS total_noches
FROM Reservaciones r
INNER JOIN Huespedes g ON g.id = r.id_huesped
WHERE r.fecha_llegada >= CURDATE() - INTERVAL 1 YEAR
  AND r.estado <> 'cancelada'
GROUP BY g.pais
HAVING COUNT(DISTINCT g.id) > 2
ORDER BY total_noches DESC;

-- R5: Reservaciones clasificadas por estancia: Corta (1-2 noches), Media (3-6), Larga (7+), con el conteo por clase.
SELECT clase, COUNT(*) AS reservaciones
FROM (
  SELECT r.id,
         CASE
           WHEN DATEDIFF(r.fecha_salida, r.fecha_llegada) <= 2 THEN 'Corta'
           WHEN DATEDIFF(r.fecha_salida, r.fecha_llegada) <= 6 THEN 'Media'
           ELSE 'Larga'
         END AS clase
  FROM Reservaciones r
) t
GROUP BY clase
ORDER BY reservaciones DESC;

-- R6: Reservaciones por habitación en los últimos 3 meses, mostrando 0 para las que no tuvieron.
SELECT h.numero, h.tipo, COUNT(r.id) AS reservaciones
FROM Habitaciones h
LEFT JOIN Reservacion_Habitacion rh ON rh.id_habitacion = h.id
LEFT JOIN Reservaciones r ON r.id = rh.id_reservacion
       AND r.fecha_llegada >= CURDATE() - INTERVAL 3 MONTH
       AND r.fecha_llegada <= CURDATE()
GROUP BY h.id, h.numero, h.tipo
ORDER BY reservaciones DESC, h.numero;

-- R7: Reservaciones con saldo pendiente: importe menos lo pagado mayor a 0 (subconsulta correlacionada).
SELECT r.id AS reservacion, g.nombre AS huesped,
       (SELECT SUM(rh.tarifa_aplicada) FROM Reservacion_Habitacion rh WHERE rh.id_reservacion = r.id)
         * DATEDIFF(r.fecha_salida, r.fecha_llegada) AS importe,
       (SELECT IFNULL(SUM(p.monto), 0) FROM Pagos p WHERE p.id_reservacion = r.id) AS pagado,
       (SELECT SUM(rh.tarifa_aplicada) FROM Reservacion_Habitacion rh WHERE rh.id_reservacion = r.id)
         * DATEDIFF(r.fecha_salida, r.fecha_llegada)
         - (SELECT IFNULL(SUM(p.monto), 0) FROM Pagos p WHERE p.id_reservacion = r.id) AS saldo
FROM Reservaciones r
INNER JOIN Huespedes g ON g.id = r.id_huesped
WHERE r.estado <> 'cancelada'
  AND (SELECT SUM(rh.tarifa_aplicada) FROM Reservacion_Habitacion rh WHERE rh.id_reservacion = r.id)
        * DATEDIFF(r.fecha_salida, r.fecha_llegada)
      - (SELECT IFNULL(SUM(p.monto), 0) FROM Pagos p WHERE p.id_reservacion = r.id) > 0
ORDER BY saldo DESC;

-- R8: Ingreso por canal y el porcentaje que representa del ingreso total, sin contar canceladas.
SELECT x.canal,
       SUM(x.importe) AS ingreso,
       ROUND(SUM(x.importe) * 100 / SUM(SUM(x.importe)) OVER (), 2) AS porcentaje
FROM (
  SELECT r.id, r.canal,
         DATEDIFF(r.fecha_salida, r.fecha_llegada) * SUM(rh.tarifa_aplicada) AS importe
  FROM Reservaciones r
  INNER JOIN Reservacion_Habitacion rh ON rh.id_reservacion = r.id
  WHERE r.estado <> 'cancelada'
  GROUP BY r.id, r.canal, r.fecha_llegada, r.fecha_salida
) x
GROUP BY x.canal
ORDER BY ingreso DESC;
