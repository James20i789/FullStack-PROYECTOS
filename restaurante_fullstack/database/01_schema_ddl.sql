-- 1. Tabla de Mesas
CREATE TABLE rest_mesas (
    mesa_id       NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    numero_mesa   VARCHAR2(10) NOT NULL UNIQUE,
    capacidad     NUMBER(2) NOT NULL,
    estado        VARCHAR2(15) DEFAULT 'DISPONIBLE' 
                  CHECK (estado IN ('DISPONIBLE', 'OCUPADA', 'RESERVADA', 'MANTENIMIENTO'))
);

-- 2. Tabla de Platos / Menú
CREATE TABLE rest_platos (
    plato_id      NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo        VARCHAR2(20) NOT NULL UNIQUE,
    nombre        VARCHAR2(100) NOT NULL,
    precio_unit   NUMBER(10, 2) NOT NULL CHECK (precio_unit >= 0),
    stock_diario  NUMBER(5) NOT NULL CHECK (stock_diario >= 0),
    activo        CHAR(1) DEFAULT 'S' CHECK (activo IN ('S', 'N'))
);

-- 3. Cabecera de Pedidos
CREATE TABLE rest_pedidos (
    pedido_id     NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    mesa_id       NUMBER NOT NULL,
    mozo_codigo   VARCHAR2(20) NOT NULL,
    fecha_pedido  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    subtotal      NUMBER(10, 2) DEFAULT 0,
    igv           NUMBER(10, 2) DEFAULT 0,
    total         NUMBER(10, 2) DEFAULT 0,
    estado        VARCHAR2(15) DEFAULT 'ABIERTO' 
                  CHECK (estado IN ('ABIERTO', 'EN_COCINA', 'SERVIDO', 'PAGADO', 'ANULADO')),
    CONSTRAINT fk_pedido_mesa FOREIGN KEY (mesa_id) REFERENCES rest_mesas(mesa_id)
);

-- 4. Detalle de Pedidos
CREATE TABLE rest_pedido_detalle (
    detalle_id    NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pedido_id     NUMBER NOT NULL,
    plato_id      NUMBER NOT NULL,
    cantidad      NUMBER(3) NOT NULL CHECK (cantidad > 0),
    precio_venta  NUMBER(10, 2) NOT NULL,
    subtotal_lin  NUMBER(10, 2) NOT NULL,
    CONSTRAINT fk_det_pedido FOREIGN KEY (pedido_id) REFERENCES rest_pedidos(pedido_id),
    CONSTRAINT fk_det_plato  FOREIGN KEY (plato_id)  REFERENCES rest_platos(plato_id)
);

-- 5. Tipos de Datos para Colecciones
CREATE OR REPLACE TYPE t_item_pedido_obj AS OBJECT (
    plato_id NUMBER,
    cantidad NUMBER
);
/

CREATE OR REPLACE TYPE t_lista_items_tab AS TABLE OF t_item_pedido_obj;
/
