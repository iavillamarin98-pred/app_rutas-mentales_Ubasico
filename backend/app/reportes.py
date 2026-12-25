"""Rutas del tutor: reportes y adaptaciones de sus estudiantes."""

from typing import Annotated, Literal

import psycopg
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field

from app.base_de_datos import Conexion
from app.cursos import exigir_curso_propio
from app.idiomas import Idioma
from app.islas import nombre_del_tema
from app.seguridad import TutorActual

rutas = APIRouter(tags=["reportes"])

# Una fila por ejercicio mostrado EN ESTE CURSO. Lo que el estudiante practica por su
# cuenta o en otros cursos no aparece: el permiso que aceptó es para este curso.
POR_EJERCICIO = """
    WITH por_ejercicio AS (
        SELECT a.estudiante_id, p.tema, p.nombre AS tipo, a.pistas_usadas,
               a.resuelta_en IS NOT NULL AS resuelto,
               count(t.id) AS intentos,
               count(t.id) FILTER (WHERE NOT t.correcto) AS errores,
               sum(t.segundos) AS segundos
          FROM asignaciones a
          JOIN ejercicios e ON e.id = a.ejercicio_id
          JOIN plantillas p ON p.id = e.plantilla_id
          LEFT JOIN intentos t ON t.asignacion_id = a.id
         WHERE a.curso_id = %(curso)s
         GROUP BY a.id, p.tema, p.nombre
    )
"""

# "x" es la tabla de arriba. coalesce cambia "sin datos" por 0.
TOTALES = """
    count(*) FILTER (WHERE x.resuelto) AS resueltos,
    count(*) FILTER (WHERE x.resuelto AND x.errores = 0) AS al_primer_intento,
    coalesce(sum(x.intentos), 0)::int AS intentos,
    coalesce(sum(x.errores), 0)::int AS errores,
    coalesce(sum(x.pistas_usadas), 0)::int AS pistas_usadas,
    coalesce(sum(x.segundos), 0)::int AS segundos
"""


class Adaptaciones(BaseModel):
    dificultad: Literal["facil", "normal", "dificil"]
    # null = todas las pistas que tenga el ejercicio. 0 = ninguna.
    max_pistas: Annotated[int, Field(ge=0, le=10)] | None
    sin_tiempo: bool


def _exigir_estudiante(
    conexion: psycopg.Connection, curso_id: int, estudiante_id: int
) -> dict:
    fila = conexion.execute(
        """SELECT u.usuario AS apodo, i.dificultad, i.max_pistas, i.sin_tiempo
             FROM inscripciones i JOIN usuarios u ON u.id = i.estudiante_id
            WHERE i.curso_id = %s AND i.estudiante_id = %s""",
        (curso_id, estudiante_id),
    ).fetchone()
    if fila is None:
        raise HTTPException(404, "Ese estudiante no está en ese curso.")
    return fila


@rutas.get("/cursos/{curso_id}/reporte")
def reporte_del_curso(curso_id: int, tutor: TutorActual, conexion: Conexion) -> list[dict]:
    """Una fila por estudiante, también quienes aún no han respondido nada."""
    exigir_curso_propio(conexion, curso_id, tutor)
    return conexion.execute(
        POR_EJERCICIO
        + f"""
        SELECT u.id, u.usuario AS apodo, {TOTALES}
          FROM inscripciones i
          JOIN usuarios u ON u.id = i.estudiante_id
          LEFT JOIN por_ejercicio x ON x.estudiante_id = i.estudiante_id
         WHERE i.curso_id = %(curso)s
         GROUP BY u.id ORDER BY lower(u.usuario)""",
        {"curso": curso_id},
    ).fetchall()


@rutas.get("/cursos/{curso_id}/estudiantes/{estudiante_id}/reporte")
def reporte_del_estudiante(
    curso_id: int, estudiante_id: int, tutor: TutorActual, conexion: Conexion, idioma: Idioma
) -> dict:
    """Avance por tema y por tipo de ejercicio, y sus adaptaciones."""
    exigir_curso_propio(conexion, curso_id, tutor)
    datos = _exigir_estudiante(conexion, curso_id, estudiante_id)
    valores = {"curso": curso_id, "estudiante": estudiante_id}

    def agrupar(columnas: str) -> list[dict]:
        # "columnas" siempre es un texto fijo de este archivo, nunca algo del usuario.
        filas = conexion.execute(
            POR_EJERCICIO
            + f"""SELECT {columnas}, {TOTALES} FROM por_ejercicio x
                   WHERE x.estudiante_id = %(estudiante)s
                   GROUP BY {columnas} ORDER BY {columnas}""",
            valores,
        ).fetchall()
        return [f | {"nombre_del_tema": nombre_del_tema(f["tema"], idioma)} for f in filas]

    return {
        "apodo": datos.pop("apodo"),
        "adaptaciones": datos,
        "por_tema": agrupar("x.tema"),
        "por_tipo": agrupar("x.tema, x.tipo"),
    }


@rutas.put("/cursos/{curso_id}/estudiantes/{estudiante_id}/adaptaciones")
def cambiar_adaptaciones(
    curso_id: int,
    estudiante_id: int,
    datos: Adaptaciones,
    tutor: TutorActual,
    conexion: Conexion,
) -> Adaptaciones:
    """Se aplican desde el siguiente ejercicio; las pistas y el tiempo, de inmediato."""
    exigir_curso_propio(conexion, curso_id, tutor)
    _exigir_estudiante(conexion, curso_id, estudiante_id)
    conexion.execute(
        """UPDATE inscripciones
              SET dificultad = %s, max_pistas = %s, sin_tiempo = %s
            WHERE curso_id = %s AND estudiante_id = %s""",
        (datos.dificultad, datos.max_pistas, datos.sin_tiempo, curso_id, estudiante_id),
    )
    return datos
