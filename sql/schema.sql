CREATE DATABASE IF NOT EXISTS proyecto_db CHARACTER SET utf8mb4;
USE proyecto_db;

CREATE TABLE clientes (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(80) NOT NULL,
  correo VARCHAR(100) UNIQUE NOT NULL,
  telefono VARCHAR(20)
);

CREATE TABLE servicios (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(80) NOT NULL,
  precio DECIMAL(10,2) NOT NULL
);

CREATE TABLE pedidos (
  id INT AUTO_INCREMENT PRIMARY KEY,
  cliente_id INT NOT NULL,
  servicio_id INT NOT NULL,
  fecha DATE NOT NULL,
  FOREIGN KEY (cliente_id) REFERENCES clientes(id),
  FOREIGN KEY (servicio_id) REFERENCES servicios(id)
);

INSERT INTO clientes (nombre, correo, telefono) VALUES
  ('Ana Mora', 'ana@mail.com', '8888-1111'),
  ('Luis Rojas', 'luis@mail.com', '8888-2222'),
  ('Marta Solís', 'marta@mail.com', '8888-3333');

INSERT INTO servicios (nombre, precio) VALUES
  ('Hosting web', 15000.00),
  ('Soporte técnico', 25000.00),
  ('Respaldo de información', 10000.00);

INSERT INTO pedidos (cliente_id, servicio_id, fecha) VALUES
  (1, 1, '2026-03-01'),
  (2, 2, '2026-03-02'),
  (3, 3, '2026-03-05'),
  (1, 3, '2026-03-07');
