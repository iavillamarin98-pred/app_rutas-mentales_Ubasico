"""Rutas de la pantalla Aventura: una historia de 5 escenas con un ejercicio en cada una.

La IA la escribe en el momento, solo para ese estudiante. La app vuelve a pedirla mientras
"estado" sea "escribiendo".
"""

import psycopg
from fastapi import APIRouter, BackgroundTasks, HTTPException
from pydantic import BaseModel

from app import aventura, escritor
from app.banco import generador
from app.base_de_datos import Conexion
from app.ejercicios import CANDADO_DE_REPARTO, SIN_ADAPTACIONES, Tema, para_la_app
from app.idiomas import Idioma
from app.seguridad import EstudianteActual

rutas = APIRouter(tags=["historias"])


class PedidoDeHistoria(BaseModel):
    tema: Tema


@rutas.post("/historias/siguiente", status_code=201)
def pedir_historia(
    pedido: PedidoDeHistoria, estudiante: EstudianteActual, conexion: Conexion,
    tareas: BackgroundTasks, idioma: Idioma,
) -> dict:
    """La historia que dejó sin terminar en esa isla y en ese idioma o, si no hay, una nueva."""
    if pedido.tema not in aventura.TEMAS_CON_HISTORIA:
        raise HTTPException(404, "Todavía no hay historias en esta isla.")
    conexion.execute("SELECT pg_advisory_xact_lock(%s)", (CANDADO_DE_REPARTO,))
    aventura_id = _sin_terminar(conexion, estudiante["id"], pedido.tema, idioma)
    if aventura_id is None:
        aventura_id = escritor.encargar(conexion, estudiante["id"], pedido.tema, idioma)
    else:
        # Si se estaba escribiendo por adelantado, ahora sí la está esperando.
        conexion.execute(
            """UPDATE historias SET adelantada = false
                WHERE id = (SELECT historia_id FROM aventuras WHERE id = %s)""",
            (aventura_id,),
        )
    # Después de responder, cuando la historia ya está guardada.
    tareas.add_task(generador.despertar)
    return _mostrar(conexion, aventura_id, estudiante["id"])


@rutas.get("/historias/{aventura_id}")
def ver_historia(
    aventura_id: int, estudiante: EstudianteActual, conexion: Conexion, tareas: BackgroundTasks,
    idioma: Idioma,
) -> dict:
    """Para saber si ya hay otra escena, después de responder o al abrir otra vez la app."""
    historia = _mostrar(conexion, aventura_id, estudiante["id"])
    if historia["estado"] == "lista" and historia["escena_actual"] in (aventura.ESCENAS, None):
        # Está terminando: se empieza a escribir la siguiente para que no espere.
        conexion.execute("SELECT pg_advisory_xact_lock(%s)", (CANDADO_DE_REPARTO,))
        if _sin_terminar(
                conexion, estudiante["id"], historia["tema"], idioma, aventura_id) is None:
            escritor.encargar(
                conexion, estudiante["id"], historia["tema"], idioma, adelantada=True)
            tareas.add_task(generador.despertar)
    return historia


def _sin_terminar(
    conexion: psycopg.Connection, estudiante_id: int, tema: str, idioma: str, menos: int = 0
) -> int | None:
    fila = conexion.execute(
        """SELECT av.id FROM aventuras av JOIN historias h ON h.id = av.historia_id
            WHERE av.estudiante_id = %s AND h.tema = %s AND h.idioma = %s AND av.id <> %s
              AND (h.estado = 'escribiendo' OR EXISTS (
                    SELECT 1 FROM plantillas p JOIN ejercicios e ON e.plantilla_id = p.id
                                               JOIN asignaciones a ON a.ejercicio_id = e.id
                     WHERE p.historia_id = h.id AND a.estudiante_id = av.estudiante_id
                       AND a.resuelta_en IS NULL))
            ORDER BY av.id LIMIT 1""",
        (estudiante_id, tema, idioma, menos),
    ).fetchone()
    return fila["id"] if fila else None


ESTADOS = {"escribiendo": "escribiendo", "fallida": "fallida"}  # lo demás es "lista"


def _mostrar(conexion: psycopg.Connection, aventura_id: int, estudiante_id: int) -> dict:
    historia = conexion.execute(
        """SELECT h.tema, h.titulo, h.estado, h.idioma
             FROM aventuras av JOIN historias h ON h.id = av.historia_id
            WHERE av.id = %s AND av.estudiante_id = %s""",
        (aventura_id, estudiante_id),
    ).fetchone()
    if historia is None:
        raise HTTPException(404, "No encontramos esa historia.")
    filas = conexion.execute(
        """SELECT p.escena, p.parametros, p.pistas, e.expresion, e.enunciado,
                  e.opciones, a.id, a.pistas_usadas, a.resuelta_en
             FROM aventuras av
             JOIN plantillas p ON p.historia_id = av.historia_id
             JOIN ejercicios e ON e.plantilla_id = p.id
             JOIN asignaciones a ON a.ejercicio_id = e.id AND a.estudiante_id = av.estudiante_id
            WHERE av.id = %s AND av.estudiante_id = %s
            ORDER BY p.escena""",
        (aventura_id, estudiante_id),
    ).fetchall()
    # La primera sin resolver. Puede ser una que todavía no está escrita.
    actual = next((f["escena"] for f in filas if f["resuelta_en"] is None), len(filas) + 1)
    if actual > aventura.ESCENAS:
        actual = None  # ya terminó las cinco
    return {
        "id": aventura_id,
        "tema": historia["tema"],
        "estado": ESTADOS.get(historia["estado"], "lista"),
        "titulo": historia["titulo"],  # null mientras no se escribe
        "idioma": historia["idioma"],
        "total_escenas": aventura.ESCENAS,
        "escena_actual": actual,
        "escenas": [
            {
                "numero": f["escena"],
                "resuelta": f["resuelta_en"] is not None,
                **aventura.mostrar_escena(f["parametros"], f["expresion"]),
                # Solo la escena actual lleva ejercicio: van en orden.
                "ejercicio": para_la_app(historia["tema"], f, SIN_ADAPTACIONES, historia["idioma"])
                if f["escena"] == actual else None,
            }
            for f in filas
        ],
    }
