-- Memoria: 4 operaciones y 4 resultados tapados. Una fila por partida.
CREATE TABLE partidas_de_memoria (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    estudiante_id BIGINT NOT NULL REFERENCES estudiantes (usuario_id) ON DELETE CASCADE,
    tema          TEXT NOT NULL,
    -- El juego enseña los resultados: estas operaciones se evitan después como ejercicio.
    expresiones   TEXT[] NOT NULL,
    dracmas       INTEGER,                              -- lo que ganó; NULL = sin terminar
    creada_en     TIMESTAMPTZ NOT NULL DEFAULT now(),
    terminada_en  TIMESTAMPTZ
);

CREATE INDEX partidas_de_memoria_estudiante ON partidas_de_memoria (estudiante_id, tema);
