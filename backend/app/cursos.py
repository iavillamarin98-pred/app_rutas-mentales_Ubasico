"""Rutas de cursos: el tutor los crea y el estudiante se une con un código."""

import secrets
from typing import Annotated, Literal

import psycopg
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field, StringConstraints

from app.base_de_datos import Conexion
from app.seguridad import EstudianteActual, TutorActual

rutas = APIRouter(tags=["cursos"])

# Sin 0, O, 1, I ni L, que se confunden al copiar el código a mano.
LETRAS_DEL_CODIGO = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
LARGO_DEL_CODIGO = 6

# La app muestra esta lista antes de que el estudiante acepte unirse.
# Si un reporte nuevo muestra algo más, hay que agregarlo aquí.
QUE_VERA_EL_TUTOR = [
    "Tu apodo",
    "Tus aciertos y errores",
    "Cuántas veces intentas cada ejercicio",
    "Las pistas que usas",
    "El tiempo que practicas",
    "Tu avance en cada tema",
]


class CursoNuevo(BaseModel):
    nombre: Annotated[
        str, StringConstraints(strip_whitespace=True, min_length=1, max_length=60)
    ]


class UnirseACurso(BaseModel):
    codigo: Annotated[str, Field(max_length=20)]
    # Solo se admite true: sin permiso no hay inscripción.
    acepto_permiso: Literal[True]


def _buscar_por_codigo(conexion: psycopg.Connection, codigo: str) -> dict:
    # "abc-234" y "ABC 234" también valen.
    limpio = codigo.upper().replace(" ", "").replace("-", "")
    curso = conexion.execute(
        """SELECT c.id, c.nombre, t.rol AS rol_del_tutor
             FROM cursos c JOIN tutores t ON t.usuario_id = c.tutor_id
            WHERE c.codigo = %s""",
        (limpio,),
    ).fetchone()
    if curso is None:
        raise HTTPException(404, "No encontramos ese código. Revísalo con tu tutor.")
    return curso


# ---------- Tutor ----------


@rutas.post("/cursos", status_code=201)
def crear_curso(datos: CursoNuevo, tutor: TutorActual, conexion: Conexion) -> dict:
    curso = None
    while curso is None:
        codigo = "".join(
            secrets.choice(LETRAS_DEL_CODIGO) for _ in range(LARGO_DEL_CODIGO)
        )
        # Si el código ya existe, no se inserta nada y se prueba con otro.
        curso = conexion.execute(
            """INSERT INTO cursos (tutor_id, nombre, codigo) VALUES (%s, %s, %s)
               ON CONFLICT (codigo) DO NOTHING
               RETURNING id, nombre, codigo""",
            (tutor["id"], datos.nombre, codigo),
        ).fetchone()
    return curso


@rutas.get("/cursos")
def ver_mis_cursos(tutor: TutorActual, conexion: Conexion) -> list[dict]:
    return conexion.execute(
        """SELECT c.id, c.nombre, c.codigo, count(i.estudiante_id) AS estudiantes
             FROM cursos c LEFT JOIN inscripciones i ON i.curso_id = c.id
            WHERE c.tutor_id = %s
            GROUP BY c.id ORDER BY c.id""",
        (tutor["id"],),
    ).fetchall()


@rutas.get("/cursos/{curso_id}/estudiantes")
def ver_estudiantes(curso_id: int, tutor: TutorActual, conexion: Conexion) -> list[dict]:
    # Se busca por curso Y tutor: nadie puede mirar el curso de otra persona.
    es_suyo = conexion.execute(
        "SELECT 1 FROM cursos WHERE id = %s AND tutor_id = %s", (curso_id, tutor["id"])
    ).fetchone()
    if not es_suyo:
        raise HTTPException(404, "No tienes un curso con ese número.")
    return conexion.execute(
        """SELECT u.id, u.usuario AS apodo, i.permiso_aceptado_en AS inscrito_en
             FROM inscripciones i JOIN usuarios u ON u.id = i.estudiante_id
            WHERE i.curso_id = %s ORDER BY lower(u.usuario)""",
        (curso_id,),
    ).fetchall()


# ---------- Estudiante ----------


@rutas.get("/invitaciones/{codigo}")
def ver_invitacion(codigo: str, estudiante: EstudianteActual, conexion: Conexion) -> dict:
    """Lo que la app muestra ANTES de unirse. No inscribe a nadie."""
    curso = _buscar_por_codigo(conexion, codigo)
    return {
        "curso": curso["nombre"],
        "rol_del_tutor": curso["rol_del_tutor"],
        "que_vera_el_tutor": QUE_VERA_EL_TUTOR,
    }


@rutas.post("/inscripciones", status_code=201)
def unirse_a_un_curso(datos: UnirseACurso, estudiante: EstudianteActual, conexion: Conexion) -> dict:
    curso = _buscar_por_codigo(conexion, datos.codigo)
    # Solo agrega una fila: dracmas, racha y avatar quedan como estaban.
    # Si ya estaba inscrito, no pasa nada y se conserva la primera fecha.
    conexion.execute(
        """INSERT INTO inscripciones (curso_id, estudiante_id) VALUES (%s, %s)
           ON CONFLICT DO NOTHING""",
        (curso["id"], estudiante["id"]),
    )
    return {"id": curso["id"], "curso": curso["nombre"]}


@rutas.get("/inscripciones")
def ver_mis_inscripciones(estudiante: EstudianteActual, conexion: Conexion) -> list[dict]:
    return conexion.execute(
        """SELECT c.id, c.nombre AS curso
             FROM inscripciones i JOIN cursos c ON c.id = i.curso_id
            WHERE i.estudiante_id = %s ORDER BY i.permiso_aceptado_en""",
        (estudiante["id"],),
    ).fetchall()
