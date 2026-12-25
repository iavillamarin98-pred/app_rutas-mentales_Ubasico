# Backend (fase 3)

La fase 3 se construye por partes. Cada una se puede probar sola.

| Parte | Qué agrega | Estado |
| --- | --- | --- |
| 1 | Cuentas e inicio de sesión | Hecha |
| 2 | Cursos, códigos de invitación y permiso del estudiante | Hecha |
| 3 | Plantillas provisionales, banco de ejercicios de Enteros (Ollama + SymPy) y cursos abiertos | Hecha |
| 4 | Intentos, dracmas, racha, pistas y tabla de posiciones de los cursos abiertos | Hecha |
| 5 | Reportes y adaptaciones del tutor | Hecha |
| 6 | Tema Lenguaje algebraico | Hecha |
| 7 | Temas Términos semejantes, Valores y Balanza | Hecha |
| 8 | Chat del tutor con la IA por curso | Hecha |
| 9 | Límite de intentos al iniciar sesión | Hecha |
| 10 | Correo y recuperación de la cuenta | Hecha |
| 11 | Perfil del estudiante y avance por isla | Hecha |
| 12 | Código para confirmar el correo al registrarse | Hecha |
| 13 | Reto de dracmas y tienda | Hecha |
| 14 | Historias de la pantalla Aventura | Hecha; se escriben en el momento |
| 15 | Grado escolar e islas de cada grado | Hecha; los seis grados tienen temas |
| 16 | Chat del estudiante | Hecha |
| 17 | Temas de 9.º EGB | Hecha; plantillas provisionales |
| 18 | Español, inglés y portugués | Hecha; falta que alguien revise las traducciones |
| 19 | Dibujo de cada operación | Hecha |
| 20 | Temas de 10.º EGB | Hecha; plantillas provisionales |
| 21 | Temas de 1.º de bachillerato | Hecha; plantillas provisionales |
| 22 | Temas de 2.º de bachillerato y repaso de 3.º | Hecha; plantillas provisionales |
| 23 | Historias en inglés y portugués | Hecha; falta que alguien revise las traducciones |
| 24 | Juegos: Memoria, Rompecabezas y Laberinto | Hecha; premio y límite provisionales |
| 25 | Islas de cada curso, elegidas por el tutor | Hecha |

## Parte 1: cuentas e inicio de sesión

| Archivo | Qué hace |
| --- | --- |
| `app/migraciones/001_cuentas.sql` | Crea las tablas `usuarios`, `estudiantes`, `tutores` y `sesiones` |
| `app/base_de_datos.py` | Abre la conexión y aplica los `.sql` pendientes al arrancar |
| `app/seguridad.py` | Contraseñas, tokens de sesión y permiso para entrar |
| `app/cuentas.py` | Las rutas que usará la app |
| `tests/` | Pruebas automáticas |

| Ruta | Para qué |
| --- | --- |
| `POST /cuentas/estudiantes` | Registrarse con apodo, correo, contraseña y código |
| `POST /cuentas/tutores` | Registrarse con correo, contraseña, rol y código |
| `POST /sesiones` | Iniciar sesión |
| `GET /yo` | Ver la cuenta propia (pide token) |
| `DELETE /sesiones/actual` | Cerrar sesión (pide token) |

Para cambiar las tablas más adelante, no edites `001_cuentas.sql`: crea `002_nombre.sql`.
El backend lo aplica solo la próxima vez que arranca, sin borrar los datos.

## Parte 2: cursos y códigos de invitación

| Archivo | Qué hace |
| --- | --- |
| `app/migraciones/002_cursos.sql` | Crea las tablas `cursos` e `inscripciones` |
| `app/cursos.py` | Las rutas de cursos e invitaciones |
| `app/seguridad.py` | Se agregan `TutorActual` y `EstudianteActual`: quién puede usar cada ruta |

| Ruta | Quién | Para qué |
| --- | --- | --- |
| `POST /cursos` | Tutor | Crear un curso; devuelve su código |
| `GET /cursos` | Tutor | Ver sus cursos y cuántos estudiantes tienen |
| `GET /cursos/{curso_id}/estudiantes` | Tutor | Ver quién está en un curso suyo |
| `DELETE /cursos/{curso_id}/estudiantes/{estudiante_id}` | Tutor | Sacar a un estudiante de su curso |
| `POST /cursos/{curso_id}/codigo` | Tutor | Cambiar un código que se filtró |
| `GET /invitaciones/{codigo}` | Estudiante | Ver el curso y qué verá el tutor, antes de unirse |
| `POST /inscripciones` | Estudiante | Unirse, aceptando el permiso |
| `GET /inscripciones` | Estudiante | Ver los cursos en los que está y los temas de cada uno |
| `DELETE /inscripciones/{curso_id}` | Estudiante | Salir del curso y retirar el permiso |

El QR no necesita una ruta: la app lo dibujará a partir del código.

## Parte 3: banco de ejercicios y cursos abiertos

Python elige los números, la IA redacta el enunciado y calcula la respuesta, y SymPy la
comprueba. Solo se guarda lo que pasa la comprobación.

| Archivo | Qué hace |
| --- | --- |
| `app/migraciones/003_banco.sql` | Tablas `plantillas`, `ejercicios` y `asignaciones`, y las plantillas base provisionales |
| `app/migraciones/004_cursos_abiertos.sql` | Cursos abiertos y el primero: "Reto de Enteros" |
| `app/enteros.py` | Elige los números y arma las 4 opciones |
| `app/ia.py` | El único archivo que pide texto a Ollama |
| `app/verificador.py` | Comprueba cada ejercicio con SymPy |
| `app/banco.py` | Hilo que mantiene el banco lleno, un pedido a la vez |
| `app/ejercicios.py` | Entrega un ejercicio que nadie de su curso haya visto |
| `app/revisar.py` | Para leer y aprobar los problemas con historia del banco |

| Ruta (todas de estudiante) | Para qué |
| --- | --- |
| `POST /ejercicios/siguiente` | Recibir un ejercicio; sin `curso_id` sale del banco general |
| `GET /cursos-abiertos` | Ver los cursos abiertos y qué verán los demás |
| `POST /cursos-abiertos/{curso_id}/inscripcion` | Entrar, aceptando el permiso |

SymPy comprueba el cálculo, pero no sabe si una historia tiene sentido. Por eso los problemas
con historia del banco no llegan a nadie hasta que una persona los aprueba:

```powershell
docker compose exec backend python -m app.revisar
```

`RESERVA_POR_PLANTILLA` (en `.env`, por defecto 10) es cuántos ejercicios sin usar se mantienen
listos por plantilla. Con 0, el backend no usa la IA.

Cada estudiante recibe primero ejercicios que nadie ha visto. Quien estudia por su cuenta solo
recibe uno que ya vio otra persona si no queda ninguno sin estrenar: hay 300 sumas distintas
con números de -10 a 10. En un curso, y para uno mismo, nunca se repiten.

Las plantillas son provisionales: faltan la estructura base del ingeniero y los otros temas.

## Parte 4: respuestas, dracmas y tabla de posiciones

| Archivo | Qué hace |
| --- | --- |
| `app/migraciones/005_intentos.sql` | Tabla `intentos` y datos de pistas en `asignaciones` |
| `app/respuestas.py` | Respuestas, dracmas, pistas y tabla de posiciones |

| Ruta (todas de estudiante) | Para qué |
| --- | --- |
| `POST /ejercicios/{asignacion_id}/respuesta` | Responder; dice si acertó y cuántas dracmas tiene |
| `POST /ejercicios/{asignacion_id}/pista` | Ver la siguiente pista (no cuesta dracmas) |
| `GET /cursos-abiertos/{curso_id}/posiciones` | Ver la tabla, solo si está inscrito |

`asignacion_id` es el `id` que devuelve `POST /ejercicios/siguiente`.

| Qué pasa | Dracmas | Racha |
| --- | --- | --- |
| Acierta al primer intento | +10, o +15 desde el tercer acierto seguido | Sube 1 |
| Se equivoca | −5, sin bajar de 0 | Vuelve a 0 |
| Corrige | Recupera lo que perdió en ese ejercicio | Sigue en 0 |

La tabla cuenta los ejercicios resueltos al primer intento. No muestra los errores de nadie.

## Parte 5: reportes y adaptaciones

| Archivo | Qué hace |
| --- | --- |
| `app/migraciones/006_adaptaciones.sql` | Adaptaciones en `inscripciones` y nivel en `ejercicios` |
| `app/reportes.py` | Reportes y adaptaciones |

| Ruta (todas del tutor del curso) | Para qué |
| --- | --- |
| `GET /cursos/{curso_id}/reporte` | Totales de cada estudiante |
| `GET /cursos/{curso_id}/estudiantes/{estudiante_id}/reporte` | Avance por tema y por tipo de ejercicio |
| `PUT /cursos/{curso_id}/estudiantes/{estudiante_id}/adaptaciones` | Dificultad, número de pistas y modo sin tiempo |

El tutor solo ve lo que el estudiante hizo en ese curso, no lo que practica por su cuenta.
Los reportes y las plantillas traen `nombre_del_tema` en el idioma de la app.

`facil` da números en la mitad baja del rango de cada plantilla (hasta 5 si llega a 10),
`dificil` da los demás y `normal` mezcla los dos. En modo sin tiempo no se guardan los segundos.

## Parte 6: tema Lenguaje algebraico

| Archivo | Qué hace |
| --- | --- |
| `app/migraciones/007_lenguaje_algebraico.sql` | Respuestas como texto y dos plantillas provisionales |
| `app/lenguaje_algebraico.py` | Frases, opciones y verificación del tema |

Python escribe la frase ("al doble de un número se le suma 5"). La IA redacta la pregunta y
traduce la frase por su cuenta. SymPy comprueba que su expresión equivalga a la nuestra.

Las opciones y la respuesta ahora son texto en todos los temas: `"-7"` o `"2x + 5"`.
La app envía de vuelta la opción elegida tal como la recibió.

Para agregar otro tema: un archivo con las mismas funciones, una línea en `TEMAS` (`app/banco.py`),
otra en `PedidoDeEjercicio` (`app/ejercicios.py`) y una migración con sus plantillas.

## Parte 7: Términos semejantes, Valores y Balanza

| Archivo | Tema | Ejemplo | Quién calcula |
| --- | --- | --- | --- |
| `app/terminos_semejantes.py` | `terminos_semejantes` | Simplificar `7x + 8 - 3x` | Python, la IA y SymPy por separado |
| `app/valores.py` | `valores` | Si `x = 5`, cuánto es `4x - 7` | La IA y SymPy |
| `app/balanza.py` | `balanza` | Qué valor de x equilibra `2x - 6 = 2` | La IA y SymPy |

`app/formas.py` tiene lo que comparten los temas con x y `app/migraciones/008_temas_con_x.sql`,
sus seis plantillas provisionales.

## Parte 8: chat del tutor

El tutor escribe lo que quiere. La IA solo elige tipos de ejercicio de una lista y el número
máximo; Python arma la plantilla y los ejemplos. Nada llega al curso hasta que el tutor aprueba.

| Archivo | Qué hace |
| --- | --- |
| `app/migraciones/009_chat.sql` | Tabla `mensajes_chat` y estado de las plantillas |
| `app/chat.py` | Conversación, propuestas y revisión de historias |

| Ruta (todas del tutor del curso) | Para qué |
| --- | --- |
| `POST /cursos/{curso_id}/chat` | Escribir; devuelve propuestas con ejemplos |
| `GET /cursos/{curso_id}/chat` | Ver la conversación |
| `GET /cursos/{curso_id}/plantillas` | Ver las propuestas y las activas |
| `POST .../plantillas/{plantilla_id}/aprobacion` | Aprobar una propuesta |
| `DELETE .../plantillas/{plantilla_id}` | Rechazarla o dejar de usarla |
| `GET /cursos/{curso_id}/por-revisar` | Leer las historias nuevas de su curso |
| `POST .../ejercicios/{ejercicio_id}/revision` | Aceptar o descartar una historia |

Si un curso tiene plantillas propias en un tema, sus estudiantes solo reciben esas en ese tema.
En los demás siguen con el banco general, y también en ese tema mientras no
haya ejercicios aprobados. Los tipos que se pueden pedir están en `CATALOGO`.

## Parte 9: límite de intentos

`app/migraciones/010_limite_de_ingreso.sql` y `iniciar_sesion` en `app/cuentas.py`. Tras 5
contraseñas malas seguidas hay que esperar 1 minuto; tras 10, 5 minutos; desde 15, 15 minutos
cada 5 fallos. Mientras espera, responde 429. Entrar bien borra la cuenta de fallos.

## Parte 10: correo y recuperación de la cuenta

Todos se registran con una cuenta de Gmail (se cambia con `DOMINIOS_DE_CORREO` en el `.env`).
El correo es privado: el tutor y los compañeros solo ven el apodo.

| Archivo | Qué hace |
| --- | --- |
| `app/migraciones/011_recuperacion.sql` | Columna `correo` y tabla `codigos_recuperacion` |
| `app/recuperacion.py` | Pide el código y cambia la contraseña |
| `app/correo.py` | Envía el correo |

| Ruta | Para qué |
| --- | --- |
| `POST /recuperacion` | Pedir un código de 6 cifras; vence en 15 minutos |
| `POST /recuperacion/confirmar` | Cambiar la contraseña con el código |
| `PUT /yo/correo` | Poner o cambiar el correo (pide la contraseña y el código) |

**Modo de prueba.** Si `SMTP_USUARIO` y `SMTP_CLAVE` están vacías, no se envía nada. El código
aparece en los registros:

```powershell
docker compose logs --tail 20 backend
```

**Enviar de verdad.** Hace falta una cuenta de Gmail que envíe los códigos, mejor una solo para la app:

1. Activa la verificación en dos pasos de esa cuenta.
2. Crea una contraseña de aplicación en <https://myaccount.google.com/apppasswords>.
3. En tu `.env`, escribe `SMTP_USUARIO=tu_cuenta@gmail.com` y `SMTP_CLAVE='la clave de 16 letras'`.
4. Ejecuta `docker compose up -d backend`.

La clave va solo en el `.env`, que no se sube a GitHub. No la compartas en ningún chat.

## Parte 11: perfil y avance

En `app/perfil.py`, solo para estudiantes:

| Ruta | Para qué |
| --- | --- |
| `PATCH /yo/perfil` | Guardar `companero`, `avatar`, `configuracion` o `grado`; se envía solo lo que cambia |
| `GET /yo/avance` | Ejercicios resueltos en cada isla, en el orden del mapa |

Cada campo enviado reemplaza al anterior completo. Se leen también en `GET /yo`.

## Parte 12: código al registrarse

Así nadie puede registrarse con el correo de otra persona.

| Archivo | Qué hace |
| --- | --- |
| `app/migraciones/012_codigos_de_correo.sql` | Tabla `codigos_de_correo`; reemplaza a `codigos_recuperacion` |
| `app/codigos.py` | Crea y comprueba los códigos, para registrarse y para recuperar la cuenta |
| `app/cuentas.py` | Ruta nueva y registro con código |

1. `POST /cuentas/codigo` con el correo: llega un código que vence en 15 minutos.
2. `POST /cuentas/estudiantes` o `POST /cuentas/tutores` con los datos y ese `codigo`.

Se envía un código por minuto y cinco al día por correo. Cinco fallos lo anulan. Si el correo
ya tiene cuenta, la app no lo dice: se avisa en el propio correo.

## Parte 13: reto de dracmas y tienda

| Archivo | Qué hace |
| --- | --- |
| `app/migraciones/014_retos.sql` y `app/retos.py` | El reto de sumar las dracmas |
| `app/migraciones/015_tienda.sql` y `app/tienda.py` | Artículos y compras |

| Ruta (todas de estudiante) | Para qué |
| --- | --- |
| `GET /retos/pendiente` | Retomar un reto sin responder |
| `POST /retos/{reto_id}/respuesta` | Enviar el total |
| `GET /tienda` | Ver los artículos y cuáles ya son suyos |
| `POST /tienda/{articulo_id}/compra` | Comprar |

Cada 5 ejercicios resueltos, la respuesta del ejercicio trae un `reto` como `95 + 65`: lo que
tenía más lo que ganó en esos 5. Si acierta gana un 25 % de lo ganado; si falla lo pierde, sin
bajar de 0. Un bloque sin ganancia no tiene reto.

Para vender algo más, agrega una fila en `articulos` con una migración nueva.

## Parte 14: historias

| Archivo | Qué hace |
| --- | --- |
| `app/migraciones/013_historias.sql`, `021_historias_al_momento.sql` | Tablas; cada escena es una plantilla |
| `app/aventura.py` | Piezas que se dibujan, operaciones, lo que se pide a la IA y los controles del texto |
| `app/escritor.py` | Escribe cada historia escena por escena y la guarda |
| `app/historias.py` | Las rutas |

| Ruta (de estudiante) | Para qué |
| --- | --- |
| `POST /historias/siguiente` | Empezar una historia de una isla, o seguir la que dejó a medias |
| `GET /historias/{id}` | Ver si ya hay otra escena, o volver a pedirla después de responder |

La IA escribe cada historia en el momento, para un solo estudiante. `estado` puede ser
`escribiendo`, `lista` o `fallida`. La primera escena se lee apenas está escrita (unos 10 segundos)
y las demás se escriben mientras resuelve. Al llegar a la última, se empieza la siguiente historia.

Nadie lee el texto antes que el estudiante, así que lo revisa el código: sin violencia ni palabras
fuera de lugar, sin cantidades, sin personajes o lugares que no se dibujan y sin repetir lo que ya
leyó otro. Si no pasa, la IA lo escribe otra vez; al tercer fallo se usa un texto fijo. Python
escribe la frase con los números y SymPy comprueba el ejercicio.

## Parte 15: grado escolar

La app sirve de 8.º EGB a 3.º de bachillerato. Se llama `grado` para no confundirlo con los
cursos de los tutores.

| Archivo | Qué hace |
| --- | --- |
| `app/migraciones/016_grados.sql` | Columna `grado`; las cuentas anteriores quedan en 8.º |
| `app/islas.py` | Los grados y las islas de cada uno (reparto provisional) |

| Ruta | Para qué |
| --- | --- |
| `GET /grados` | Lista para la pantalla de registro (sin token) |
| `POST /cuentas/estudiantes` | Acepta `grado`; si no llega, es 8.º |
| `PATCH /yo/perfil` | Cambiar de `grado` |
| `GET /yo/avance` | El mapa del grado: nombre, lugar, símbolo, si está abierta y lo resuelto |

Una isla sin ejercicios aparece cerrada y se abre sola cuando los tenga.

## Parte 16: chat "Pregúntale a Aristóteles"

En `app/asistente.py` y `app/migraciones/017_asistente.sql`:

| Ruta (de estudiante) | Para qué |
| --- | --- |
| `POST /asistente` | Preguntar; con `ejercicio_id` si tiene un ejercicio abierto |
| `GET /asistente` | Ver la conversación |
| `DELETE /asistente` | Borrarla |

- No da resultados: la IA no recibe la respuesta correcta y Python revisa lo que escribe.
- Si alguien cuenta que está mal o en peligro, recibe un texto fijo que le anima a hablar con un
  adulto de confianza. Si escribe datos personales, se le avisa. Ninguno de los dos se guarda.
- Se guardan los últimos 40 mensajes. Ningún tutor los ve.

## Parte 17: temas de 9.º EGB

Polinomios, productos notables y factorización, en `app/temas_por_formas.py` y
`app/migraciones/019_temas_de_9.sql`. Cada tipo de ejercicio es un molde como `(x + {a})^2` con su
solución y sus errores comunes. SymPy comprueba que la solución equivalga a la expresión y que
ninguna otra opción también sea correcta. La IA redacta la pregunta.

Lo que lleva potencias se envía en LaTeX, entre signos `$`: `$x^2 + 6x + 9$`.

## Parte 18: español, inglés y portugués

La app envía el idioma en cada petición con la cabecera `Accept-Language: es`, `en` o `pt`. Sin ella,
todo sale en español.

- `app/idiomas.py`: elige el idioma y traduce. `app/traducciones.py`: cada texto con sus versiones.
- `app/contenido.py`: el enunciado en inglés y portugués es una pregunta fija con la misma expresión
  que comprobó SymPy. No lo traduce la IA.
- El chat responde en el idioma elegido, y las señales de malestar se buscan siempre en los tres.
- Los problemas con historia siguen solo en español. Las historias de Aventura, en la parte 23.

`tests/test_idiomas.py` avisa si falta traducir algún texto. Las traducciones, sobre todo las de
seguridad, las debe revisar una persona que domine cada idioma.

## Parte 19: el dibujo de cada operación

`app/dibujo.py` convierte la expresión del ejercicio en datos que la app dibuja. x es cuántas
manzanas guarda cada bolsa: en `2x + 3x = 15` hay 2 bolsas y 3 bolsas de un lado, y 15 manzanas del
otro. Al acertar llega el mismo dibujo con las bolsas abiertas.

| Tipo | Se usa en |
| --- | --- |
| `expresion` | Términos semejantes, Valores y multiplicación de enteros |
| `ecuacion` | Balanza |
| `recta` | Suma y resta de enteros |
| `area` | Multiplicar polinomios, cuadrado de una suma y factor común |

Si una operación no tiene un dibujo que ayude, `dibujo` es `null`.

## Parte 20: temas de 10.º EGB

Sistemas de dos ecuaciones y ecuaciones cuadráticas, en `app/temas_de_10.py` y
`app/migraciones/022_temas_de_10.sql`. Python elige primero la solución, que siempre es entera, y
arma la ecuación. SymPy la resuelve por su cuenta y comprueba que solo una opción sea correcta.

Un sistema se dibuja como dos balanzas, con bolsas para x y cajas para y. `x^2 = 25` se dibuja como
un cuadrado de área 25.

## Parte 21: temas de 1.º de bachillerato

Funciones (valor, cero y pendiente) e inecuaciones, en `app/temas_de_1bgu.py` y
`app/migraciones/023_temas_de_1bgu.sql`. SymPy resuelve cada inecuación como un conjunto de números
y comprueba que solo una opción sea ese mismo conjunto.

Dibujos: dos puntos en el plano para la pendiente y una balanza inclinada para la inecuación. Al
acertar, la inecuación se ve como una parte de la recta numérica.

## Parte 22: temas de 2.º de bachillerato y repaso de 3.º

Exponenciales, logaritmos y matrices de 2 por 2, en `app/temas_de_2bgu.py`. El repaso, en
`app/repaso.py`, no tiene ejercicios propios: usa los de los temas anteriores. Las plantillas están
en `app/migraciones/024_temas_de_2bgu_y_repaso.sql`.

## Parte 23: historias en inglés y portugués

La historia se escribe en el idioma que tiene la app cuando se pide. A la IA se le habla en ese
idioma y Python pone la frase con los números. Los textos fijos están en
`app/traducciones_de_historias.py`, y los controles de palabras de cada idioma, en `app/aventura.py`.
Si el estudiante cambia de idioma, empieza otra historia; al volver, retoma la que dejó.

## Parte 24: juegos

En `app/juegos.py`, sin IA: las operaciones las escribe Python y las comprueba SymPy.

| Ruta | Qué hace |
| --- | --- |
| `POST /juegos/memoria` y `POST /juegos/rompecabezas` | 4 operaciones con 4 resultados distintos |
| `POST /juegos/laberinto` | 3 cruces con 3 caminos; solo uno es correcto |
| `POST /juegos/{juego}/{id}/terminado` | Suma 10 dracmas, solo en las 3 primeras partidas del día entre todos los juegos |

`GET /yo/avance` dice en `juegos` qué islas los tienen. Las operaciones que salieron en un juego se
evitan después como ejercicio, y nunca sale una que el estudiante tenga por resolver.

## Parte 25: islas de cada curso

Un curso privado nuevo empieza sin islas. El tutor las agrega y abre cuando quiere.

| Archivo | Para qué |
| --- | --- |
| `app/migraciones/028_islas_del_curso.sql` | Tabla `islas_del_curso` y columna `cursos.islas_elegidas` |
| `app/islas_del_curso.py` | Las rutas del tutor |
| `app/islas.py` | `isla_a_la_vista()`: si los estudiantes de un curso pueden practicar un tema |

| Ruta (todas del tutor del curso) | Para qué |
| --- | --- |
| `GET /cursos/{curso_id}/islas` | Todas las islas por grado; `desbloqueada` es `null` si no está en el curso |
| `PUT /cursos/{curso_id}/islas/{tema}` | Agregarla, abrirla o cerrarla: `{"desbloqueada": true}` |
| `DELETE /cursos/{curso_id}/islas/{tema}` | Quitarla; el progreso de los estudiantes se conserva |

- `POST /ejercicios/siguiente` responde 403 si la isla está cerrada. Un ejercicio que el estudiante
  ya tenía abierto sí lo puede terminar.
- `GET /inscripciones` trae en `islas` solo las abiertas.
- Los cursos anteriores tienen `islas_elegidas = false` y siguen mostrando las islas del grado de
  cada estudiante, hasta que su tutor agregue la primera. Los cursos abiertos no cambian.

## Probarlo

Desde la carpeta `aristoteles`, con Docker abierto:

```powershell
docker compose up -d --build
```

Abre <http://localhost:8000/docs> y prueba las rutas con **Try it out**. Para las que piden
token, cópialo de la respuesta del registro y pégalo en el botón **Authorize**.

Pruebas automáticas (usan una base aparte, `aristoteles_pruebas`):

```powershell
docker compose run --rm --build pruebas-backend
```
