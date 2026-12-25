"""Rutas del estudiante para guardar su personaje, su configuración y ver su avance."""

from typing import Annotated, Literal

import psycopg
from fastapi import APIRouter
from psycopg.types.json import Jsonb
from pydantic import BaseModel, Field

from app.base_de_datos import Conexion
from app.idiomas import Idioma, traducir
from app.islas import GRADOS, Grado, islas_de
from app.juegos import juegos_de
from app.seguridad import EstudianteActual

rutas = APIRouter(tags=["perfil del estudiante"])

Clave = Annotated[str, Field(min_length=1, max_length=30)]
Texto = Annotated[str, Field(max_length=40)]


class CambiosDePerfil(BaseModel):
    """Se envía solo lo que cambia. Cada campo enviado reemplaza al anterior completo."""

    # null = usa su propio avatar en lugar de un personaje.
    companero: Literal["rutin", "sofia", "pitagoras"] | None = None
    grado: Grado = "8egb"
    # La app decide las partes, por ejemplo {"piel": "tono3", "cabello": "rizado"}.
    avatar: Annotated[dict[Clave, Texto], Field(max_length=20)] = {}
    # Por ejemplo {"idioma": "es", "modo_dislexia": true, "tamano_letra": 1.2}.
    configuracion: Annotated[dict[Clave, bool | int | float | Texto], Field(max_length=30)] = {}


class Perfil(BaseModel):
    grado: str
    companero: str | None
    avatar: dict
    configuracion: dict


class AvanceDeIsla(BaseModel):
    tema: str
    nombre: str
    lugar: str
    simbolo: str
    abierta: bool
    resueltos: int
    al_primer_intento: int
    juegos: list[str]


@rutas.patch("/yo/perfil")
def cambiar_mi_perfil(
    datos: CambiosDePerfil, estudiante: EstudianteActual, conexion: Conexion
) -> Perfil:
    # model_fields_set dice qué campos llegaron: así "companero": null no es lo mismo
    # que no enviar companero.
    enviados = datos.model_fields_set
    return conexion.execute(
        """UPDATE estudiantes SET
                  companero = CASE WHEN %(con_companero)s THEN %(companero)s ELSE companero END,
                  grado = coalesce(%(grado)s, grado),
                  avatar = coalesce(%(avatar)s, avatar),
                  configuracion = coalesce(%(configuracion)s, configuracion)
            WHERE usuario_id = %(id)s
        RETURNING grado, companero, avatar, configuracion""",
        {
            "id": estudiante["id"],
            "con_companero": "companero" in enviados,
            "companero": datos.companero,
            "grado": datos.grado if "grado" in enviados else None,
            "avatar": Jsonb(datos.avatar) if "avatar" in enviados else None,
            "configuracion": Jsonb(datos.configuracion) if "configuracion" in enviados else None,
        },
    ).fetchone()


def con_avance(conexion: psycopg.Connection, estudiante_id: int, islas: list[dict]) -> list[dict]:
    """Agrega a cada isla lo que resolvió en ella, por su cuenta y en cursos, y sus juegos."""
    filas = conexion.execute(
        """SELECT p.tema, count(*) AS resueltos,
                  count(*) FILTER (WHERE NOT EXISTS (
                      SELECT 1 FROM intentos t WHERE t.asignacion_id = a.id AND NOT t.correcto
                  )) AS al_primer_intento
             FROM asignaciones a
             JOIN ejercicios e ON e.id = a.ejercicio_id
             JOIN plantillas p ON p.id = e.plantilla_id
            WHERE a.estudiante_id = %s AND a.resuelta_en IS NOT NULL
            GROUP BY p.tema""",
        (estudiante_id,),
    ).fetchall()
    por_tema = {fila["tema"]: fila for fila in filas}
    vacia = {"resueltos": 0, "al_primer_intento": 0}
    return [
        vacia | por_tema.get(isla["tema"], {}) | isla | {"juegos": juegos_de(isla["tema"])}
        for isla in islas
    ]


@rutas.get("/yo/avance")
def ver_mi_avance(
    estudiante: EstudianteActual, conexion: Conexion, idioma: Idioma
) -> list[AvanceDeIsla]:
    """El mapa: las islas de su grado, en orden, con lo que resolvió por su cuenta y en cursos."""
    grado = conexion.execute(
        "SELECT grado FROM estudiantes WHERE usuario_id = %s", (estudiante["id"],)
    ).fetchone()["grado"]
    return con_avance(conexion, estudiante["id"], islas_de(conexion, grado, idioma))


@rutas.get("/grados")
def ver_grados(idioma: Idioma) -> list[dict]:
    """Sin token: la app lo necesita antes de registrarse."""
    return [{"id": grado, "nombre": traducir(nombre, idioma)} for grado, nombre in GRADOS.items()]
