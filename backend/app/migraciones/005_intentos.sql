-- Parte 4 de la fase 3: respuestas, dracmas y pistas.

ALTER TABLE asignaciones
    ADD COLUMN pistas_usadas    INTEGER NOT NULL DEFAULT 0,
    -- Lo que le costaron los errores en este ejercicio. Lo recupera al corregir.
    ADD COLUMN dracmas_perdidos INTEGER NOT NULL DEFAULT 0,
    ADD COLUMN resuelta_en      TIMESTAMPTZ;

-- Una fila por cada respuesta, buena o mala. De aquí salen todos los reportes.
-- El estudiante, el ejercicio y el curso están en la asignación.
CREATE TABLE intentos (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    asignacion_id BIGINT NOT NULL REFERENCES asignaciones (id) ON DELETE CASCADE,
    respuesta     INTEGER NOT NULL,
    correcto      BOOLEAN NOT NULL,
    pistas_usadas INTEGER NOT NULL,     -- cuántas había visto al responder
    segundos      INTEGER,              -- NULL en modo sin tiempo
    creado_en     TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX intentos_asignacion ON intentos (asignacion_id);
