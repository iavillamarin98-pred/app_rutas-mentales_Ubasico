# Backend (fase 3)

La fase 3 se construye por partes. Cada una se puede probar sola.

| Parte | Qué agrega | Estado |
| --- | --- | --- |
| 1 | Cuentas e inicio de sesión | Hecha |
| 2 | Cursos, códigos de invitación y permiso del estudiante | Hecha |
| 3 | Plantillas provisionales y banco de ejercicios (Ollama + SymPy) | Pendiente |
| 4 | Intentos, dracmas, racha y pistas | Pendiente |
| 5 | Reportes y adaptaciones del tutor | Pendiente |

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
| `POST /cuentas/estudiantes` | Registrarse con apodo y contraseña |
| `POST /cuentas/tutores` | Registrarse con correo, contraseña y rol |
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
| `GET /inscripciones` | Estudiante | Ver los cursos en los que está |
| `DELETE /inscripciones/{curso_id}` | Estudiante | Salir del curso y retirar el permiso |

El QR no necesita una ruta: la app lo dibujará a partir del código.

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
