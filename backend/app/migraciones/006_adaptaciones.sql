-- Parte 5 de la fase 3: adaptaciones que fija el tutor.
-- Van en la inscripción: valen para ese estudiante en ese curso.

ALTER TABLE inscripciones
    ADD COLUMN dificultad TEXT NOT NULL DEFAULT 'normal'
        CHECK (dificultad IN ('facil', 'normal', 'dificil')),
    -- Cuántas pistas puede ver por ejercicio. NULL = todas las que haya.
    ADD COLUMN max_pistas INTEGER CHECK (max_pistas >= 0),
    ADD COLUMN sin_tiempo BOOLEAN NOT NULL DEFAULT false;

-- Nivel 1 = números en la mitad baja del rango de su plantilla. Nivel 2 = los demás.
ALTER TABLE ejercicios ADD COLUMN nivel INTEGER CHECK (nivel IN (1, 2));

-- Los ejercicios que ya existían. Los nuevos los calcula Python (enteros.py).
UPDATE ejercicios e
   SET nivel = CASE WHEN 2 * (
           CASE WHEN p.parametros ->> 'operacion' = '/'
                -- En la división cuentan el resultado y el divisor, no el dividendo.
                THEN greatest(abs(e.respuesta),
                              substring(e.expresion FROM '/ \(?-?(\d+)')::int)
                ELSE (SELECT max(n[1]::int) FROM regexp_matches(e.expresion, '(\d+)', 'g') AS n)
           END) <= (p.parametros ->> 'maximo')::int THEN 1 ELSE 2 END
  FROM plantillas p
 WHERE p.id = e.plantilla_id;

ALTER TABLE ejercicios ALTER COLUMN nivel SET NOT NULL;
