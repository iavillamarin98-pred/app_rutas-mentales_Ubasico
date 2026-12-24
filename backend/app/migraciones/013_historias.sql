-- Historias de la pantalla Aventura: 5 escenas, cada una con un ejercicio.
-- La IA escribe el texto y una persona lo aprueba una vez. Los números se ponen después,
-- distintos para cada estudiante.

CREATE TABLE historias (
    id        BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tema      TEXT NOT NULL,
    titulo    TEXT NOT NULL,
    modelo    TEXT NOT NULL,            -- qué modelo de IA la escribió
    estado    TEXT NOT NULL DEFAULT 'por_revisar'
        CHECK (estado IN ('por_revisar', 'disponible', 'descartada')),
    creado_en TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Cada escena es una plantilla: así sus ejercicios usan las mismas rutas para responder,
-- pedir pistas y ganar dracmas. En "parametros" va lo que se dibuja y se lee.
ALTER TABLE plantillas
    ADD COLUMN historia_id BIGINT REFERENCES historias (id),
    ADD COLUMN escena      INTEGER CHECK (escena BETWEEN 1 AND 5),
    ADD CONSTRAINT plantillas_escena_unica UNIQUE (historia_id, escena),
    ADD CONSTRAINT plantillas_historia_con_escena
        CHECK ((historia_id IS NULL) = (escena IS NULL));

-- Qué historia vive cada estudiante. No repite ninguna.
CREATE TABLE aventuras (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    estudiante_id BIGINT NOT NULL REFERENCES estudiantes (usuario_id) ON DELETE CASCADE,
    historia_id   BIGINT NOT NULL REFERENCES historias (id),
    creado_en     TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (estudiante_id, historia_id)
);

-- Con dinero salían problemas sin sentido: "tiene 9 dólares y da 20".
-- Bajo cero o bajo el mar sí existen cantidades negativas.
UPDATE plantillas
   SET instrucciones = 'Escribe una historia corta que se resuelva con esa suma. Si no se pide otro tema, habla de la temperatura o de un buzo y el nivel del mar. El primer número es dónde empieza. El segundo es cuánto sube, si es positivo, o cuánto baja, si es negativo. Termina con una pregunta.'
 WHERE nombre = 'problema' AND curso_id IS NULL;
UPDATE ejercicios e SET estado = 'descartado'
  FROM plantillas p
 WHERE p.id = e.plantilla_id AND p.nombre = 'problema' AND p.curso_id IS NULL
   AND e.estado = 'por_revisar' AND e.enunciado ~* 'd[óo]lar|\$';
