"""Reto de dracmas: cada 5 ejercicios resueltos, sumar lo que tenía y lo que ganó."""

from typing import Annotated

import psycopg
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field

from app.base_de_datos import Conexion
from app.idiomas import Idioma, traducir
from app.seguridad import EstudianteActual

rutas = APIRouter(tags=["reto de dracmas"])

EJERCICIOS_POR_RETO = 5


class TotalEscrito(BaseModel):
    total: Annotated[int, Field(ge=0, le=10_000_000)]


def anotar_en_el_bloque(
    conexion: psycopg.Connection, estudiante_id: int, cambio: int, resuelto: bool
) -> dict | None:
    """La llama respuestas.py tras cada respuesta. Devuelve el reto si toca uno nuevo."""
    fila = conexion.execute(
        """UPDATE estudiantes
              SET bloque_ganado = bloque_ganado + %s, bloque_resueltos = bloque_resueltos + %s
            WHERE usuario_id = %s
        RETURNING dracmas, bloque_ganado, bloque_resueltos""",
        (cambio, int(resuelto), estudiante_id),
    ).fetchone()
    if not resuelto or fila["bloque_resueltos"] < EJERCICIOS_POR_RETO:
        return None
    if _pendiente(conexion, estudiante_id):
        return None  # primero el que dejó sin responder; este bloque sigue sumando

    conexion.execute(
        "UPDATE estudiantes SET bloque_ganado = 0, bloque_resueltos = 0 WHERE usuario_id = %s",
        (estudiante_id,),
    )
    # Si ya gastó parte en la tienda, no puede haber "ganado" más de lo que tiene.
    ganado = min(fila["bloque_ganado"], fila["dracmas"])
    if ganado <= 0:
        return None
    # El 25 % de lo ganado en el bloque, redondeado: 55 -> 14. Como mínimo 1.
    premio = max(1, (fila["bloque_ganado"] + 2) // 4)
    return _para_la_app(conexion.execute(
        """INSERT INTO retos (estudiante_id, tenia, ganado, premio) VALUES (%s, %s, %s, %s)
           RETURNING *""",
        (estudiante_id, fila["dracmas"] - ganado, ganado, premio),
    ).fetchone())


def _pendiente(conexion: psycopg.Connection, estudiante_id: int) -> dict | None:
    return conexion.execute(
        "SELECT * FROM retos WHERE estudiante_id = %s AND respondido_en IS NULL", (estudiante_id,)
    ).fetchone()


def _para_la_app(reto: dict) -> dict:
    # Sin el resultado: el estudiante lo calcula.
    return {
        "id": reto["id"],
        "cuenta": f"{reto['tenia']} + {reto['ganado']}",
        "premio": reto["premio"],
    }


@rutas.get("/retos/pendiente")
def ver_reto_pendiente(estudiante: EstudianteActual, conexion: Conexion) -> dict:
    """Para retomarlo si cerró la app. "reto" es null si no hay ninguno."""
    reto = _pendiente(conexion, estudiante["id"])
    return {"reto": _para_la_app(reto) if reto else None}


@rutas.post("/retos/{reto_id}/respuesta")
def responder_reto(
    reto_id: int, datos: TotalEscrito, estudiante: EstudianteActual, conexion: Conexion,
    idioma: Idioma,
) -> dict:
    # Primero el saldo y luego el reto, en el mismo orden que al responder un ejercicio.
    # FOR UPDATE: dos toques seguidos no cobran dos veces.
    saldo = conexion.execute(
        "SELECT dracmas FROM estudiantes WHERE usuario_id = %s FOR UPDATE", (estudiante["id"],)
    ).fetchone()["dracmas"]
    reto = conexion.execute(
        "SELECT * FROM retos WHERE id = %s AND estudiante_id = %s", (reto_id, estudiante["id"])
    ).fetchone()
    if reto is None:
        raise HTTPException(404, "No encontramos ese reto.")
    if reto["respondido_en"]:
        raise HTTPException(409, "Ya respondiste este reto.")

    total = reto["tenia"] + reto["ganado"]
    correcto = datos.total == total
    # Nunca baja de 0.
    cambio = reto["premio"] if correcto else -min(reto["premio"], saldo)
    conexion.execute(
        "UPDATE retos SET respuesta = %s, correcto = %s, respondido_en = now() WHERE id = %s",
        (datos.total, correcto, reto_id),
    )
    conexion.execute(
        "UPDATE estudiantes SET dracmas = dracmas + %s WHERE usuario_id = %s",
        (cambio, estudiante["id"]),
    )
    cuenta = f"{reto['tenia']} + {reto['ganado']} = {total}"
    return {
        "correcto": correcto,
        "mensaje": traducir(
            "¡Muy bien! {cuenta}." if correcto else "Casi. {cuenta}. La próxima te saldrá.",
            idioma, cuenta=cuenta,
        ),
        "cambio_de_dracmas": cambio,
        "dracmas": saldo + cambio,
    }
