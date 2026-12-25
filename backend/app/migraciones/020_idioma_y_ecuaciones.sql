-- La IA solo ve los mensajes anteriores del idioma elegido: si no, contesta en el viejo.
ALTER TABLE mensajes_asistente
    ADD COLUMN idioma TEXT NOT NULL DEFAULT 'es' CHECK (idioma IN ('es', 'en', 'pt'));

-- Ecuaciones como 2x + 3x = 15. PROVISIONAL, como las demás plantillas base.
INSERT INTO plantillas
    (tema, nombre, parametros, instrucciones, pistas, explicacion, requiere_revision, provisional)
VALUES
('balanza', 'ecuación con términos semejantes', '{"pasos": 3, "maximo": 10}',
 'Escribe una sola pregunta corta que pida el valor de x.',
 '["Cada x es una bolsa con la misma cantidad adentro.",
   "Primero junta las bolsas: ¿cuántas x hay en total?",
   "Después reparte el número del otro lado entre todas las bolsas."]',
 'Primero se juntan los términos con x. Después se divide para el número que multiplica a la x.',
 false, true);
