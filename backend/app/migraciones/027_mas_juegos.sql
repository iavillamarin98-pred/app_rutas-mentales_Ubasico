-- Rompecabezas y Laberinto usan la misma tabla que Memoria.
ALTER TABLE partidas_de_memoria RENAME TO partidas;
ALTER INDEX partidas_de_memoria_estudiante RENAME TO partidas_estudiante;
ALTER TABLE partidas
    ADD COLUMN juego TEXT NOT NULL DEFAULT 'memoria'
        CHECK (juego IN ('memoria', 'rompecabezas', 'laberinto'));
ALTER TABLE partidas ALTER COLUMN juego DROP DEFAULT;
