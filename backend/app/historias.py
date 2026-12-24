"""Rutas de la pantalla Aventura: una historia de 5 escenas con un ejercicio en cada una."""

import random

import psycopg
from fastapi import APIRouter, HTTPException
from psycopg.types.json import Jsonb
from pydantic import BaseModel

from app import aventura
from app.base_de_datos import Conexion
from app.ejercicios import CANDADO_DE_REPARTO, SIN_ADAPTACIONES, Tema, para_la_app
from app.seguridad import EstudianteActual

rutas = APIRouter(tags=["historias"])

IDIOMA = "es"  # todavía no hay historias aprobadas en otros idiomas


class PedidoDeHistoria(BaseModel):
    tema: Tema


@rutas.post("/historias/siguiente", status_code=201)
def pedir_historia(
    pedido: PedidoDeHistoria, estudiante: EstudianteActual, conexion: Conexion
) -> dict:
    """La historia que dejó sin terminar en esa isla o, si no hay, una que no ha vivido."""
    conexion.execute("SELECT pg_advisory_xact_lock(%s)", (CANDADO_DE_REPARTO,))
    pendiente = conexion.execute(
        """SELECT av.id FROM aventuras av
             JOIN historias h ON h.id = av.historia_id
             JOIN plantillas p ON p.historia_id = h.id
             JOIN ejercicios e ON e.plantilla_id = p.id
             JOIN asignaciones a ON a.ejercicio_id = e.id AND a.estudiante_id = av.estudiante_id
            WHERE av.estudiante_id = %s AND h.tema = %s AND a.resuelta_en IS NULL
            ORDER BY av.id LIMIT 1""",
        (estudiante["id"], pedido.tema),
    ).fetchone()
    if pendiente:
        return _mostrar(conexion, pendiente["id"], estudiante["id"])

    historia = conexion.execute(
        """SELECT h.id FROM historias h
            WHERE h.tema = %s AND h.estado = 'disponible'
              AND NOT EXISTS (SELECT 1 FROM aventuras av
                               WHERE av.historia_id = h.id AND av.estudiante_id = %s)
            -- Primero la que menos personas han vivido.
            ORDER BY (SELECT count(*) FROM aventuras av WHERE av.historia_id = h.id), random()
            LIMIT 1""",
        (pedido.tema, estudiante["id"]),
    ).fetchone()
    if historia is None:
        raise HTTPException(404, "Todavía no hay una historia nueva en esta isla.")

    nueva = conexion.execute(
        "INSERT INTO aventuras (estudiante_id, historia_id) VALUES (%s, %s) RETURNING id",
        (estudiante["id"], historia["id"]),
    ).fetchone()
    escenas = conexion.execute(
        "SELECT id, parametros, explicacion FROM plantillas WHERE historia_id = %s ORDER BY escena",
        (historia["id"],),
    ).fetchall()
    for escena in escenas:
        conexion.execute(
            "INSERT INTO asignaciones (ejercicio_id, estudiante_id) VALUES (%s, %s)",
            (_ejercicio_para(conexion, escena), estudiante["id"]),
        )
    return _mostrar(conexion, nueva["id"], estudiante["id"])


@rutas.get("/historias/{aventura_id}")
def ver_historia(aventura_id: int, estudiante: EstudianteActual, conexion: Conexion) -> dict:
    """Para volver a pedirla después de responder, o al abrir otra vez la app."""
    return _mostrar(conexion, aventura_id, estudiante["id"])


def _ejercicio_para(conexion: psycopg.Connection, escena: dict) -> int:
    """Un ejercicio con números que nadie ha recibido en esta escena."""
    paso, objeto = escena["parametros"]["paso"], escena["parametros"]["objeto"]
    usados = conexion.execute(
        """SELECT e.id, e.expresion FROM ejercicios e WHERE e.plantilla_id = %s
            ORDER BY (SELECT count(*) FROM asignaciones a WHERE a.ejercicio_id = e.id), random()""",
        (escena["id"],),
    ).fetchall()
    ya = {fila["expresion"] for fila in usados}
    libres = [e for e in aventura.PASOS[paso].expresiones() if e not in ya]
    if not libres:
        return usados[0]["id"]  # se acabaron las combinaciones: el menos repetido
    expresion = random.choice(libres)
    ejercicio = aventura.crear_ejercicio(paso, objeto, expresion)  # aquí comprueba SymPy
    return conexion.execute(
        """INSERT INTO ejercicios (plantilla_id, expresion, enunciado, opciones, respuesta,
                                   explicacion, modelo, estado, nivel)
           VALUES (%s, %s, %s, %s, %s, %s, 'python', 'disponible', 1) RETURNING id""",
        (escena["id"], expresion, ejercicio["enunciado"], Jsonb(ejercicio["opciones"]),
         ejercicio["respuesta"], f"{escena['explicacion']} {ejercicio['resolucion']}"),
    ).fetchone()["id"]


def _mostrar(conexion: psycopg.Connection, aventura_id: int, estudiante_id: int) -> dict:
    filas = conexion.execute(
        """SELECT h.tema, h.titulo, p.escena, p.parametros, p.pistas, e.expresion, e.enunciado,
                  e.opciones, a.id, a.pistas_usadas, a.resuelta_en
             FROM aventuras av
             JOIN historias h ON h.id = av.historia_id
             JOIN plantillas p ON p.historia_id = h.id
             JOIN ejercicios e ON e.plantilla_id = p.id
             JOIN asignaciones a ON a.ejercicio_id = e.id AND a.estudiante_id = av.estudiante_id
            WHERE av.id = %s AND av.estudiante_id = %s
            ORDER BY p.escena""",
        (aventura_id, estudiante_id),
    ).fetchall()
    if not filas:
        raise HTTPException(404, "No encontramos esa historia.")
    actual = next((f["escena"] for f in filas if f["resuelta_en"] is None), None)
    return {
        "id": aventura_id,
        "tema": filas[0]["tema"],
        "titulo": filas[0]["titulo"],
        "idioma": IDIOMA,
        "escena_actual": actual,  # null = ya terminó las cinco
        "escenas": [
            {
                "numero": f["escena"],
                "resuelta": f["resuelta_en"] is not None,
                **aventura.mostrar_escena(f["parametros"], f["expresion"]),
                # Solo la escena actual lleva ejercicio: van en orden.
                "ejercicio": para_la_app(f["tema"], f, SIN_ADAPTACIONES, IDIOMA)
                if f["escena"] == actual else None,
            }
            for f in filas
        ],
    }
