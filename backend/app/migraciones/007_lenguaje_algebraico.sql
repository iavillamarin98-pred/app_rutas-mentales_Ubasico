-- Tema Lenguaje algebraico: pasar una frase a una expresión con x.

-- Hasta ahora las respuestas eran números. Ahora también pueden ser "2x + 5",
-- así que todas pasan a ser texto.
ALTER TABLE ejercicios ALTER COLUMN respuesta TYPE TEXT USING respuesta::text;
ALTER TABLE intentos ALTER COLUMN respuesta TYPE TEXT USING respuesta::text;
UPDATE ejercicios
   SET opciones = (SELECT jsonb_agg(valor ORDER BY orden)
                     FROM jsonb_array_elements_text(opciones) WITH ORDINALITY AS t (valor, orden));

-- ---------- Plantillas base PROVISIONALES ----------
INSERT INTO plantillas
    (tema, nombre, parametros, instrucciones, pistas, explicacion, requiere_revision, provisional)
VALUES
('lenguaje_algebraico', 'frase de un paso', '{"pasos": 1, "maximo": 50}',
 'Escribe una sola pregunta corta que pida la expresión de esta frase.',
 '["La letra x representa un número que no conocemos.",
   "Busca la palabra clave: más es sumar, menos es restar, doble o veces es multiplicar, mitad o parte es dividir.",
   "Fíjate en el orden: lo que se dice primero se escribe primero."]',
 'La letra x representa el número que no conocemos.',
 false, true),
('lenguaje_algebraico', 'frase de dos pasos', '{"pasos": 2, "maximo": 20}',
 'Escribe una sola pregunta corta que pida la expresión de esta frase.',
 '["La letra x representa un número que no conocemos. En esta frase hay dos operaciones.",
   "¿Qué se multiplica: solo el número, o toda la suma o resta?",
   "Si se multiplica toda la suma o resta, va entre paréntesis."]',
 'La letra x representa el número que no conocemos. Los paréntesis indican que se multiplica todo lo de adentro.',
 false, true);
