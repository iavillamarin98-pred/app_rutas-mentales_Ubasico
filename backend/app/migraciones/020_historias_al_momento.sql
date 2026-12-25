-- Cada historia se escribe en el momento para un solo estudiante, escena por escena.
-- Ya no espera la aprobación de una persona: la revisan controles automáticos (aventura.py).

ALTER TABLE historias
    ADD COLUMN estudiante_id BIGINT REFERENCES estudiantes (usuario_id) ON DELETE SET NULL,
    ADD COLUMN objetivo      TEXT,                            -- qué busca Aristóteles en esta aventura
    ADD COLUMN objeto        TEXT,
    ADD COLUMN pasos         JSONB,                           -- la operación de cada escena
    ADD COLUMN adelantada    BOOLEAN NOT NULL DEFAULT false,  -- se escribe antes de que la pida
    ADD COLUMN fallos        INTEGER NOT NULL DEFAULT 0,      -- veces seguidas que falló Ollama
    ALTER COLUMN titulo DROP NOT NULL,                        -- NULL mientras no se escribe
    DROP CONSTRAINT historias_estado_check,
    ADD CONSTRAINT historias_estado_check CHECK (
        estado IN ('escribiendo', 'disponible', 'fallida', 'por_revisar', 'descartada'));

-- Las que esperaban aprobación ya no se usan. Las que alguien ya empezó siguen funcionando.
UPDATE historias SET estado = 'descartada' WHERE estado = 'por_revisar';
