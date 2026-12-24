-- Chat del tutor con la IA, uno por curso.

CREATE TABLE mensajes_chat (
    id        BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    -- Siempre ligado a un curso: lo que se dice en uno no afecta a otro.
    curso_id  BIGINT NOT NULL REFERENCES cursos (id) ON DELETE CASCADE,
    autor     TEXT NOT NULL CHECK (autor IN ('tutor', 'aristoteles')),
    texto     TEXT NOT NULL,
    creado_en TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX mensajes_chat_curso ON mensajes_chat (curso_id, id);

-- Antes una plantilla solo estaba activa o no. Ahora puede esperar la aprobación del tutor.
ALTER TABLE plantillas ADD COLUMN estado TEXT NOT NULL DEFAULT 'activa'
    CHECK (estado IN ('propuesta', 'activa', 'retirada'));
UPDATE plantillas SET estado = 'retirada' WHERE NOT activa;
ALTER TABLE plantillas DROP COLUMN activa;
