-- Parte 1 de la fase 3: cuentas e inicio de sesión.
-- No edites este archivo cuando ya se haya aplicado: crea 002_..., 003_..., etc.

CREATE TABLE usuarios (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    -- Estudiante: un apodo. Tutor: su correo.
    usuario         TEXT NOT NULL,
    -- Resultado de pasar la contraseña por Argon2. La contraseña real nunca se guarda.
    contrasena_hash TEXT NOT NULL,
    tipo            TEXT NOT NULL CHECK (tipo IN ('estudiante', 'tutor')),
    creado_en       TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- "Luna" y "luna" cuentan como el mismo usuario.
CREATE UNIQUE INDEX usuarios_usuario_unico ON usuarios (lower(usuario));

CREATE TABLE estudiantes (
    usuario_id    BIGINT PRIMARY KEY REFERENCES usuarios (id) ON DELETE CASCADE,
    companero     TEXT CHECK (companero IN ('rutin', 'sofia', 'pitagoras')),
    avatar        JSONB NOT NULL DEFAULT '{}',
    -- La base de datos rechaza un saldo negativo aunque el código se equivoque.
    dracmas       INTEGER NOT NULL DEFAULT 0 CHECK (dracmas >= 0),
    racha         INTEGER NOT NULL DEFAULT 0 CHECK (racha >= 0),
    configuracion JSONB NOT NULL DEFAULT '{}'
);

CREATE TABLE tutores (
    usuario_id BIGINT PRIMARY KEY REFERENCES usuarios (id) ON DELETE CASCADE,
    rol        TEXT NOT NULL CHECK (rol IN ('docente', 'familiar', 'especialista'))
);

CREATE TABLE sesiones (
    -- Huella del token. Quien vea esta tabla no puede entrar con lo que hay aquí.
    token_hash TEXT PRIMARY KEY,
    usuario_id BIGINT NOT NULL REFERENCES usuarios (id) ON DELETE CASCADE,
    vence_en   TIMESTAMPTZ NOT NULL
);

CREATE INDEX sesiones_usuario ON sesiones (usuario_id);
