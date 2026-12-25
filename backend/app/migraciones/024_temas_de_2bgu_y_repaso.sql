-- Temas de 2.º y 3.º de bachillerato. Plantillas PROVISIONALES: las debe revisar el ingeniero o un docente.
INSERT INTO plantillas
    (tema, nombre, parametros, instrucciones, pistas, explicacion, requiere_revision, provisional)
VALUES
('exponenciales', 'exponencial sencilla', '{"tipo": "exponencial sencilla", "maximo": 9}',
 'Escribe una sola pregunta corta que pida el valor de x.',
 '["La x dice cuántas veces se multiplica la base por sí misma.", "Empieza con la base y multiplica otra vez por ella, hasta llegar al resultado.", "Cuenta cuántas veces usaste la base: ese es el valor de la x."]',
 'Se busca cuántas veces hay que multiplicar la base para llegar al resultado.',
 false, true),
('exponenciales', 'exponencial con dos pasos', '{"tipo": "exponencial con dos pasos", "maximo": 9}',
 'Escribe una sola pregunta corta que pida el valor de x.',
 '["Escribe el resultado como una potencia de la misma base.", "Si las bases son iguales, los exponentes también son iguales.", "Te queda una ecuación pequeña con x. Resuélvela con la operación contraria."]',
 'Se escriben los dos lados con la misma base y se igualan los exponentes.',
 false, true),
('exponenciales', 'función exponencial', '{"tipo": "función exponencial", "maximo": 6}',
 'Escribe una sola pregunta corta que pida el valor de la función.',
 '["Cambia la x por el número que está dentro del paréntesis de f.", "Primero calcula la potencia.", "Al final, multiplica por el número de adelante."]',
 'Se cambia la x, se calcula la potencia y al final se multiplica.',
 false, true),
('logaritmos', 'valor de un logaritmo', '{"tipo": "valor de un logaritmo", "maximo": 9}',
 'Escribe una sola pregunta corta que pida el valor del logaritmo.',
 '["Un logaritmo pregunta: ¿a qué exponente elevo la base para llegar a este número?", "La base es el número pequeño de abajo.", "Pregúntate cuántas veces se multiplica la base para llegar al resultado."]',
 'El logaritmo es el exponente que necesita la base para llegar al número.',
 false, true),
('logaritmos', 'logaritmo con x', '{"tipo": "logaritmo con x", "maximo": 9}',
 'Escribe una sola pregunta corta que pida el valor de x.',
 '["El resultado del logaritmo es un exponente.", "Escríbelo como potencia: la base elevada a ese exponente da x.", "Calcula la potencia multiplicando la base por sí misma."]',
 'Se escribe como potencia: la base elevada al resultado da x.',
 false, true),
('logaritmos', 'sumar y restar logaritmos', '{"tipo": "sumar y restar logaritmos", "maximo": 6}',
 'Escribe una sola pregunta corta que pida el resultado, usando la palabra cuánto.',
 '["Puedes calcular cada logaritmo por separado.", "Pregúntate cuántas veces se multiplica la base para llegar al resultado.", "Al final, suma o resta los dos exponentes."]',
 'Se calcula cada logaritmo y después se suman o se restan.',
 false, true),
('matrices', 'sumar y restar matrices', '{"tipo": "sumar y restar matrices", "maximo": 9}',
 'Escribe una sola pregunta corta que pida el resultado.',
 '["Una matriz es una tabla de números.", "Junta cada número con el que está en el mismo lugar de la otra matriz.", "Haz las cuatro cuentas, una por cada casilla."]',
 'Se suman o se restan los números que están en el mismo lugar.',
 false, true),
('matrices', 'número por matriz', '{"tipo": "número por matriz", "maximo": 9}',
 'Escribe una sola pregunta corta que pida el resultado.',
 '["El número de afuera multiplica a toda la matriz.", "Multiplica ese número por cada casilla.", "Son cuatro multiplicaciones. No te olvides de la segunda fila."]',
 'El número de afuera multiplica a cada casilla de la matriz.',
 false, true),
('matrices', 'multiplicar matrices', '{"tipo": "multiplicar matrices", "maximo": 5}',
 'Escribe una sola pregunta corta que pida el resultado.',
 '["Aquí no se multiplica casilla por casilla: se usa una fila y una columna.", "Para la primera casilla, usa la primera fila de la izquierda y la primera columna de la derecha.", "Multiplica por parejas y suma los dos resultados. Repite con las otras casillas."]',
 'Cada casilla sale de una fila de la primera matriz y una columna de la segunda.',
 false, true),
('matrices', 'determinante', '{"tipo": "determinante", "maximo": 9}',
 'Escribe una sola pregunta corta que pida el determinante.',
 '["El determinante es un solo número que sale de las dos diagonales.", "Multiplica los números de la diagonal que baja hacia la derecha.", "Multiplica la otra diagonal y réstala de la primera."]',
 'Se multiplica cada diagonal y se resta la segunda de la primera.',
 false, true);

-- El repaso usa las mismas pistas de cada tema.
INSERT INTO plantillas
    (tema, nombre, parametros, instrucciones, pistas, explicacion, requiere_revision, provisional)
SELECT 'repaso', r.nombre, jsonb_build_object('tipo', r.tipo, 'maximo', r.maximo),
       p.instrucciones, p.pistas, p.explicacion, false, true
  FROM plantillas p JOIN (VALUES
    ('repaso de factorización', 'trinomio', 9),
    ('repaso de sistemas', 'sistema por reducción', 8),
    ('repaso de cuadráticas', 'cuadrática completa', 9),
    ('repaso de funciones', 'pendiente de una recta', 10),
    ('repaso de inecuaciones', 'inecuación de dos pasos', 8),
    ('repaso de exponenciales', 'exponencial con dos pasos', 9),
    ('repaso de logaritmos', 'sumar y restar logaritmos', 6),
    ('repaso de matrices', 'determinante', 9)
  ) AS r (nombre, tipo, maximo) ON p.nombre = r.tipo
 WHERE p.curso_id IS NULL AND p.historia_id IS NULL;
