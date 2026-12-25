"""Rutas de cursos: el tutor los crea y el estudiante se une con un código."""

import secrets
from typing import Annotated, Literal

import psycopg
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field, StringConstraints

from app.base_de_datos import Conexion
from app.idiomas import Idioma, traducir
from app.islas import ISLAS
from app.perfil import con_avance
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

# Lo mismo para los cursos abiertos, que no tienen tutor pero sí tabla de posiciones.
QUE_VERAN_LOS_DEMAS = [
    "Tu apodo",
    "Cuántos ejercicios respondes bien",
    "Tu puesto en la tabla de este curso",
]


class CursoNuevo(BaseModel):
    nombre: Annotated[
        str, StringConstraints(strip_whitespace=True, min_length=1, max_length=60)
    ]


class UnirseACurso(BaseModel):
    codigo: Annotated[str, Field(max_length=20)]
    # Solo se admite true: sin permiso no hay inscripción.
    acepto_permiso: Literal[True]


class EntrarACursoAbierto(BaseModel):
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


def _codigo_al_azar() -> str:
    return "".join(secrets.choice(LETRAS_DEL_CODIGO) for _ in range(LARGO_DEL_CODIGO))


def exigir_curso_propio(conexion: psycopg.Connection, curso_id: int, tutor: dict) -> None:
    # Se busca por curso Y tutor: nadie puede tocar el curso de otra persona.
    es_suyo = conexion.execute(
        "SELECT 1 FROM cursos WHERE id = %s AND tutor_id = %s", (curso_id, tutor["id"])
    ).fetchone()
    if not es_suyo:
        raise HTTPException(404, "No tienes un curso con ese número.")


def _inscribir(conexion: psycopg.Connection, curso_id: int, estudiante_id: int) -> None:
    # Solo agrega una fila: dracmas, racha y avatar quedan como estaban.
    # Si ya estaba inscrito, no pasa nada y se conserva la primera fecha.
    conexion.execute(
        """INSERT INTO inscripciones (curso_id, estudiante_id) VALUES (%s, %s)
           ON CONFLICT DO NOTHING""",
        (curso_id, estudiante_id),
    )


def _borrar_inscripcion(
    conexion: psycopg.Connection, curso_id: int, estudiante_id: int
) -> None:
    borradas = conexion.execute(
        "DELETE FROM inscripciones WHERE curso_id = %s AND estudiante_id = %s",
        (curso_id, estudiante_id),
    ).rowcount
    if borradas == 0:
        raise HTTPException(404, "Ese estudiante no está en ese curso.")


# ---------- Tutor ----------


@rutas.post("/cursos", status_code=201)
def crear_curso(datos: CursoNuevo, tutor: TutorActual, conexion: Conexion) -> dict:
    curso = None
    while curso is None:
        # Si el código ya existe, no se inserta nada y se prueba con otro.
        curso = conexion.execute(
            """INSERT INTO cursos (tutor_id, nombre, codigo, islas_elegidas)
               VALUES (%s, %s, %s, true)
               ON CONFLICT (codigo) DO NOTHING
               RETURNING id, nombre, codigo""",
            (tutor["id"], datos.nombre, _codigo_al_azar()),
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
    exigir_curso_propio(conexion, curso_id, tutor)
    return conexion.execute(
        """SELECT u.id, u.usuario AS apodo, i.permiso_aceptado_en AS inscrito_en
             FROM inscripciones i JOIN usuarios u ON u.id = i.estudiante_id
            WHERE i.curso_id = %s ORDER BY lower(u.usuario)""",
        (curso_id,),
    ).fetchall()


@rutas.post("/cursos/{curso_id}/codigo")
def cambiar_codigo(curso_id: int, tutor: TutorActual, conexion: Conexion) -> dict:
    """Para cuando el código se filtró. Quienes ya están en el curso siguen dentro."""
    exigir_curso_propio(conexion, curso_id, tutor)
    curso = None
    while curso is None:
        # Si otro curso ya tiene ese código, no cambia nada y se prueba con otro.
        curso = conexion.execute(
            """UPDATE cursos SET codigo = %(codigo)s
                WHERE id = %(id)s
                  AND NOT EXISTS (SELECT 1 FROM cursos WHERE codigo = %(codigo)s)
            RETURNING id, nombre, codigo""",
            {"codigo": _codigo_al_azar(), "id": curso_id},
        ).fetchone()
    return curso


@rutas.delete("/cursos/{curso_id}/estudiantes/{estudiante_id}", status_code=204)
def sacar_estudiante(
    curso_id: int, estudiante_id: int, tutor: TutorActual, conexion: Conexion
) -> None:
    """Lo saca del curso. Su cuenta y su progreso no se borran."""
    exigir_curso_propio(conexion, curso_id, tutor)
    _borrar_inscripcion(conexion, curso_id, estudiante_id)


# ---------- Estudiante ----------


@rutas.get("/invitaciones/{codigo}")
def ver_invitacion(
    codigo: str, estudiante: EstudianteActual, conexion: Conexion, idioma: Idioma
) -> dict:
    """Lo que la app muestra ANTES de unirse. No inscribe a nadie."""
    curso = _buscar_por_codigo(conexion, codigo)
    return {
        "curso": curso["nombre"],
        "rol_del_tutor": curso["rol_del_tutor"],
        "que_vera_el_tutor": [traducir(cosa, idioma) for cosa in QUE_VERA_EL_TUTOR],
    }


@rutas.post("/inscripciones", status_code=201)
def unirse_a_un_curso(datos: UnirseACurso, estudiante: EstudianteActual, conexion: Conexion) -> dict:
    curso = _buscar_por_codigo(conexion, datos.codigo)
    _inscribir(conexion, curso["id"], estudiante["id"])
    return {"id": curso["id"], "curso": curso["nombre"]}


@rutas.get("/cursos-abiertos")
def ver_cursos_abiertos(
    estudiante: EstudianteActual, conexion: Conexion, idioma: Idioma
) -> dict:
    """La lista para elegir, con el aviso que se muestra ANTES de entrar."""
    cursos = conexion.execute(
        """SELECT c.id, c.nombre AS curso,
                  EXISTS (SELECT 1 FROM inscripciones i
                           WHERE i.curso_id = c.id AND i.estudiante_id = %s) AS inscrito
             FROM cursos c WHERE c.tipo = 'abierto' ORDER BY c.id""",
        (estudiante["id"],),
    ).fetchall()
    return {
        "cursos": [c | {"curso": traducir(c["curso"], idioma)} for c in cursos],
        "que_veran_los_demas": [traducir(cosa, idioma) for cosa in QUE_VERAN_LOS_DEMAS],
    }


@rutas.post("/cursos-abiertos/{curso_id}/inscripcion", status_code=201)
def entrar_a_curso_abierto(
    curso_id: int, datos: EntrarACursoAbierto, estudiante: EstudianteActual, conexion: Conexion
) -> dict:
    # Solo busca entre los abiertos: a uno privado no se entra sin código.
    curso = conexion.execute(
        "SELECT id, nombre AS curso FROM cursos WHERE id = %s AND tipo = 'abierto'",
        (curso_id,),
    ).fetchone()
    if curso is None:
        raise HTTPException(404, "No encontramos ese curso abierto.")
    _inscribir(conexion, curso_id, estudiante["id"])
    return curso


@rutas.get("/inscripciones")
def ver_mis_inscripciones(
    estudiante: EstudianteActual, conexion: Conexion, idioma: Idioma
) -> list[dict]:
    """Con los temas que se pueden practicar en cada curso, en el orden del mapa.

    "islas" trae las que el tutor eligió y desbloqueó, aunque sean de otro grado. Es null en
    los cursos abiertos y en los antiguos: ahí la app muestra las del grado del estudiante.
    """
    cursos = conexion.execute(
        """SELECT c.id, c.nombre AS curso, c.tipo, c.islas_elegidas,
                  ARRAY(SELECT i.tema FROM islas_del_curso i
                         WHERE i.curso_id = c.id AND i.desbloqueada) AS a_la_vista,
                  -- Igual que al pedir un ejercicio: en un curso privado, lo que el tutor
                  -- no preparó sale del banco general. Los abiertos usan solo lo suyo.
                  ARRAY(SELECT DISTINCT p.tema FROM plantillas p
                         WHERE p.estado = 'activa' AND p.historia_id IS NULL
                           AND (p.curso_id = c.id
                                OR (p.curso_id IS NULL AND c.tipo = 'privado'))) AS temas
             FROM inscripciones i JOIN cursos c ON c.id = i.curso_id
            WHERE i.estudiante_id = %s ORDER BY i.permiso_aceptado_en""",
        (estudiante["id"],),
    ).fetchall()
    orden = [isla[0] for islas in ISLAS.values() for isla in islas]

    def islas(curso: dict) -> list[dict] | None:
        if not curso["islas_elegidas"]:
            return None
        return con_avance(conexion, estudiante["id"], [
            {"tema": tema, "nombre": traducir(nombre, idioma), "lugar": traducir(lugar, idioma),
             "simbolo": simbolo, "abierta": True}
            for del_grado in ISLAS.values() for tema, nombre, lugar, simbolo in del_grado
            if tema in curso["a_la_vista"]
        ])

    return [
        {
            "id": curso["id"],
            "tipo": curso["tipo"],
            # El nombre de un curso privado lo escribió el tutor: no se traduce.
            "curso": traducir(curso["curso"], idioma) if curso["tipo"] == "abierto"
            else curso["curso"],
            "temas": sorted(
                curso["a_la_vista"] if curso["islas_elegidas"] else curso["temas"], key=orden.index
            ),
            "islas": islas(curso),
        }
        for curso in cursos
    ]


@rutas.delete("/inscripciones/{curso_id}", status_code=204)
def salir_de_un_curso(curso_id: int, estudiante: EstudianteActual, conexion: Conexion) -> None:
    """Retira el permiso: en ese curso ya no lo ven. El progreso se conserva."""
    _borrar_inscripcion(conexion, curso_id, estudiante["id"])
