-- Reto de dracmas: cada 5 ejercicios resueltos, el estudiante suma lo que tenía y lo que ganó.
ALTER TABLE estudiantes
    ADD COLUMN bloque_resueltos INTEGER NOT NULL DEFAULT 0,
    -- Ganancias menos pérdidas desde el último reto. Las compras no cuentan.
    ADD COLUMN bloque_ganado    INTEGER NOT NULL DEFAULT 0;

CREATE TABLE retos (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    estudiante_id BIGINT NOT NULL REFERENCES estudiantes (usuario_id) ON DELETE CASCADE,
    -- La cuenta es "tenia + ganado". Se guarda porque el saldo puede cambiar después.
    tenia         INTEGER NOT NULL CHECK (tenia >= 0),
    ganado        INTEGER NOT NULL CHECK (ganado > 0),
    premio        INTEGER NOT NULL CHECK (premio > 0),  -- lo que gana o pierde
    respuesta     INTEGER,                              -- NULL = todavía no responde
    correcto      BOOLEAN,
    creado_en     TIMESTAMPTZ NOT NULL DEFAULT now(),
    respondido_en TIMESTAMPTZ
);

-- Como máximo un reto pendiente por estudiante.
CREATE UNIQUE INDEX retos_un_pendiente ON retos (estudiante_id) WHERE respondido_en IS NULL;
