-- Límite de intentos: frena a quien prueba contraseñas al azar.
ALTER TABLE usuarios
    ADD COLUMN fallos_seguidos INTEGER NOT NULL DEFAULT 0,
    ADD COLUMN bloqueado_hasta TIMESTAMPTZ;
