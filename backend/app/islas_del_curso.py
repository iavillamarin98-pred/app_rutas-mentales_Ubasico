"""Rutas del tutor: qué islas tiene su curso privado y cuáles ven ya sus estudiantes.

Quitar o bloquear una isla no borra nada: lo que respondieron sigue en los reportes.
"""

from typing import Literal

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel

from app.banco import TEMAS
from app.base_de_datos import Conexion
from app.cursos import exigir_curso_propio
from app.idiomas import Idioma, traducir
from app.islas import GRADOS, ISLAS
from app.seguridad import TutorActual

rutas = APIRouter(tags=["islas del curso"])

Tema = Literal[*TEMAS]


class EstadoDeIsla(BaseModel):
    desbloqueada: bool


@rutas.get("/cursos/{curso_id}/islas")
def ver_islas(curso_id: int, tutor: TutorActual, conexion: Conexion, idioma: Idioma) -> dict:
    """Todas las que existen, por grado. desbloqueada = null si no está en el curso."""
    exigir_curso_propio(conexion, curso_id, tutor)
    elegidas = conexion.execute(
        "SELECT islas_elegidas FROM cursos WHERE id = %s", (curso_id,)
    ).fetchone()["islas_elegidas"]
    del_curso = {
        fila["tema"]: fila["desbloqueada"] for fila in conexion.execute(
            "SELECT tema, desbloqueada FROM islas_del_curso WHERE curso_id = %s", (curso_id,)
        )
    }
    return {
        # false = curso antiguo: cada estudiante ve las islas de su grado.
        "elegidas": elegidas,
        "grados": [
            {
                "nombre": traducir(GRADOS[grado], idioma),
                "islas": [
                    {"tema": tema, "nombre": traducir(nombre, idioma), "simbolo": simbolo,
                     "desbloqueada": del_curso.get(tema)}
                    for tema, nombre, _, simbolo in islas if tema in TEMAS
                ],
            }
            for grado, islas in ISLAS.items()
        ],
    }


@rutas.put("/cursos/{curso_id}/islas/{tema}", status_code=204)
def poner_isla(
    curso_id: int, tema: Tema, datos: EstadoDeIsla, tutor: TutorActual, conexion: Conexion
) -> None:
    """Agrega la isla, o la bloquea o desbloquea si ya estaba."""
    exigir_curso_propio(conexion, curso_id, tutor)
    conexion.execute(
        """INSERT INTO islas_del_curso (curso_id, tema, desbloqueada) VALUES (%s, %s, %s)
           ON CONFLICT (curso_id, tema) DO UPDATE SET desbloqueada = EXCLUDED.desbloqueada""",
        (curso_id, tema, datos.desbloqueada),
    )
    conexion.execute("UPDATE cursos SET islas_elegidas = true WHERE id = %s", (curso_id,))


@rutas.delete("/cursos/{curso_id}/islas/{tema}", status_code=204)
def quitar_isla(curso_id: int, tema: Tema, tutor: TutorActual, conexion: Conexion) -> None:
    exigir_curso_propio(conexion, curso_id, tutor)
    quitadas = conexion.execute(
        "DELETE FROM islas_del_curso WHERE curso_id = %s AND tema = %s", (curso_id, tema)
    ).rowcount
    if quitadas == 0:
        raise HTTPException(404, "Esa isla no está en este curso.")
