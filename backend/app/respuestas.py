"""Rutas para responder un ejercicio, pedir pistas y ver la tabla de posiciones."""

from typing import Annotated

import psycopg
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field

from app.base_de_datos import Conexion
from app.contenido import explicacion
from app.dibujo import dibujar
from app.idiomas import Idioma, traducir
from app.retos import anotar_en_el_bloque
from app.seguridad import EstudianteActual

rutas = APIRouter(tags=["respuestas"])

DRACMAS_POR_ACIERTO = 10
DRACMAS_CON_RACHA = 15      # 10 + 50 %
RACHA_PARA_PREMIO = 3
DRACMAS_POR_ERROR = 5
PUESTOS_EN_LA_TABLA = 10


class Respuesta(BaseModel):
    # El texto de la opción elegida, tal como llegó: "-7" o "2x + 5".
    respuesta: Annotated[str, Field(max_length=120)]
    # Segundos que tardó en ESTE intento, medidos por la app. Se omite en modo sin tiempo.
    segundos: Annotated[int, Field(ge=0, le=86400)] | None = None


def _asignacion_pendiente(
    conexion: psycopg.Connection, asignacion_id: int, estudiante: dict
) -> dict:
    # FOR UPDATE: si llegan dos toques seguidos, el segundo espera al primero.
    # Así nadie gana dracmas dos veces por el mismo ejercicio.
    asignacion = conexion.execute(
        """SELECT a.*, e.respuesta, e.opciones, e.explicacion, e.expresion, p.pistas,
                  p.tema, p.parametros, p.explicacion AS explicacion_base,
                  i.max_pistas, coalesce(i.sin_tiempo, false) AS sin_tiempo
             FROM asignaciones a
             JOIN ejercicios e ON e.id = a.ejercicio_id
             JOIN plantillas p ON p.id = e.plantilla_id
             -- LEFT: sin curso no hay inscripción ni adaptaciones.
             LEFT JOIN inscripciones i ON i.curso_id = a.curso_id
                                      AND i.estudiante_id = a.estudiante_id
            WHERE a.id = %s AND a.estudiante_id = %s
              FOR UPDATE OF a""",
        (asignacion_id, estudiante["id"]),
    ).fetchone()
    if asignacion is None:
        raise HTTPException(404, "No encontramos ese ejercicio.")
    if asignacion["resuelta_en"]:
        raise HTTPException(409, "Ya resolviste este ejercicio.")
    return asignacion


@rutas.post("/ejercicios/{asignacion_id}/respuesta")
def responder(
    asignacion_id: int, datos: Respuesta, estudiante: EstudianteActual, conexion: Conexion,
    idioma: Idioma,
) -> dict:
    asignacion = _asignacion_pendiente(conexion, asignacion_id, estudiante)
    if datos.respuesta not in asignacion["opciones"]:
        raise HTTPException(422, "Esa respuesta no está entre las opciones.")

    correcto = datos.respuesta == asignacion["respuesta"]
    es_primer_intento = conexion.execute(
        "SELECT count(*) AS n FROM intentos WHERE asignacion_id = %s", (asignacion_id,)
    ).fetchone()["n"] == 0
    segundos = None if asignacion["sin_tiempo"] else datos.segundos
    conexion.execute(
        """INSERT INTO intentos (asignacion_id, respuesta, correcto, pistas_usadas, segundos)
           VALUES (%s, %s, %s, %s, %s)""",
        (asignacion_id, datos.respuesta, correcto, asignacion["pistas_usadas"], segundos),
    )

    saldo = conexion.execute(
        "SELECT dracmas, racha FROM estudiantes WHERE usuario_id = %s FOR UPDATE",
        (estudiante["id"],),
    ).fetchone()
    racha = saldo["racha"]

    if not correcto:
        # Nunca baja de 0: si tiene 3, pierde 3.
        cambio = -min(DRACMAS_POR_ERROR, saldo["dracmas"])
        racha = 0
    elif es_primer_intento:
        racha += 1
        cambio = DRACMAS_CON_RACHA if racha >= RACHA_PARA_PREMIO else DRACMAS_POR_ACIERTO
    else:
        # Corrigió: recupera lo que perdió en este ejercicio.
        cambio = asignacion["dracmas_perdidos"]

    conexion.execute(
        "UPDATE estudiantes SET dracmas = dracmas + %s, racha = %s WHERE usuario_id = %s",
        (cambio, racha, estudiante["id"]),
    )
    if correcto:
        conexion.execute(
            "UPDATE asignaciones SET resuelta_en = now() WHERE id = %s", (asignacion_id,)
        )
    else:
        conexion.execute(
            "UPDATE asignaciones SET dracmas_perdidos = dracmas_perdidos + %s WHERE id = %s",
            (-cambio, asignacion_id),
        )

    reto = anotar_en_el_bloque(conexion, estudiante["id"], cambio, resuelto=correcto)

    return {
        "correcto": correcto,
        "mensaje": traducir(
            "¡Muy bien!" if correcto else "Casi. Inténtalo otra vez o pide una pista.", idioma
        ),
        # La explicación incluye el resultado: solo se envía al acertar.
        "explicacion": explicacion(asignacion, idioma) if correcto else None,
        # Al acertar, el mismo dibujo con las bolsas abiertas, para ver por qué funciona.
        "dibujo": dibujar(asignacion["tema"], asignacion["expresion"], resuelto=True)
        if correcto and "paso" not in asignacion["parametros"] else None,
        "cambio_de_dracmas": cambio,
        "dracmas": saldo["dracmas"] + cambio,
        "racha": racha,
        # Cada 5 ejercicios resueltos; si no toca, null. Ojo: "dracmas" ya es el resultado,
        # así que la app muestra el reto antes que el saldo nuevo.
        "reto": reto,
    }


@rutas.post("/ejercicios/{asignacion_id}/pista")
def pedir_pista(
    asignacion_id: int, estudiante: EstudianteActual, conexion: Conexion, idioma: Idioma
) -> dict:
    """Entrega la siguiente pista. Pedir pistas no quita dracmas."""
    asignacion = _asignacion_pendiente(conexion, asignacion_id, estudiante)
    # [:None] deja la lista completa; [:1] deja solo la primera pista.
    pistas = asignacion["pistas"][: asignacion["max_pistas"]]
    usadas = asignacion["pistas_usadas"]
    if usadas >= len(pistas):
        raise HTTPException(409, "Ya viste todas las pistas de este ejercicio.")
    conexion.execute(
        "UPDATE asignaciones SET pistas_usadas = pistas_usadas + 1 WHERE id = %s",
        (asignacion_id,),
    )
    return {
        "numero": usadas + 1,
        "pista": traducir(pistas[usadas], idioma),
        "quedan": len(pistas) - usadas - 1,
    }


@rutas.get("/cursos-abiertos/{curso_id}/posiciones")
def ver_posiciones(curso_id: int, estudiante: EstudianteActual, conexion: Conexion) -> dict:
    """Quién resolvió más ejercicios al primer intento. No muestra errores de nadie."""
    # Solo cursos abiertos: en los privados nadie aceptó aparecer en una tabla.
    inscrito = conexion.execute(
        """SELECT 1 FROM inscripciones i JOIN cursos c ON c.id = i.curso_id
            WHERE c.id = %s AND c.tipo = 'abierto' AND i.estudiante_id = %s""",
        (curso_id, estudiante["id"]),
    ).fetchone()
    if not inscrito:
        raise HTTPException(404, "Entra al curso para ver su tabla.")

    # Parte de las inscripciones: quien sale del curso desaparece de la tabla.
    filas = conexion.execute(
        """
        WITH aciertos AS (
            SELECT i.estudiante_id, count(*) AS bien
              FROM inscripciones i
              JOIN asignaciones a ON a.estudiante_id = i.estudiante_id
                                 AND a.curso_id = i.curso_id
             WHERE i.curso_id = %s AND a.resuelta_en IS NOT NULL
               AND NOT EXISTS (SELECT 1 FROM intentos t
                                WHERE t.asignacion_id = a.id AND NOT t.correcto)
             GROUP BY i.estudiante_id
        ), tabla AS (  -- rank(): si empatan, comparten puesto
            SELECT *, rank() OVER (ORDER BY bien DESC) AS puesto FROM aciertos
        )
        SELECT t.puesto, u.usuario AS apodo, t.bien AS respondidos_bien,
               u.id = %s AS soy_yo
          FROM tabla t JOIN usuarios u ON u.id = t.estudiante_id
         ORDER BY t.puesto, lower(u.usuario)
        """,
        (curso_id, estudiante["id"]),
    ).fetchall()
    return {
        "tabla": filas[:PUESTOS_EN_LA_TABLA],
        # Aunque no esté entre los primeros. null = todavía no tiene aciertos.
        "yo": next((fila for fila in filas if fila["soy_yo"]), None),
    }
