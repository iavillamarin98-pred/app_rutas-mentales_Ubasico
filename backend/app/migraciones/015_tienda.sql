-- Tienda: lo que se compra con dracmas. Para agregar algo basta una fila más en "articulos".
CREATE TABLE articulos (
    id     TEXT PRIMARY KEY,            -- la app elige el dibujo con este nombre
    nombre TEXT NOT NULL,
    tipo   TEXT NOT NULL CHECK (tipo IN ('accesorio', 'fondo', 'barco')),
    precio INTEGER NOT NULL CHECK (precio > 0),
    activo BOOLEAN NOT NULL DEFAULT true  -- false: ya no se vende, pero quien lo tiene lo conserva
);

INSERT INTO articulos (id, nombre, tipo, precio) VALUES
    ('gafas', 'Gafas', 'accesorio', 15),
    ('broche', 'Broche', 'accesorio', 25),
    ('bufanda', 'Bufanda', 'accesorio', 35);

CREATE TABLE compras (
    estudiante_id BIGINT NOT NULL REFERENCES estudiantes (usuario_id) ON DELETE CASCADE,
    articulo_id   TEXT NOT NULL REFERENCES articulos (id),
    precio        INTEGER NOT NULL,     -- lo que costó ese día
    comprado_en   TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (estudiante_id, articulo_id)
);
