DROP DATABASE IF EXISTS tiendita;
CREATE DATABASE tiendita
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE tiendita;

SET NAMES utf8mb4;

-- ------------------------------------------------------------------------------
-- 1. TABLAS DEL ESQUEMA
-- ------------------------------------------------------------------------------

CREATE TABLE proveedores (
    IdProveedor INT PRIMARY KEY AUTO_INCREMENT,
    nombre VARCHAR(100) NOT NULL,
    rfc VARCHAR(20),
    telefono VARCHAR(20),
    estatus VARCHAR(20) DEFAULT 'Activo',
    contacto VARCHAR(100),
    Correo VARCHAR(100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE categorias (
    IdCategoria INT PRIMARY KEY AUTO_INCREMENT,
    Descripcion VARCHAR(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE empleados (
    IdEmpleado INT PRIMARY KEY AUTO_INCREMENT,
    Nombre VARCHAR(100) NOT NULL,
    RFC VARCHAR(20),
    Sueldo DECIMAL(10,2),
    Telefono VARCHAR(20),
    Calle VARCHAR(100),
    No_ext VARCHAR(10),
    No_int VARCHAR(10),
    Colonia VARCHAR(100),
    Localidad VARCHAR(100),
    CP VARCHAR(10),
    Estado VARCHAR(50),
    Fecha_ing DATE,
    Fecha_egr DATE,
    NSS VARCHAR(20),
    Correo VARCHAR(100),
    Turno VARCHAR(50)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE Productos (
    IdProducto INT PRIMARY KEY AUTO_INCREMENT,
    Nombre VARCHAR(100) NOT NULL,
    Costo DECIMAL(10,2) NOT NULL,
    Precio DECIMAL(10,2) NOT NULL,
    Inventario INT NOT NULL DEFAULT 0,
    ProveedorId INT,
    CategoriaId INT,
    Estatus ENUM('Activo', 'Inactivo') DEFAULT 'Activo',
    FOREIGN KEY (ProveedorId) REFERENCES proveedores(IdProveedor),
    FOREIGN KEY (CategoriaId) REFERENCES categorias(IdCategoria),
    INDEX idx_productos_nombre (Nombre),
    INDEX idx_productos_estatus_inv (Estatus, Inventario)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE Ventas (
    IdVentas INT PRIMARY KEY AUTO_INCREMENT,
    Nota VARCHAR(100) NOT NULL,
    Fecha DATE NOT NULL,
    ProductoId INT NOT NULL,
    Cantidad INT NOT NULL,
    Subtotal DECIMAL(10,2) NOT NULL,
    Estatus ENUM('Activo', 'Inactivo') DEFAULT 'Activo',
    FOREIGN KEY (ProductoId) REFERENCES Productos(IdProducto),
    INDEX idx_ventas_fecha_estatus (Fecha, Estatus),
    INDEX idx_ventas_nota (Nota)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE Compras (
    IdCompra INT PRIMARY KEY AUTO_INCREMENT,
    Nota VARCHAR(100) NOT NULL,
    Fecha DATE NOT NULL,
    ProductoId INT NOT NULL,
    Cantidad INT NOT NULL,
    Costo DECIMAL(10,2) NOT NULL,
    Subtotal DECIMAL(10,2) NOT NULL,
    Estatus ENUM('Activo', 'Inactivo') DEFAULT 'Activo',
    FOREIGN KEY (ProductoId) REFERENCES Productos(IdProducto),
    INDEX idx_compras_fecha_estatus (Fecha, Estatus)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE usuarios (
    IdUsuario INT PRIMARY KEY AUTO_INCREMENT,
    EmpleadoId INT NOT NULL,
    Username VARCHAR(50) NOT NULL UNIQUE,
    PasswordHash VARCHAR(255) NOT NULL,
    Rol ENUM('Administrador', 'Ayudante') NOT NULL DEFAULT 'Ayudante',
    Estatus ENUM('Activo', 'Inactivo') DEFAULT 'Activo',
    FOREIGN KEY (EmpleadoId) REFERENCES empleados(IdEmpleado) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE devoluciones (
    IdDevolucion INT PRIMARY KEY AUTO_INCREMENT,
    VentaId INT NOT NULL,
    Nota VARCHAR(100) NOT NULL,
    ProductoId INT NOT NULL,
    Cantidad INT NOT NULL,
    MontoReembolso DECIMAL(10,2) NOT NULL,
    Motivo VARCHAR(255) NOT NULL,
    UsuarioId INT NOT NULL,
    FechaHora DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (VentaId) REFERENCES Ventas(IdVentas),
    FOREIGN KEY (ProductoId) REFERENCES Productos(IdProducto),
    FOREIGN KEY (UsuarioId) REFERENCES usuarios(IdUsuario),
    INDEX idx_devoluciones_nota (Nota),
    INDEX idx_devoluciones_fecha (FechaHora)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 2. FUNCIONES ALMACENADAS
-- ------------------------------------------------------------------------------
DELIMITER $$

CREATE FUNCTION fn_utilidad_unitaria(p_precio DECIMAL(10,2), p_costo DECIMAL(10,2))
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
    IF p_precio < p_costo THEN
        RETURN 0.00;
    END IF;
    RETURN ROUND(p_precio - p_costo, 2);
END$$

CREATE FUNCTION fn_margen_porcentaje(p_precio DECIMAL(10,2), p_costo DECIMAL(10,2))
RETURNS DECIMAL(6,2)
DETERMINISTIC
BEGIN
    IF p_precio <= 0 OR p_precio < p_costo THEN
        RETURN 0.00;
    END IF;
    RETURN ROUND(((p_precio - p_costo) / p_precio) * 100, 2);
END$$

-- ------------------------------------------------------------------------------
-- 3. TRIGGERS DE INTEGRIDAD, STOCK AUTOMÁTICO Y CONTROL ANTI-PÉRDIDA
-- ------------------------------------------------------------------------------

-- 3.1 Productos: impide costos/inventarios negativos y prohíbe Precio < Costo
CREATE TRIGGER trg_productos_before_insert
BEFORE INSERT ON Productos
FOR EACH ROW
BEGIN
    IF NEW.Costo < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El costo del producto no puede ser negativo.';
    END IF;
    IF NEW.Precio <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio de venta debe ser mayor a cero.';
    END IF;
    IF NEW.Precio < NEW.Costo THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Regla anti-pérdida: el precio de venta no puede ser menor al costo.';
    END IF;
    IF NEW.Inventario < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El inventario no puede ser negativo.';
    END IF;
END$$

CREATE TRIGGER trg_productos_before_update
BEFORE UPDATE ON Productos
FOR EACH ROW
BEGIN
    IF NEW.Costo < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El costo del producto no puede ser negativo.';
    END IF;
    IF NEW.Precio <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio de venta debe ser mayor a cero.';
    END IF;
    IF NEW.Precio < NEW.Costo THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Regla anti-pérdida: el precio de venta no puede ser menor al costo.';
    END IF;
    IF NEW.Inventario < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El inventario no puede quedar negativo.';
    END IF;
END$$

-- 3.2 Ventas: valida stock/estatus/margen, calcula Subtotal oficial y descuenta inventario
CREATE TRIGGER trg_ventas_before_insert
BEFORE INSERT ON Ventas
FOR EACH ROW
BEGIN
    DECLARE v_precio DECIMAL(10,2);
    DECLARE v_costo  DECIMAL(10,2);
    DECLARE v_stock  INT;
    DECLARE v_status VARCHAR(20);

    IF NEW.Cantidad <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad vendida debe ser mayor a cero.';
    END IF;

    SELECT Precio, Costo, Inventario, Estatus
      INTO v_precio, v_costo, v_stock, v_status
      FROM Productos
     WHERE IdProducto = NEW.ProductoId;

    IF v_status <> 'Activo' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se puede vender un producto inactivo.';
    END IF;
    IF v_stock < NEW.Cantidad THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock insuficiente para completar la venta.';
    END IF;
    IF v_precio < v_costo THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Venta bloqueada: el producto tiene precio menor a su costo.';
    END IF;

    SET NEW.Subtotal = ROUND(v_precio * NEW.Cantidad, 2);
END$$

CREATE TRIGGER trg_ventas_after_insert
AFTER INSERT ON Ventas
FOR EACH ROW
BEGIN
    IF NEW.Estatus = 'Activo' THEN
        UPDATE Productos
           SET Inventario = Inventario - NEW.Cantidad
         WHERE IdProducto = NEW.ProductoId;
    END IF;
END$$

-- 3.3 Compras: impide comprar por encima del precio de venta, calcula Subtotal y suma inventario
CREATE TRIGGER trg_compras_before_insert
BEFORE INSERT ON Compras
FOR EACH ROW
BEGIN
    DECLARE v_precio DECIMAL(10,2);

    IF NEW.Cantidad <= 0 OR NEW.Costo <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad y el costo de compra deben ser mayores a cero.';
    END IF;

    SELECT Precio INTO v_precio FROM Productos WHERE IdProducto = NEW.ProductoId;

    IF NEW.Costo > v_precio THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Compra bloqueada: el costo supera el precio de venta vigente. Actualiza primero el precio del producto.';
    END IF;

    SET NEW.Subtotal = ROUND(NEW.Cantidad * NEW.Costo, 2);
END$$

CREATE TRIGGER trg_compras_after_insert
AFTER INSERT ON Compras
FOR EACH ROW
BEGIN
    IF NEW.Estatus = 'Activo' THEN
        UPDATE Productos
           SET Inventario = Inventario + NEW.Cantidad
         WHERE IdProducto = NEW.ProductoId;
    END IF;
END$$

-- 3.4 Devoluciones: reingresa automáticamente las unidades devueltas al inventario
CREATE TRIGGER trg_devoluciones_after_insert
AFTER INSERT ON devoluciones
FOR EACH ROW
BEGIN
    UPDATE Productos
       SET Inventario = Inventario + NEW.Cantidad
     WHERE IdProducto = NEW.ProductoId;
END$$

-- ------------------------------------------------------------------------------
-- 4. VISTAS ANALÍTICAS (VIEWS)
-- ------------------------------------------------------------------------------

CREATE OR REPLACE VIEW vw_utilidad_productos AS
SELECT
    p.IdProducto,
    p.Nombre AS Producto,
    COALESCE(c.Descripcion, 'Sin categoría') AS Categoria,
    COALESCE(pr.nombre, 'Sin proveedor') AS Proveedor,
    p.Costo,
    p.Precio,
    fn_utilidad_unitaria(p.Precio, p.Costo) AS UtilidadUnitaria,
    fn_margen_porcentaje(p.Precio, p.Costo) AS MargenPorcentaje,
    p.Inventario,
    COALESCE(SUM(v.Cantidad), 0) AS UnidadesVendidas,
    COALESCE(SUM(v.Subtotal), 0) AS IngresosTotales,
    COALESCE(SUM(p.Costo * v.Cantidad), 0) AS CostoVendido,
    COALESCE(SUM(fn_utilidad_unitaria(p.Precio, p.Costo) * v.Cantidad), 0) AS UtilidadTotal
FROM Productos p
LEFT JOIN categorias c ON c.IdCategoria = p.CategoriaId
LEFT JOIN proveedores pr ON pr.IdProveedor = p.ProveedorId
LEFT JOIN Ventas v ON v.ProductoId = p.IdProducto AND v.Estatus = 'Activo'
GROUP BY p.IdProducto, p.Nombre, c.Descripcion, pr.nombre, p.Costo, p.Precio, p.Inventario$$

CREATE OR REPLACE VIEW vw_ventas_diarias AS
SELECT
    v.Fecha,
    COUNT(DISTINCT v.Nota) AS Tickets,
    SUM(v.Cantidad) AS Unidades,
    SUM(v.Subtotal) AS Ingresos,
    SUM(p.Costo * v.Cantidad) AS CostoVendido,
    SUM(fn_utilidad_unitaria(p.Precio, p.Costo) * v.Cantidad) AS UtilidadBruta
FROM Ventas v
INNER JOIN Productos p ON p.IdProducto = v.ProductoId
WHERE v.Estatus = 'Activo'
GROUP BY v.Fecha$$

CREATE OR REPLACE VIEW vw_stock_bajo AS
SELECT
    p.IdProducto,
    p.Nombre,
    p.Inventario,
    p.Costo,
    p.Precio,
    COALESCE(pr.nombre, 'Sin proveedor') AS Proveedor,
    COALESCE(pr.telefono, '') AS TelefonoProveedor
FROM Productos p
LEFT JOIN proveedores pr ON pr.IdProveedor = p.ProveedorId
WHERE p.Estatus = 'Activo' AND p.Inventario <= 5$$

CREATE OR REPLACE VIEW vw_inventario_valorizado AS
SELECT
    p.IdProducto,
    p.Nombre,
    p.Inventario,
    p.Costo,
    p.Precio,
    ROUND(p.Inventario * p.Costo, 2) AS ValorCosto,
    ROUND(p.Inventario * p.Precio, 2) AS ValorVenta,
    ROUND(p.Inventario * fn_utilidad_unitaria(p.Precio, p.Costo), 2) AS UtilidadPotencial
FROM Productos p
WHERE p.Estatus = 'Activo'$$

-- ------------------------------------------------------------------------------
-- 5. PROCEDIMIENTOS ALMACENADOS (STORED PROCEDURES)
-- ------------------------------------------------------------------------------

CREATE PROCEDURE sp_mejores_productos(
    IN p_inicio DATE,
    IN p_fin DATE,
    IN p_limite INT,
    IN p_orden VARCHAR(20)
)
BEGIN
    SELECT
        p.IdProducto,
        p.Nombre,
        COALESCE(c.Descripcion, 'Sin categoría') AS Categoria,
        p.Inventario,
        SUM(v.Cantidad) AS UnidadesVendidas,
        SUM(v.Subtotal) AS Ingresos,
        SUM(p.Costo * v.Cantidad) AS CostoVendido,
        SUM(fn_utilidad_unitaria(p.Precio, p.Costo) * v.Cantidad) AS Utilidad
    FROM Ventas v
    INNER JOIN Productos p ON p.IdProducto = v.ProductoId
    LEFT JOIN categorias c ON c.IdCategoria = p.CategoriaId
    WHERE v.Estatus = 'Activo'
      AND v.Fecha BETWEEN p_inicio AND p_fin
    GROUP BY p.IdProducto, p.Nombre, c.Descripcion, p.Inventario
    ORDER BY
        CASE WHEN p_orden = 'ingresos' THEN SUM(v.Subtotal)
             WHEN p_orden = 'utilidad' THEN SUM(fn_utilidad_unitaria(p.Precio, p.Costo) * v.Cantidad)
             ELSE SUM(v.Cantidad)
        END DESC
    LIMIT p_limite;
END$$

CREATE PROCEDURE sp_utilidad_por_producto(
    IN p_producto_id INT,
    IN p_inicio DATE,
    IN p_fin DATE
)
BEGIN
    SELECT
        p.IdProducto,
        p.Nombre,
        p.Costo,
        p.Precio,
        fn_utilidad_unitaria(p.Precio, p.Costo) AS UtilidadUnitaria,
        fn_margen_porcentaje(p.Precio, p.Costo) AS MargenPct,
        COALESCE(SUM(v.Cantidad), 0) AS UnidadesVendidas,
        COALESCE(SUM(v.Subtotal), 0) AS Ingresos,
        COALESCE(SUM(p.Costo * v.Cantidad), 0) AS CostoVendido,
        COALESCE(SUM(fn_utilidad_unitaria(p.Precio, p.Costo) * v.Cantidad), 0) AS UtilidadTotal
    FROM Productos p
    LEFT JOIN Ventas v
      ON v.ProductoId = p.IdProducto
     AND v.Estatus = 'Activo'
     AND v.Fecha BETWEEN p_inicio AND p_fin
    WHERE p.IdProducto = p_producto_id
    GROUP BY p.IdProducto, p.Nombre, p.Costo, p.Precio;
END$$

CREATE PROCEDURE sp_resumen_financiero_periodo(
    IN p_inicio DATE,
    IN p_fin DATE
)
BEGIN
    SELECT
        COUNT(DISTINCT v.Nota) AS Tickets,
        COALESCE(SUM(v.Cantidad), 0) AS PiezasVendidas,
        COALESCE(SUM(v.Subtotal), 0) AS IngresosVentas,
        COALESCE(SUM(p.Costo * v.Cantidad), 0) AS CostoDeLoVendido,
        COALESCE(SUM(fn_utilidad_unitaria(p.Precio, p.Costo) * v.Cantidad), 0) AS UtilidadBruta,
        CASE
            WHEN COALESCE(SUM(v.Subtotal), 0) > 0
            THEN ROUND((SUM(fn_utilidad_unitaria(p.Precio, p.Costo) * v.Cantidad) / SUM(v.Subtotal)) * 100, 2)
            ELSE 0.00
        END AS MargenBrutoPct
    FROM Ventas v
    INNER JOIN Productos p ON p.IdProducto = v.ProductoId
    WHERE v.Estatus = 'Activo'
      AND v.Fecha BETWEEN p_inicio AND p_fin;
END$$

DELIMITER ;

-- ------------------------------------------------------------------------------
-- 6. DATOS DE PRUEBA (PASAN AUTOMÁTICAMENTE POR TODOS LOS TRIGGERS)
-- ------------------------------------------------------------------------------

INSERT INTO proveedores (nombre, rfc, telefono, estatus, contacto, Correo) VALUES
('Distribuidora Abarrotera del Centro', 'DAC980512AB1', '5551234567', 'Activo', 'Carlos Méndez', 'ventas@abacentro.mx'),
('Refrescos y Bebidas del Valle', 'RBV010820CD2', '5559876543', 'Activo', 'Laura Torres', 'pedidos@bebidasvalle.mx'),
('Lácteos y Panadería San José', 'LPS051103EF3', '5552468135', 'Activo', 'Miguel Ángel Ruiz', 'contacto@sanjose.mx');

INSERT INTO categorias (Descripcion) VALUES
('Bebidas'),
('Abarrotes Básicos'),
('Lácteos y Huevo'),
('Botanas y Dulces'),
('Limpieza del Hogar');

INSERT INTO empleados (
    Nombre, RFC, Sueldo, Telefono, Calle, No_ext, No_int,
    Colonia, Localidad, CP, Estado, Fecha_ing, Fecha_egr, NSS, Correo, Turno
) VALUES
('Roberto Hernández López', 'HELR850410H01', 12000.00, '5511223344', 'Av. Hidalgo', '45', NULL, 'Centro', 'Ciudad de México', '06000', 'CDMX', '2024-01-15', NULL, '12345678901', 'admin@mitiendita.mx', 'Completo'),
('Sofía Ramírez Cruz', 'RACS990922M02', 7500.00, '5599887766', 'Calle Juárez', '18', 'B', 'San Pedro', 'Ciudad de México', '06020', 'CDMX', '2025-02-01', NULL, '98765432109', 'ayudante@mitiendita.mx', 'Matutino');

-- Credenciales iniciales (BCRYPT $2y$10$): admin / admin123  |  ayudante / tienda123
INSERT INTO usuarios (EmpleadoId, Username, PasswordHash, Rol, Estatus) VALUES
(1, 'admin',    '$2y$10$IbbO57noMm1zl1WFnvhWqu4Mh0rb/Ed54Xdyy8adHLs6IjvAgsk0W', 'Administrador', 'Activo'),
(2, 'ayudante', '$2y$10$7pIqknwUD5csjEmYc.0veeDe1UkuibZVNzqF4Tg.M5qlgHJl83Kbe', 'Ayudante',      'Activo');

-- Catálogo inicial (todos cumplen Precio >= Costo)
INSERT INTO Productos (Nombre, Costo, Precio, Inventario, ProveedorId, CategoriaId, Estatus) VALUES
('Refresco Cola 600 ml',      13.50, 19.00, 22, 2, 1, 'Activo'),
('Agua Natural 1 L',           8.00, 13.00,  9, 2, 1, 'Activo'),
('Leche Entera 1 L',          21.00, 27.50,  6, 3, 3, 'Activo'),
('Huevo Blanco 12 pzas',      32.00, 42.00,  5, 3, 3, 'Activo'),
('Pan Blanco Grande',         36.00, 46.00, 11, 3, 2, 'Activo'),
('Arroz Super Extra 1 kg',    24.00, 33.00,  6, 1, 2, 'Activo'),
('Frijol Negro 1 kg',         28.50, 38.00,  5, 1, 2, 'Activo'),
('Aceite Vegetal 900 ml',     34.00, 45.00,  6, 1, 2, 'Activo'),
('Papas Fritas Saladas 45 g', 12.00, 18.00, 28, 1, 4, 'Activo'),
('Detergente en Polvo 1 kg',  29.00, 39.50,  2, 1, 5, 'Activo');

-- Compras a proveedores (trg_compras_after_insert suma el stock automáticamente)
INSERT INTO Compras (Nota, Fecha, ProductoId, Cantidad, Costo, Subtotal, Estatus) VALUES
('CMP-DEMO-0001', DATE_SUB(CURDATE(), INTERVAL 3 DAY), 1, 24, 13.50, 0.00, 'Activo'),
('CMP-DEMO-0001', DATE_SUB(CURDATE(), INTERVAL 3 DAY), 2, 24,  8.00, 0.00, 'Activo'),
('CMP-DEMO-0002', DATE_SUB(CURDATE(), INTERVAL 1 DAY), 6, 15, 24.00, 0.00, 'Activo'),
('CMP-DEMO-0002', DATE_SUB(CURDATE(), INTERVAL 1 DAY), 8, 10, 34.00, 0.00, 'Activo');

-- Ventas (trg_ventas_before_insert calcula Subtotal y trg_ventas_after_insert descuenta stock)
INSERT INTO Ventas (Nota, Fecha, ProductoId, Cantidad, Subtotal, Estatus) VALUES
('VTA-DEMO-0001', CURDATE(), 1, 4, 0.00, 'Activo'),
('VTA-DEMO-0001', CURDATE(), 9, 3, 0.00, 'Activo'),
('VTA-DEMO-0002', CURDATE(), 3, 2, 0.00, 'Activo'),
('VTA-DEMO-0002', CURDATE(), 5, 1, 0.00, 'Activo'),
('VTA-DEMO-0003', CURDATE(), 4, 2, 0.00, 'Activo'),
('VTA-DEMO-0004', DATE_SUB(CURDATE(), INTERVAL 1 DAY), 1, 6, 0.00, 'Activo'),
('VTA-DEMO-0004', DATE_SUB(CURDATE(), INTERVAL 1 DAY), 2, 5, 0.00, 'Activo'),
('VTA-DEMO-0005', DATE_SUB(CURDATE(), INTERVAL 2 DAY), 6, 3, 0.00, 'Activo'),
('VTA-DEMO-0005', DATE_SUB(CURDATE(), INTERVAL 2 DAY), 8, 2, 0.00, 'Activo');

-- ------------------------------------------------------------------------------
-- 7. CONSULTAS DE DEMOSTRACIÓN PARA EL PROFESOR (DESCOMENTAR PARA PROBAR)
-- ------------------------------------------------------------------------------
-- SELECT * FROM vw_utilidad_productos;
-- SELECT * FROM vw_ventas_diarias;
-- SELECT * FROM vw_stock_bajo;
-- SELECT * FROM vw_inventario_valorizado;
-- CALL sp_mejores_productos(DATE_SUB(CURDATE(), INTERVAL 30 DAY), CURDATE(), 5, 'utilidad');
-- CALL sp_utilidad_por_producto(1, DATE_SUB(CURDATE(), INTERVAL 30 DAY), CURDATE());
-- CALL sp_resumen_financiero_periodo(DATE_SUB(CURDATE(), INTERVAL 30 DAY), CURDATE());
--
-- Prueba de Trigger anti-pérdida (debe lanzar error SQLSTATE 45000):
-- INSERT INTO Productos (Nombre, Costo, Precio, Inventario, ProveedorId, CategoriaId)
-- VALUES ('Prueba Perdida', 50.00, 40.00, 10, 1, 1);