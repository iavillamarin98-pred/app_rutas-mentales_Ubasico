-- De 8.º EGB a 3.º de bachillerato. Se llama "grado" para no confundirlo con los cursos de
-- los tutores. Las cuentas que ya existen quedan en 8.º.
ALTER TABLE estudiantes ADD COLUMN grado TEXT NOT NULL DEFAULT '8egb'
    CHECK (grado IN ('8egb', '9egb', '10egb', '1bgu', '2bgu', '3bgu'));
