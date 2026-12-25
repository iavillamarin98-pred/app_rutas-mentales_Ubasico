"""Los seis grados y las islas de cada uno, en el orden del mapa.

Una isla puede estar aquí antes de tener ejercicios: el mapa la muestra cerrada. Se abre sola
cuando su tema existe en banco.py y hay ejercicios listos.
PROVISIONAL: el reparto de temas por grado lo debe revisar el ingeniero o un docente.
"""

from typing import Literal

import psycopg

from app.idiomas import traducir

GRADOS = {
    "8egb": "8.º EGB",
    "9egb": "9.º EGB",
    "10egb": "10.º EGB",
    "1bgu": "1.º de bachillerato",
    "2bgu": "2.º de bachillerato",
    "3bgu": "3.º de bachillerato",
}
Grado = Literal[*GRADOS]

# grado -> (tema, nombre, lugar, símbolo). El color lo pone la app.
ISLAS = {
    "8egb": [
        ("enteros", "Enteros", "Colina de los signos", "±"),
        ("lenguaje_algebraico", "Lenguaje algebraico", "Bahía de las letras", "x"),
        ("terminos_semejantes", "Términos semejantes", "Valle de las parejas", "2x"),
        ("valores", "Valores", "Mirador de los valores", "#"),
        ("balanza", "Balanza", "La balanza mágica", "="),
    ],
    "9egb": [
        ("polinomios", "Polinomios", "Puerto de los términos", "x²"),
        ("productos_notables", "Productos notables", "Plaza de los cuadrados", "( )²"),
        ("factorizacion", "Factorización", "Taller de las piezas", "a·b"),
    ],
    "10egb": [
        ("sistemas", "Sistemas de ecuaciones", "Cruce de los caminos", "x, y"),
        ("cuadraticas", "Ecuaciones cuadráticas", "Arco del puente", "x²="),
    ],
    "1bgu": [
        ("funciones", "Funciones", "Molino de las funciones", "f(x)"),
        ("inecuaciones", "Inecuaciones", "Orilla de los límites", "<"),
    ],
    "2bgu": [
        ("exponenciales", "Exponenciales", "Volcán de las potencias", "2ˣ"),
        ("logaritmos", "Logaritmos", "Cueva de los logaritmos", "log"),
        ("matrices", "Matrices", "Jardín de las matrices", "[ ]"),
    ],
    "3bgu": [
        ("repaso", "Repaso general", "Faro de la universidad", "★"),
    ],
}


def nombre_del_grado(tema: str) -> str:
    return next(GRADOS[g] for g, islas in ISLAS.items() if tema in [isla[0] for isla in islas])


def nombre_del_tema(tema: str, idioma: str = "es") -> str:
    return traducir(next(i[1] for islas in ISLAS.values() for i in islas if i[0] == tema), idioma)


def isla_a_la_vista(conexion: psycopg.Connection, curso_id: int, tema: str) -> bool:
    """¿Los estudiantes del curso pueden practicar esa isla?

    Los cursos abiertos y los antiguos no tienen islas elegidas: ahí no se bloquea nada.
    """
    return conexion.execute(
        """SELECT NOT c.islas_elegidas OR EXISTS (
                      SELECT 1 FROM islas_del_curso i
                       WHERE i.curso_id = c.id AND i.tema = %s AND i.desbloqueada) AS si
             FROM cursos c WHERE c.id = %s""",
        (tema, curso_id),
    ).fetchone()["si"]


def islas_de(conexion: psycopg.Connection, grado: str, idioma: str = "es") -> list[dict]:
    """Las islas del grado. "abierta" es false mientras no haya ejercicios que entregar."""
    con_ejercicios = {
        fila["tema"] for fila in conexion.execute(
            """SELECT DISTINCT p.tema FROM plantillas p JOIN ejercicios e ON e.plantilla_id = p.id
                WHERE p.curso_id IS NULL AND p.historia_id IS NULL
                  AND p.estado = 'activa' AND e.estado = 'disponible'"""
        )
    }
    return [
        {"tema": tema, "nombre": traducir(nombre, idioma), "lugar": traducir(lugar, idioma),
         "simbolo": simbolo, "abierta": tema in con_ejercicios}
        for tema, nombre, lugar, simbolo in ISLAS[grado]
    ]
