"""Ruta que entrega ejercicios del banco al estudiante."""

from typing import Literal

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel

from app.banco import TEMAS, generador
from app.base_de_datos import Conexion
from app.contenido import enunciado, solo_en_español
from app.dibujo import dibujar
from app.idiomas import Idioma, traducir
from app.islas import isla_a_la_vista
from app.seguridad import EstudianteActual

rutas = APIRouter(tags=["ejercicios"])

# Número cualquiera que identifica el candado de reparto en PostgreSQL.
CANDADO_DE_REPARTO = 3001


# Qué nivel de ejercicio recibe cada dificultad. None = de los dos.
NIVELES = {"facil": 1, "normal": None, "dificil": 2}
# Para quien estudia por su cuenta. La app aplica además su propia configuración.
SIN_ADAPTACIONES = {"dificultad": "normal", "max_pistas": None, "sin_tiempo": False}


# Solo los temas que ya tienen ejercicios.
Tema = Literal[*TEMAS]


class PedidoDeEjercicio(BaseModel):
    tema: Tema
    # Sin curso = estudia por su cuenta.
    curso_id: int | None = None


@rutas.post("/ejercicios/siguiente", status_code=201)
def pedir_ejercicio(
    pedido: PedidoDeEjercicio, estudiante: EstudianteActual, conexion: Conexion, idioma: Idioma
) -> dict:
    adaptaciones = SIN_ADAPTACIONES
    if pedido.curso_id is not None:
        adaptaciones = conexion.execute(
            """SELECT dificultad, max_pistas, sin_tiempo FROM inscripciones
                WHERE curso_id = %s AND estudiante_id = %s""",
            (pedido.curso_id, estudiante["id"]),
        ).fetchone()
        if adaptaciones is None:
            raise HTTPException(404, "No estás en ese curso.")
        if not isla_a_la_vista(conexion, pedido.curso_id, pedido.tema):
            raise HTTPException(403, "Tu tutor todavía no abre esta isla.")
    nivel = NIVELES[adaptaciones["dificultad"]]

    plantillas = _plantillas_para(conexion, pedido)
    if not plantillas:
        raise HTTPException(404, "Este curso todavía no tiene ese tema.")

    # Reparte de uno en uno: así dos estudiantes a la vez no toman el mismo.
    # El candado se suelta solo al terminar la petición.
    conexion.execute("SELECT pg_advisory_xact_lock(%s)", (CANDADO_DE_REPARTO,))

    # Si dejó uno sin resolver (por ejemplo, cerró la app), sigue con ese.
    pendiente = conexion.execute(
        """SELECT a.id, a.pistas_usadas, e.enunciado, e.expresion, e.opciones, p.pistas,
                  p.parametros
             FROM asignaciones a
             JOIN ejercicios e ON e.id = a.ejercicio_id
             JOIN plantillas p ON p.id = e.plantilla_id
            WHERE a.estudiante_id = %s AND a.resuelta_en IS NULL
              AND a.curso_id IS NOT DISTINCT FROM %s AND p.tema = %s
              AND p.historia_id IS NULL
            ORDER BY a.id LIMIT 1""",
        (estudiante["id"], pedido.curso_id, pedido.tema),
    ).fetchone()
    if pendiente:
        return para_la_app(pedido.tema, pendiente, adaptaciones, idioma)

    ejercicio = _elegir_ejercicio(conexion, estudiante, pedido, plantillas, nivel, idioma)
    if ejercicio is None and pedido.curso_id and _es_privado(conexion, pedido.curso_id):
        # Lo que pidió el tutor todavía se está escribiendo o espera su aprobación. Mientras
        # tanto, el estudiante practica con el banco general.
        general = _plantillas_generales(conexion, pedido.tema)
        if general != plantillas:
            ejercicio = _elegir_ejercicio(conexion, estudiante, pedido, general, nivel, idioma)
    if ejercicio is None:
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
    return para_la_app(
        pedido.tema, ejercicio | {"id": asignacion["id"], "pistas_usadas": 0}, adaptaciones, idioma
    )


def _elegir_ejercicio(
    conexion: Conexion, estudiante: dict, pedido: PedidoDeEjercicio, plantillas: list[dict],
    nivel: int | None, idioma: str,
) -> dict | None:
    """Uno que no haya visto, de esas plantillas. Si no quedan nuevos, pide más al generador."""
    if idioma != "es":
        # Los problemas están solo en español: se evitan si hay otra cosa que dar.
        plantillas = [p for p in plantillas if not solo_en_español(p["parametros"])] or plantillas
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
        SELECT e.id, e.enunciado, e.expresion, e.opciones, p.pistas, p.parametros,
               (SELECT count(*) FROM asignaciones a WHERE a.ejercicio_id = e.id) AS usos,
               -- En un juego ya vio el resultado de esta operación.
               EXISTS (SELECT 1 FROM partidas m
                        WHERE m.estudiante_id = %(estudiante)s AND m.tema = p.tema
                          AND e.expresion = ANY(m.expresiones)) AS jugada
          FROM ejercicios e JOIN plantillas p ON p.id = e.plantilla_id
         WHERE e.plantilla_id = ANY(%(plantillas)s)
           AND e.estado = 'disponible'
           AND (%(nivel)s::int IS NULL OR e.nivel = %(nivel)s)
           AND NOT EXISTS (
               SELECT 1 FROM asignaciones a
                WHERE a.ejercicio_id = e.id
                  AND (a.curso_id = %(curso)s::bigint
                       OR a.estudiante_id IN (SELECT id FROM companeros))
           )
         -- Primero los que nadie ha visto. Repite el de otra persona solo si no queda ninguno.
         ORDER BY jugada, usos, random() LIMIT 1
        """,
        {
            "estudiante": estudiante["id"],
            "curso": pedido.curso_id,
            "nivel": nivel,
            "plantillas": [p["id"] for p in plantillas],
        },
    ).fetchone()

    if ejercicio is None or ejercicio["usos"] > 0 or ejercicio["jugada"]:
        generador.pedir_mas([p["id"] for p in plantillas if not p["requiere_revision"]], nivel)
    return ejercicio


def para_la_app(tema: str, ejercicio: dict, adaptaciones: dict, idioma: str) -> dict:
    # La respuesta correcta NO se envía: la app no debe conocerla antes de tiempo.
    # [:None] deja la lista completa.
    pistas = [traducir(p, idioma) for p in ejercicio["pistas"][: adaptaciones["max_pistas"]]]
    return {
        "id": ejercicio["id"],
        "tema": tema,
        "enunciado": enunciado(ejercicio | {"tema": tema}, idioma),
        "opciones": ejercicio["opciones"],
        # Las escenas de Aventura ya traen su propio dibujo.
        "dibujo": None if "paso" in ejercicio["parametros"]
        else dibujar(tema, ejercicio["expresion"]),
        "pistas_usadas": ejercicio["pistas_usadas"],
        # El texto de las que ya pidió, por si cerró la app.
        "pistas_vistas": pistas[: ejercicio["pistas_usadas"]],
        "pistas_en_total": len(pistas),
        "sin_tiempo": adaptaciones["sin_tiempo"],
    }


CONSULTA_DE_PLANTILLAS = """SELECT id, requiere_revision, parametros FROM plantillas
     WHERE estado = 'activa' AND historia_id IS NULL AND tema = %s
       AND curso_id IS NOT DISTINCT FROM %s ORDER BY id"""


def _es_privado(conexion: Conexion, curso_id: int) -> bool:
    return conexion.execute(
        "SELECT 1 FROM cursos WHERE id = %s AND tipo = 'privado'", (curso_id,)
    ).fetchone() is not None


def _plantillas_generales(conexion: Conexion, tema: str) -> list[dict]:
    return conexion.execute(CONSULTA_DE_PLANTILLAS, (tema, None)).fetchall()


def _plantillas_para(conexion: Conexion, pedido: PedidoDeEjercicio) -> list[dict]:
    """Las del curso, si tiene. Si no, la estructura base (banco general).

    SUPUESTO PROVISIONAL: quien estudia sin tutor usa el banco general.
    Para cambiar esa decisión, se cambia solo esta función.
    """
    if pedido.curso_id is not None:
        del_curso = conexion.execute(
            CONSULTA_DE_PLANTILLAS, (pedido.tema, pedido.curso_id)
        ).fetchall()
        # Los abiertos van aparte del banco general: solo usan sus propias plantillas.
        if del_curso or not _es_privado(conexion, pedido.curso_id):
            return del_curso
    return _plantillas_generales(conexion, pedido.tema)
