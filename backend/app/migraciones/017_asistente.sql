-- Chat "Pregúntale a Aristóteles". Son menores: se guardan solo los últimos mensajes, el
-- estudiante puede borrarlos y ningún tutor los ve.
CREATE TABLE mensajes_asistente (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    estudiante_id BIGINT NOT NULL REFERENCES estudiantes (usuario_id) ON DELETE CASCADE,
    autor         TEXT NOT NULL CHECK (autor IN ('estudiante', 'aristoteles')),
    texto         TEXT NOT NULL,
    creado_en     TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX mensajes_asistente_buscar ON mensajes_asistente (estudiante_id, id);
