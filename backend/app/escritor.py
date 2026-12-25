"""Escribe cada historia para un solo estudiante, de escena en escena.

El hilo del generador (banco.py) llama a escribir_siguiente(). La primera escena se puede leer
apenas está lista; las demás se escriben mientras el estudiante resuelve.
"""

import logging
import random

import httpx
import psycopg
from psycopg.types.json import Jsonb

from app import aventura, contenido
from app.base_de_datos import abrir_conexion
from app.config import configuracion

registro = logging.getLogger("uvicorn.error")

FALLOS_PERMITIDOS = 2  # de Ollama, seguidos


def encargar(
    conexion: psycopg.Connection, estudiante_id: int, tema: str, idioma: str = "es",
    adelantada: bool = False,
) -> int:
    """Anota una historia por escribir. Devuelve el id de la aventura del estudiante."""
    historia = conexion.execute(
        """INSERT INTO historias (tema, modelo, estado, estudiante_id, objeto, pasos, adelantada,
                                  idioma)
           VALUES (%s, %s, 'escribiendo', %s, %s, %s, %s, %s) RETURNING id""",
        (tema, configuracion.ollama_modelo, estudiante_id, random.choice(list(aventura.OBJETOS)),
         Jsonb(aventura.pasos_para(tema)), adelantada, idioma),
    ).fetchone()
    return conexion.execute(
        "INSERT INTO aventuras (estudiante_id, historia_id) VALUES (%s, %s) RETURNING id",
        (estudiante_id, historia["id"]),
    ).fetchone()["id"]


def escribir_siguiente() -> bool:
    """Escribe un título o una escena de la historia más urgente. False si no hay ninguna."""
    with abrir_conexion() as conexion:
        historia = conexion.execute(
            """SELECT h.*, ARRAY(SELECT p.parametros ->> 'narracion' FROM plantillas p
                                  WHERE p.historia_id = h.id ORDER BY p.escena) AS antes,
                      ARRAY(SELECT p.parametros ->> 'lugar' FROM plantillas p
                             WHERE p.historia_id = h.id ORDER BY p.escena) AS visitados
                 FROM historias h
                WHERE h.estado = 'escribiendo' AND h.estudiante_id IS NOT NULL
                -- Primero quien está esperando; entre ellos, quien tiene menos escenas.
                ORDER BY h.adelantada,
                         (SELECT count(*) FROM plantillas p WHERE p.historia_id = h.id), h.id
                LIMIT 1"""
        ).fetchone()
    if historia is None:
        return False
    # Sin conexión abierta mientras la IA escribe, que tarda.
    try:
        if historia["titulo"] is None:
            _escribir_inicio(historia)
        else:
            _escribir_escena(historia)
    except httpx.HTTPError as error:
        registro.warning("Ollama no pudo escribir la historia %s: %s", historia["id"], error)
        _anotar_fallo(historia)
        raise
    return True


def _escribir_inicio(historia: dict) -> None:
    titulo, objetivo = aventura.redactar_inicio(
        historia["pasos"], historia["objeto"], _ya_existe("historias", "titulo"), historia["idioma"])
    with abrir_conexion() as conexion:
        conexion.execute(
            "UPDATE historias SET titulo = %s, objetivo = %s, fallos = 0 WHERE id = %s",
            (titulo, objetivo, historia["id"]),
        )


def _escribir_escena(historia: dict) -> None:
    numero = len(historia["antes"]) + 1
    if historia["fallos"] >= FALLOS_PERMITIDOS:
        # Ya empezó a leerla: se termina con textos fijos en vez de dejarla a medias.
        escena = aventura.escena_de_reserva(
            numero, historia["pasos"][numero - 1], historia["objeto"], historia["idioma"])
    else:
        escena = aventura.redactar_escena(
            numero, historia["pasos"][numero - 1], historia["objeto"], historia["objetivo"],
            historia["antes"], historia["visitados"],
            _ya_existe("plantillas", "parametros ->> 'narracion'"), historia["idioma"])
    with abrir_conexion() as conexion:
        _guardar_escena(conexion, historia, numero, escena)


def _ya_existe(tabla: str, columna: str):
    """Para no contarle a nadie un texto que ya leyó otro."""
    def buscar(texto: str) -> bool:
        with abrir_conexion() as conexion:
            return conexion.execute(
                f"SELECT 1 FROM {tabla} WHERE lower({columna}) = lower(%s) LIMIT 1", (texto,)
            ).fetchone() is not None
    return buscar


def _guardar_escena(
    conexion: psycopg.Connection, historia: dict, numero: int, escena: dict
) -> None:
    sigue = conexion.execute(
        "SELECT 1 FROM historias WHERE id = %s AND estudiante_id = %s AND estado = 'escribiendo'",
        (historia["id"], historia["estudiante_id"]),
    ).fetchone()
    if sigue is None:
        return  # borró su cuenta mientras se escribía
    # Las pistas y la explicación son las de la plantilla base que practica lo mismo.
    plantilla = conexion.execute(
        """INSERT INTO plantillas (tema, nombre, parametros, instrucciones, pistas, explicacion,
                                   requiere_revision, provisional, historia_id, escena)
           SELECT tema, %s, %s, '', pistas, explicacion, false, true, %s, %s
             FROM plantillas WHERE curso_id IS NULL AND historia_id IS NULL AND nombre = %s
           RETURNING id, tema, explicacion""",
        (f"historia {historia['id']}, escena {numero}", Jsonb(escena), historia["id"], numero,
         aventura.PASOS[escena["paso"]].pistas_de),
    ).fetchone()
    expresion = _elegir_numeros(conexion, historia["estudiante_id"], escena["paso"])
    # Aquí comprueba SymPy. Si algo no cuadra, da error y la escena no se guarda.
    ejercicio = aventura.crear_ejercicio(
        escena["paso"], escena["objeto"], expresion, historia["idioma"])
    explicacion = contenido.explicacion({
        "tema": plantilla["tema"], "parametros": {}, "expresion": expresion,
        "explicacion_base": plantilla["explicacion"],
        "explicacion": f"{plantilla['explicacion']} {ejercicio['resolucion']}",
    }, historia["idioma"])
    nuevo = conexion.execute(
        """INSERT INTO ejercicios (plantilla_id, expresion, enunciado, opciones, respuesta,
                                   explicacion, modelo, estado, nivel)
           VALUES (%s, %s, %s, %s, %s, %s, 'python', 'disponible', 1) RETURNING id""",
        (plantilla["id"], expresion, ejercicio["enunciado"], Jsonb(ejercicio["opciones"]),
         ejercicio["respuesta"], explicacion),
    ).fetchone()
    conexion.execute(
        "INSERT INTO asignaciones (ejercicio_id, estudiante_id) VALUES (%s, %s)",
        (nuevo["id"], historia["estudiante_id"]),
    )
    conexion.execute(
        "UPDATE historias SET estado = %s WHERE id = %s",
        ("disponible" if numero == aventura.ESCENAS else "escribiendo", historia["id"]),
    )


def _elegir_numeros(conexion: psycopg.Connection, estudiante_id: int, paso: str) -> str:
    """Unos números que nadie haya tenido en ese tipo de escena o, si no quedan, los menos usados."""
    usos = {
        fila["expresion"]: (fila["suyos"], fila["total"])
        for fila in conexion.execute(
            """SELECT e.expresion, count(*) AS total,
                      count(*) FILTER (WHERE a.estudiante_id = %s) AS suyos
                 FROM ejercicios e JOIN plantillas p ON p.id = e.plantilla_id
                                   JOIN asignaciones a ON a.ejercicio_id = e.id
                WHERE p.parametros ->> 'paso' = %s GROUP BY e.expresion""",
            (estudiante_id, paso),
        )
    }
    posibles = aventura.PASOS[paso].expresiones()
    menos = min(usos.get(e, (0, 0)) for e in posibles)
    return random.choice([e for e in posibles if usos.get(e, (0, 0)) == menos])


def _anotar_fallo(historia: dict) -> None:
    """Sin ninguna escena escrita, la historia se cancela y el estudiante puede pedir otra."""
    with abrir_conexion() as conexion:
        conexion.execute(
            """UPDATE historias SET fallos = fallos + 1,
                      estado = CASE WHEN fallos + 1 >= %s AND NOT EXISTS (
                                        SELECT 1 FROM plantillas p WHERE p.historia_id = historias.id)
                                    THEN 'fallida' ELSE estado END
                WHERE id = %s""",
            (FALLOS_PERMITIDOS, historia["id"]),
        )
