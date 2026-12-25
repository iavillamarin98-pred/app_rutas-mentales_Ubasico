-- Cada historia se escribe en el idioma que tenía la app cuando se pidió.
ALTER TABLE historias
    ADD COLUMN idioma TEXT NOT NULL DEFAULT 'es' CHECK (idioma IN ('es', 'en', 'pt'));
