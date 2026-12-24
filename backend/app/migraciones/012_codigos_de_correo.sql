-- Un código de 6 cifras demuestra que el correo es de quien lo escribe. Al registrarse
-- todavía no hay cuenta, así que los códigos se guardan por correo y no por usuario.
-- La tabla anterior solo tenía códigos de 15 minutos: se puede reemplazar.
DROP TABLE codigos_recuperacion;

CREATE TABLE codigos_de_correo (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    correo      TEXT NOT NULL,          -- en minúsculas; se borra al día siguiente
    -- Un código para confirmar el correo no sirve para cambiar una contraseña.
    uso         TEXT NOT NULL CHECK (uso IN ('confirmar', 'recuperar')),
    codigo_hash TEXT NOT NULL,          -- el código tampoco se guarda tal cual
    fallos      INTEGER NOT NULL DEFAULT 0,
    vence_en    TIMESTAMPTZ NOT NULL,
    creado_en   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX codigos_de_correo_buscar ON codigos_de_correo (correo, uso, id);
