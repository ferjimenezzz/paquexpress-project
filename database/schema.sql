-- Eliminar y recrear la base de datos
DROP DATABASE IF EXISTS paquexpress_db;
CREATE DATABASE paquexpress_db;
USE paquexpress_db;

-- Tabla de usuarios/agentes
CREATE TABLE usuarios (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Tabla de paquetes
CREATE TABLE paquetes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    id_unico VARCHAR(50) UNIQUE NOT NULL,
    direccion TEXT NOT NULL,
    estado ENUM('pendiente', 'en_camino', 'entregado') DEFAULT 'pendiente',
    agente_id INT,
    latitud DECIMAL(10, 8),
    longitud DECIMAL(11, 8),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (agente_id) REFERENCES usuarios(id)
);

-- Tabla de entregas
CREATE TABLE entregas (
    id INT AUTO_INCREMENT PRIMARY KEY,
    paquete_id INT,
    agente_id INT,
    foto_evidencia LONGBLOB,
    latitud DECIMAL(10, 8) NOT NULL,
    longitud DECIMAL(11, 8) NOT NULL,
    fecha_entrega TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (paquete_id) REFERENCES paquetes(id),
    FOREIGN KEY (agente_id) REFERENCES usuarios(id)
);

-- Insertar datos de prueba con CONTRASEÑAS EN MD5
-- Contraseña: 123456 -> MD5: e10adc3949ba59abbe56e057f20f883e
INSERT INTO usuarios (nombre, email, password) VALUES 
('Juan Pérez', 'juan@paquexpress.com', 'e10adc3949ba59abbe56e057f20f883e'),
('María García', 'maria@paquexpress.com', 'e10adc3949ba59abbe56e057f20f883e');

-- Insertar paquetes de prueba
INSERT INTO paquetes (id_unico, direccion, estado, agente_id, latitud, longitud) VALUES 
('PKG001', 'Av. Reforma 123, Ciudad de México', 'pendiente', 1, 19.432608, -99.133209),
('PKG002', 'Calle Morelos 456, Guadalajara', 'pendiente', 1, 20.673590, -103.344120),
('PKG003', 'Blvd. Díaz Ordaz 789, Monterrey', 'pendiente', 2, 25.686613, -100.316116),
('PKG004', 'Paseo de la Reforma 500, CDMX', 'pendiente', 1, 19.434167, -99.140278);