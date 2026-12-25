-- El docente elige las islas de su curso privado y cuáles ven ya sus estudiantes.

-- true = solo se practican las islas que eligió el docente. Los cursos privados nuevos nacen así.
-- false = curso abierto, o privado de antes de esta opción: cada estudiante sigue viendo las
-- islas de su grado. Uno antiguo pasa a true cuando el docente elige la primera isla.
ALTER TABLE cursos ADD COLUMN islas_elegidas BOOLEAN NOT NULL DEFAULT false;

CREATE TABLE islas_del_curso (
    curso_id     BIGINT NOT NULL REFERENCES cursos (id) ON DELETE CASCADE,
    tema         TEXT NOT NULL,
    -- false = preparada, pero los estudiantes todavía no la ven.
    desbloqueada BOOLEAN NOT NULL,
    PRIMARY KEY (curso_id, tema)
);
