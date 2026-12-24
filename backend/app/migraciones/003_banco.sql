-- Parte 3 de la fase 3: plantillas y banco de ejercicios.

CREATE TABLE plantillas (
    id                BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    -- Sin curso (NULL) = estructura base: la usan los cursos sin plantillas propias
    -- y quienes estudian sin tutor.
    curso_id          BIGINT REFERENCES cursos (id),
    tema              TEXT NOT NULL,
    nombre            TEXT NOT NULL,
    parametros        JSONB NOT NULL,   -- operación, rango de números y formato
    instrucciones     TEXT NOT NULL,    -- qué debe redactar la IA
    pistas            JSONB NOT NULL,   -- de la más suave a la más directa
    explicacion       TEXT NOT NULL,
    -- true: una persona debe leer cada ejercicio antes de que llegue al estudiante.
    requiere_revision BOOLEAN NOT NULL,
    -- true: la inventamos nosotros mientras el ingeniero define la estructura base.
    provisional       BOOLEAN NOT NULL,
    activa            BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE ejercicios (
    id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    plantilla_id BIGINT NOT NULL REFERENCES plantillas (id),
    expresion    TEXT NOT NULL,         -- la que comprobó SymPy, por ejemplo 3 + (-5)
    enunciado    TEXT NOT NULL,
    opciones     JSONB NOT NULL,
    respuesta    INTEGER NOT NULL,
    explicacion  TEXT NOT NULL,
    modelo       TEXT NOT NULL,         -- qué modelo de IA lo redactó
    -- Aquí solo entran ejercicios que ya pasaron SymPy.
    estado       TEXT NOT NULL CHECK (estado IN ('disponible', 'por_revisar', 'descartado')),
    creado_en    TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (plantilla_id, expresion)
);

-- Qué ejercicio se mostró a quién, aunque no lo haya respondido.
CREATE TABLE asignaciones (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ejercicio_id  BIGINT NOT NULL REFERENCES ejercicios (id),
    estudiante_id BIGINT NOT NULL REFERENCES estudiantes (usuario_id) ON DELETE CASCADE,
    curso_id      BIGINT REFERENCES cursos (id) ON DELETE SET NULL,
    mostrado_en   TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (estudiante_id, ejercicio_id),
    -- La base de datos impide que un curso repita un ejercicio.
    UNIQUE (curso_id, ejercicio_id)
);

-- ---------- Plantillas base PROVISIONALES del tema Enteros ----------
INSERT INTO plantillas
    (tema, nombre, parametros, instrucciones, pistas, explicacion, requiere_revision, provisional)
VALUES
('enteros', 'suma', '{"operacion": "+", "maximo": 10, "formato": "calculo"}',
 'Escribe una pregunta corta que pida calcular la suma.',
 '["Imagina una recta numérica. Empieza en el primer número.",
   "Si sumas un número positivo, avanza a la derecha. Si sumas uno negativo, avanza a la izquierda.",
   "Cuenta los pasos de uno en uno. El número donde te detienes es la respuesta."]',
 'Sumar un positivo es avanzar a la derecha en la recta. Sumar un negativo es avanzar a la izquierda.',
 false, true),
('enteros', 'resta', '{"operacion": "-", "maximo": 10, "formato": "calculo"}',
 'Escribe una pregunta corta que pida calcular la resta.',
 '["Una resta se puede cambiar por una suma.",
   "Deja igual el primer número. Cambia la resta por suma y cambia el signo del segundo número.",
   "Ahora usa la recta numérica: positivo a la derecha, negativo a la izquierda."]',
 'Restar un número es lo mismo que sumar su opuesto.',
 false, true),
('enteros', 'multiplicacion', '{"operacion": "*", "maximo": 10, "formato": "calculo"}',
 'Escribe una pregunta corta que pida calcular la multiplicación.',
 '["Primero multiplica los números sin mirar los signos.",
   "Ahora mira los signos de los dos números. ¿Son iguales o diferentes?",
   "Signos iguales: el resultado es positivo. Signos diferentes: el resultado es negativo."]',
 'Se multiplican los números sin signo. Signos iguales dan positivo y signos diferentes dan negativo.',
 false, true),
('enteros', 'division', '{"operacion": "/", "maximo": 10, "formato": "calculo"}',
 'Escribe una pregunta corta que pida calcular la división.',
 '["Primero divide los números sin mirar los signos.",
   "Ahora mira los signos de los dos números. ¿Son iguales o diferentes?",
   "Signos iguales: el resultado es positivo. Signos diferentes: el resultado es negativo."]',
 'Se dividen los números sin signo. Signos iguales dan positivo y signos diferentes dan negativo.',
 false, true),
-- SymPy no sabe si una historia tiene sentido: por eso requiere revisión.
('enteros', 'problema', '{"operacion": "+", "maximo": 20, "formato": "historia"}',
 'Escribe una historia corta de la vida diaria (temperatura, dinero, pisos de un edificio o nivel del mar) que se resuelva con esa suma. El número positivo es subir, ganar o recibir. El negativo es bajar, gastar o perder. Termina con una pregunta.',
 '["Busca los dos números de la historia.",
   "Subir, ganar o recibir es positivo. Bajar, gastar o perder es negativo.",
   "Suma los dos números con ayuda de la recta numérica."]',
 'Lo que sube o se gana es positivo. Lo que baja o se gasta es negativo. Después se suman.',
 true, true);
