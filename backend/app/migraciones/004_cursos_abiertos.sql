-- Cursos abiertos: cualquiera puede entrar, sin tutor ni código.
-- Los privados siguen igual: los crea un tutor y se entra con código.

ALTER TABLE cursos ADD COLUMN tipo TEXT NOT NULL DEFAULT 'privado'
    CHECK (tipo IN ('privado', 'abierto'));
ALTER TABLE cursos ALTER COLUMN tutor_id DROP NOT NULL;
ALTER TABLE cursos ALTER COLUMN codigo DROP NOT NULL;
ALTER TABLE cursos ADD CONSTRAINT cursos_datos_segun_tipo CHECK (
    (tipo = 'privado' AND tutor_id IS NOT NULL AND codigo IS NOT NULL)
    OR (tipo = 'abierto' AND tutor_id IS NULL AND codigo IS NULL)
);

-- Primer curso abierto, un poco más difícil que el banco general.
-- PROVISIONAL, igual que las plantillas base. Copia sus pistas y explicaciones
-- y solo cambia los números: hasta 30 en sumas y restas, hasta 12 en las otras.
WITH curso AS (
    INSERT INTO cursos (nombre, tipo) VALUES ('Reto de Enteros', 'abierto') RETURNING id
)
INSERT INTO plantillas
    (curso_id, tema, nombre, parametros, instrucciones, pistas, explicacion,
     requiere_revision, provisional)
SELECT curso.id, p.tema, p.nombre || ' (reto)',
       p.parametros || jsonb_build_object(
           'maximo', CASE WHEN p.nombre IN ('suma', 'resta') THEN 30 ELSE 12 END),
       p.instrucciones, p.pistas, p.explicacion, false, true
  FROM plantillas p, curso
 WHERE p.curso_id IS NULL AND p.nombre IN ('suma', 'resta', 'multiplicacion', 'division');
