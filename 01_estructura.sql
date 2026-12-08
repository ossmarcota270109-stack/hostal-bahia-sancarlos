DROP DATABASE IF EXISTS hostal_bahia;
CREATE DATABASE hostal_bahia;
USE hostal_bahia;

CREATE TABLE Habitaciones (
  id INT AUTO_INCREMENT PRIMARY KEY,
  numero VARCHAR(10) NOT NULL UNIQUE,
  tipo VARCHAR(20) NOT NULL,
  capacidad INT NOT NULL,
  tarifa_noche DECIMAL(10,2) NOT NULL,
  vista_mar TINYINT(1) NOT NULL DEFAULT 0,
  CHECK (tipo IN ('privada','compartida','suite')),
  CHECK (capacidad > 0),
  CHECK (tarifa_noche >= 0)
);

CREATE TABLE Huespedes (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(100) NOT NULL,
  pais VARCHAR(50) NOT NULL,
  fecha_nacimiento DATE NOT NULL,
  correo VARCHAR(100) NOT NULL,
  num_documento VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE Empleados (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(100) NOT NULL,
  puesto VARCHAR(50) NOT NULL
);

CREATE TABLE Reservaciones (
  id INT AUTO_INCREMENT PRIMARY KEY,
  id_huesped INT NOT NULL,
  fecha_llegada DATE NOT NULL,
  fecha_salida DATE NOT NULL,
  num_personas INT NOT NULL,
  canal VARCHAR(20) NOT NULL,
  estado VARCHAR(20) NOT NULL,
  id_empleado_checkin INT NULL,
  CHECK (fecha_salida > fecha_llegada),
  CHECK (num_personas > 0),
  CHECK (canal IN ('Directo','Booking','Airbnb')),
  CHECK (estado IN ('confirmada','cancelada','concluida')),
  FOREIGN KEY (id_huesped) REFERENCES Huespedes(id),
  FOREIGN KEY (id_empleado_checkin) REFERENCES Empleados(id)
);

-- Tabla puente N:M (Reservaciones - Habitaciones) con atributo propio: tarifa aplicada
CREATE TABLE Reservacion_Habitacion (
  id_reservacion INT NOT NULL,
  id_habitacion INT NOT NULL,
  tarifa_aplicada DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (id_reservacion, id_habitacion),
  CHECK (tarifa_aplicada >= 0),
  FOREIGN KEY (id_reservacion) REFERENCES Reservaciones(id),
  FOREIGN KEY (id_habitacion) REFERENCES Habitaciones(id)
);

CREATE TABLE Pagos (
  id INT AUTO_INCREMENT PRIMARY KEY,
  id_reservacion INT NOT NULL,
  fecha DATE NOT NULL,
  monto DECIMAL(10,2) NOT NULL,
  metodo VARCHAR(20) NOT NULL,
  concepto VARCHAR(20) NOT NULL,
  CHECK (monto > 0),
  CHECK (metodo IN ('Efectivo','Tarjeta','Transferencia')),
  CHECK (concepto IN ('Anticipo','Saldo')),
  FOREIGN KEY (id_reservacion) REFERENCES Reservaciones(id)
);
