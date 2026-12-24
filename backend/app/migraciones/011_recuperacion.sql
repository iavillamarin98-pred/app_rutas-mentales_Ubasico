-- Correo para recuperar la cuenta. Es un dato privado: ni el tutor ni la tabla
-- de posiciones lo muestran.
-- Puede ser NULL solo en cuentas de estudiantes creadas antes de este cambio.
ALTER TABLE usuarios ADD COLUMN correo TEXT;
UPDATE usuarios SET correo = usuario WHERE tipo = 'tutor';
CREATE UNIQUE INDEX usuarios_correo_unico ON usuarios (lower(correo));

CREATE TABLE codigos_recuperacion (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id  BIGINT NOT NULL REFERENCES usuarios (id) ON DELETE CASCADE,
    codigo_hash TEXT NOT NULL,          -- el código tampoco se guarda tal cual
    fallos      INTEGER NOT NULL DEFAULT 0,
    vence_en    TIMESTAMPTZ NOT NULL,
    creado_en   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX codigos_recuperacion_usuario ON codigos_recuperacion (usuario_id, creado_en);
