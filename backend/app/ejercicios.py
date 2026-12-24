"""Ruta que entrega ejercicios del banco al estudiante."""

from typing import Literal

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel

from app.banco import generador
from app.base_de_datos import Conexion
from app.seguridad import EstudianteActual

rutas = APIRouter(tags=["ejercicios"])

# Número cualquiera que identifica el candado de reparto en PostgreSQL.
CANDADO_DE_REPARTO = 3001


class PedidoDeEjercicio(BaseModel):
    # Los demás temas se agregan aquí cuando tengan plantillas.
    tema: Literal["enteros"]
    # Sin curso = estudia por su cuenta.
    curso_id: int | None = None


@rutas.post("/ejercicios/siguiente", status_code=201)
def pedir_ejercicio(
    pedido: PedidoDeEjercicio, estudiante: EstudianteActual, conexion: Conexion
) -> dict:
    if pedido.curso_id is not None:
        inscrito = conexion.execute(
            "SELECT 1 FROM inscripciones WHERE curso_id = %s AND estudiante_id = %s",
            (pedido.curso_id, estudiante["id"]),
        ).fetchone()
        if not inscrito:
            raise HTTPException(404, "No estás en ese curso.")

    plantillas = _plantillas_para(conexion, pedido)

    # Reparte de uno en uno: dos estudiantes a la vez no pueden recibir el mismo.
    # El candado se suelta solo al terminar la petición.
    conexion.execute("SELECT pg_advisory_xact_lock(%s)", (CANDADO_DE_REPARTO,))

    # Si dejó uno sin resolver (por ejemplo, cerró la app), sigue con ese.
    pendiente = conexion.execute(
        """SELECT a.id, a.pistas_usadas, e.enunciado, e.opciones
             FROM asignaciones a
             JOIN ejercicios e ON e.id = a.ejercicio_id
             JOIN plantillas p ON p.id = e.plantilla_id
            WHERE a.estudiante_id = %s AND a.resuelta_en IS NULL
              AND a.curso_id IS NOT DISTINCT FROM %s AND p.tema = %s
            ORDER BY a.id LIMIT 1""",
        (estudiante["id"], pedido.curso_id, pedido.tema),
    ).fetchone()
    if pendiente:
        return {"tema": pedido.tema, **pendiente}

    ejercicio = conexion.execute(
        """
        WITH companeros AS (  -- él mismo y quienes comparten un curso privado con él
            SELECT %(estudiante)s::bigint AS id
            UNION
            SELECT otro.estudiante_id
              FROM inscripciones mia JOIN inscripciones otro USING (curso_id)
                   JOIN cursos c ON c.id = curso_id AND c.tipo = 'privado'
             WHERE mia.estudiante_id = %(estudiante)s
        )
        SELECT e.id, e.enunciado, e.opciones
          FROM ejercicios e
         WHERE e.plantilla_id = ANY(%(plantillas)s)
           AND e.estado = 'disponible'
           AND NOT EXISTS (
               SELECT 1 FROM asignaciones a
                WHERE a.ejercicio_id = e.id
                  AND (a.curso_id = %(curso)s::bigint
                       OR a.estudiante_id IN (SELECT id FROM companeros))
           )
         ORDER BY random() LIMIT 1
        """,
        {
            "estudiante": estudiante["id"],
            "curso": pedido.curso_id,
            "plantillas": [p["id"] for p in plantillas],
        },
    ).fetchone()

    if ejercicio is None:
        generador.pedir_mas([p["id"] for p in plantillas if not p["requiere_revision"]])
        raise HTTPException(
            503,
            "Aristóteles está preparando más ejercicios. Prueba en un momento.",
            headers={"Retry-After": "10"},
        )

    asignacion = conexion.execute(
        """INSERT INTO asignaciones (ejercicio_id, estudiante_id, curso_id)
           VALUES (%s, %s, %s) RETURNING id""",
        (ejercicio["id"], estudiante["id"], pedido.curso_id),
    ).fetchone()
    # La respuesta correcta NO se envía: la app no debe conocerla antes de tiempo.
    return {
        "tema": pedido.tema,
        "id": asignacion["id"],
        "pistas_usadas": 0,
        "enunciado": ejercicio["enunciado"],
        "opciones": ejercicio["opciones"],
    }


def _plantillas_para(conexion: Conexion, pedido: PedidoDeEjercicio) -> list[dict]:
    """Las del curso, si tiene. Si no, la estructura base (banco general).

    SUPUESTO PROVISIONAL: quien estudia sin tutor usa el banco general.
    Para cambiar esa decisión, se cambia solo esta función.
    """
    consulta = """SELECT id, requiere_revision FROM plantillas
                   WHERE activa AND tema = %s AND curso_id IS NOT DISTINCT FROM %s"""
    del_curso = []
    if pedido.curso_id is not None:
        del_curso = conexion.execute(consulta, (pedido.tema, pedido.curso_id)).fetchall()
    return del_curso or conexion.execute(consulta, (pedido.tema, None)).fetchall()
