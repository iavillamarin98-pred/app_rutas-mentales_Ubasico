"""Los juegos: Memoria, Rompecabezas y Laberinto.

Memoria y Rompecabezas unen 4 operaciones con su resultado. En cada cruce del Laberinto solo un
camino es correcto. Las operaciones las escribe Python y las comprueba SymPy; no interviene la IA, así que salen al instante.
"""

import random
from collections.abc import Callable
from typing import Literal

import psycopg
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel

from app import enteros, terminos_semejantes
from app.banco import TEMAS
from app.base_de_datos import Conexion
from app.ejercicios import Tema
from app.formas import para_mostrar
from app.seguridad import EstudianteActual
from app.temas_por_formas import TemaPorFormas, en_latex
from app.verificador import calcular, equivalentes, resolver_ecuacion

rutas = APIRouter(tags=["juegos"])

PAREJAS = 4
CRUCES, CAMINOS = 3, 3
# PROVISIONAL: el premio y el límite. Sin límite, jugar daría más dracmas que resolver ejercicios.
DRACMAS_POR_PARTIDA = 10
PARTIDAS_CON_PREMIO_AL_DIA = 3  # entre todos los juegos
# Lo que cabe en una carta de media pantalla, contando los signos de LaTeX.
LARGO_MAXIMO = 26


def _de_enteros(expresion: str) -> tuple[str, str]:
    return f"${enteros.para_mostrar(expresion)}$", str(calcular(expresion))


def _de_semejantes(expresion: str) -> tuple[str, str]:
    junta = terminos_semejantes.simplificar(expresion)
    if not equivalentes(junta, expresion):
        raise ValueError("la simplificación de Python no coincide con SymPy")
    return en_latex(expresion), para_mostrar(junta)


def _de_balanza(expresion: str) -> tuple[str, str]:
    return en_latex(expresion), str(resolver_ecuacion(expresion))


def _de_formas(tema: TemaPorFormas) -> Callable[[str], tuple[str, str]]:
    return lambda e: (tema.ver_expresion(e), tema.ver_respuesta(tema.solucion(e)))


# Solo los temas con operaciones cortas. Cada función da (pregunta, respuesta).
TEMAS_CON_JUEGOS = {
    "enteros": _de_enteros, "terminos_semejantes": _de_semejantes, "balanza": _de_balanza,
} | {
    tema: _de_formas(TEMAS[tema]) for tema in (
        "polinomios", "productos_notables", "factorizacion", "cuadraticas", "inecuaciones",
        "exponenciales", "logaritmos")
}


def juegos_de(tema: str) -> list[str]:
    return ["memoria", "rompecabezas", "laberinto"] if tema in TEMAS_CON_JUEGOS else []


class PedidoDeJuego(BaseModel):
    tema: Tema


@rutas.post("/juegos/laberinto", status_code=201)
def empezar_laberinto(
    pedido: PedidoDeJuego, estudiante: EstudianteActual, conexion: Conexion
) -> dict:
    """La app recibe el camino correcto porque avanza sin volver a preguntar."""
    elegidas = _elegir(conexion, estudiante["id"], pedido.tema, CRUCES)
    return {
        "id": _guardar(conexion, estudiante["id"], "laberinto", pedido.tema, elegidas),
        "tema": pedido.tema,
        "cruces": [_cruce(pedido.tema, e, *pareja) for e, pareja in elegidas.items()],
    }


@rutas.post("/juegos/{juego}", status_code=201)
def empezar_parejas(
    juego: Literal["memoria", "rompecabezas"], pedido: PedidoDeJuego,
    estudiante: EstudianteActual, conexion: Conexion,
) -> dict:
    elegidas = _elegir(conexion, estudiante["id"], pedido.tema, PAREJAS)
    return {
        "id": _guardar(conexion, estudiante["id"], juego, pedido.tema, elegidas),
        "tema": pedido.tema,
        "parejas": [{"pregunta": p, "respuesta": r} for p, r in elegidas.values()],
    }


def _guardar(
    conexion: psycopg.Connection, estudiante_id: int, juego: str, tema: str, elegidas: dict
) -> int:
    return conexion.execute(
        """INSERT INTO partidas (estudiante_id, juego, tema, expresiones)
           VALUES (%s, %s, %s, %s) RETURNING id""",
        (estudiante_id, juego, tema, list(elegidas)),
    ).fetchone()["id"]


def _cruce(tema: str, expresion: str, pregunta: str, respuesta: str) -> dict:
    """El resultado y dos errores comunes, los mismos que salen como opciones en los ejercicios."""
    malos = [o for o in TEMAS[tema].crear_opciones(expresion, respuesta) if o != respuesta]
    malos = random.sample(malos, CAMINOS - 1)
    if any(_vale_lo_mismo(tema, malo, respuesta) for malo in malos):
        raise ValueError(f"dos caminos correctos en {expresion}")
    caminos = [respuesta, *malos]
    random.shuffle(caminos)
    return {"pregunta": pregunta, "caminos": caminos, "correcto": caminos.index(respuesta)}


def _vale_lo_mismo(tema: str, uno: str, otro: str) -> bool:
    if tema in ("enteros", "balanza"):
        return int(uno) == int(otro)
    if tema == "terminos_semejantes":
        return equivalentes(uno, otro)
    # En los demás, crear_opciones() ya comprobó cada opción con SymPy.
    return uno == otro


def _elegir(
    conexion: psycopg.Connection, estudiante_id: int, tema: str, cuantas: int
) -> dict[str, tuple[str, str]]:
    """expresión -> (pregunta, respuesta), con todas las respuestas distintas."""
    if tema not in TEMAS_CON_JUEGOS:
        raise HTTPException(404, "Este juego todavía no está en esta isla.")
    pendientes = {f["expresion"] for f in conexion.execute(
        """SELECT e.expresion FROM asignaciones a JOIN ejercicios e ON e.id = a.ejercicio_id
            WHERE a.estudiante_id = %s AND a.resuelta_en IS NULL""", (estudiante_id,))}
    jugadas = {f["expresion"] for f in conexion.execute(
        """SELECT unnest(expresiones) AS expresion FROM partidas
            WHERE estudiante_id = %s AND tema = %s""", (estudiante_id, tema))}
    plantillas = conexion.execute(
        """SELECT parametros FROM plantillas
            WHERE tema = %s AND estado = 'activa' AND curso_id IS NULL AND historia_id IS NULL""",
        (tema,),
    ).fetchall()
    grupos = []
    for plantilla in plantillas:
        # Lo que tiene por resolver nunca sale: aquí vería la respuesta.
        libres = [e for e in TEMAS[tema].expresiones_posibles(plantilla["parametros"])
                  if e not in pendientes]
        random.shuffle(libres)
        # Primero las que no ha visto. sorted() conserva el orden al azar dentro de cada parte.
        grupos.append(iter(sorted(libres, key=lambda e: e in jugadas)))
    random.shuffle(grupos)

    parejas: dict[str, tuple[str, str]] = {}
    while grupos and len(parejas) < cuantas:
        grupo = grupos.pop(0)  # una de cada tipo, por turnos
        for expresion in grupo:
            if " ; " in expresion or expresion in parejas:
                continue
            pregunta, respuesta = TEMAS_CON_JUEGOS[tema](expresion)
            usadas = {r for _, r in parejas.values()}
            if len(pregunta) <= LARGO_MAXIMO and respuesta not in usadas:
                parejas[expresion] = (pregunta, respuesta)
                grupos.append(grupo)
                break
    if len(parejas) < cuantas:
        raise HTTPException(404, "Este juego todavía no está en esta isla.")
    return parejas


@rutas.post("/juegos/{juego}/{partida_id}/terminado")
def terminar(
    juego: Literal["memoria", "rompecabezas", "laberinto"], partida_id: int,
    estudiante: EstudianteActual, conexion: Conexion,
) -> dict:
    """Se cobra una vez por partida. Equivocarse no quita dracmas ni racha."""
    # Se bloquea primero al estudiante: dos partidas a la vez no pueden pasar el límite del día.
    saldo = conexion.execute(
        "SELECT dracmas FROM estudiantes WHERE usuario_id = %s FOR UPDATE", (estudiante["id"],)
    ).fetchone()["dracmas"]
    partida = conexion.execute(
        "SELECT terminada_en FROM partidas"
        " WHERE id = %s AND estudiante_id = %s AND juego = %s",
        (partida_id, estudiante["id"], juego),
    ).fetchone()
    if partida is None:
        raise HTTPException(404, "No encontramos ese juego.")
    if partida["terminada_en"]:
        raise HTTPException(409, "Ya terminaste este juego.")
    premiadas = conexion.execute(
        """SELECT count(*) AS n FROM partidas
            WHERE estudiante_id = %s AND dracmas > 0
              AND (terminada_en AT TIME ZONE 'America/Guayaquil')::date
                  = (now() AT TIME ZONE 'America/Guayaquil')::date""",
        (estudiante["id"],),
    ).fetchone()["n"]
    premio = DRACMAS_POR_PARTIDA if premiadas < PARTIDAS_CON_PREMIO_AL_DIA else 0
    conexion.execute(
        "UPDATE partidas SET terminada_en = now(), dracmas = %s WHERE id = %s",
        (premio, partida_id),
    )
    conexion.execute(
        "UPDATE estudiantes SET dracmas = dracmas + %s WHERE usuario_id = %s",
        (premio, estudiante["id"]),
    )
    return {"cambio_de_dracmas": premio, "dracmas": saldo + premio}
