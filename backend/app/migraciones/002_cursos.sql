-- Parte 2 de la fase 3: cursos e inscripciones.

CREATE TABLE cursos (
    id        BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tutor_id  BIGINT NOT NULL REFERENCES tutores (usuario_id) ON DELETE CASCADE,
    nombre    TEXT NOT NULL,
    codigo    TEXT NOT NULL UNIQUE,
    creado_en TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX cursos_tutor ON cursos (tutor_id);

CREATE TABLE inscripciones (
    curso_id            BIGINT NOT NULL REFERENCES cursos (id) ON DELETE CASCADE,
    estudiante_id       BIGINT NOT NULL REFERENCES estudiantes (usuario_id) ON DELETE CASCADE,
    -- Fecha de inscripción y del permiso: son el mismo momento.
    -- NOT NULL: no puede existir una inscripción sin permiso.
    permiso_aceptado_en TIMESTAMPTZ NOT NULL DEFAULT now(),
    -- Un estudiante no puede estar dos veces en el mismo curso.
    PRIMARY KEY (curso_id, estudiante_id)
);

CREATE INDEX inscripciones_estudiante ON inscripciones (estudiante_id);
