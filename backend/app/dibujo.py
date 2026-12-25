"""El dibujo de una operación: bolsas, manzanas, recta numérica o área.

Sale de la misma expresión que comprueba SymPy, así que siempre coincide con el ejercicio.
x es CUÁNTAS manzanas guarda cada bolsa, no la manzana: 2x son 2 bolsas iguales.
Antes de responder nunca muestra la respuesta. Con resuelto=True, las bolsas se abren.
"""

import logging
import re

from app import terminos_semejantes
from app.formas import para_mostrar
from app.temas_por_formas import FACTORIZACION, POLINOMIOS, PRODUCTOS_NOTABLES
from app.verificador import calcular, resolver_ecuacion

registro = logging.getLogger("uvicorn.error")

LIMITE_DE_LA_RECTA = 20


def dibujar(tema: str, expresion: str, resuelto: bool = False) -> dict | None:
    """None = esta operación no tiene un dibujo que ayude."""
    try:
        return _dibujar(tema, expresion, resuelto)
    except ValueError:  # sin dibujo, el ejercicio sirve igual
        registro.exception("No se pudo dibujar %s", expresion)
        return None


def _dibujar(tema: str, expresion: str, resuelto: bool) -> dict | None:
    if tema == "enteros":
        return _enteros(expresion, resuelto)
    if tema == "terminos_semejantes":
        visible = terminos_semejantes.simplificar(expresion) if resuelto else expresion
        return _expresion(visible)
    if tema == "valores":
        formula, _, x = expresion.partition(" ; x = ")
        return _expresion(formula, int(x))
    if tema == "balanza":
        x = resolver_ecuacion(expresion) if resuelto else None
        izquierda, derecha = expresion.split(" = ")
        return {"tipo": "ecuacion", "izquierda": _terminos(izquierda, x),
                "derecha": _terminos(derecha, x)}
    if tema in ("polinomios", "productos_notables", "factorizacion"):
        return _area(tema, expresion, resuelto)
    return None  # en Lenguaje algebraico, el dibujo sería la traducción que se pregunta


def _expresion(formula: str, x: int | None = None) -> dict:
    return {"tipo": "expresion", "terminos": _terminos(formula, x)}


def _terminos(formula: str, x: int | None) -> list[dict]:
    """'3*x - 2' -> 3 bolsas y 2 manzanas que se quitan."""
    terminos = []
    for signo, parte in re.findall(r"(?:^|([+-]) )(\d+\*x|\d+|x)", formula):
        numero, _, letra = parte.rpartition("*") if "x" in parte else (parte, "", "")
        es_bolsa = letra == "x"
        terminos.append({
            "cantidad": int(numero or 1), "pieza": "bolsa" if es_bolsa else "manzana",
            "contenido": x if es_bolsa else None, "resta": signo == "-",
        })
    return terminos


def _enteros(expresion: str, resuelto: bool) -> dict | None:
    primero, operacion, segundo = expresion.replace("(", "").replace(")", "").split()
    a, b = int(primero), int(segundo)
    if operacion == "*":
        # 3 × (-4) son 3 bolsas de -4. Con -3 bolsas no hay dibujo posible.
        return {"tipo": "expresion", "terminos": [
            {"cantidad": a, "pieza": "bolsa", "contenido": b, "resta": False}]} if a > 0 else None
    if operacion == "/" or max(abs(a), abs(calcular(expresion))) > LIMITE_DE_LA_RECTA:
        return None
    cambio = b if operacion == "+" else -b
    if operacion == "-" and b < 0 and not resuelto:
        cambio = None  # descubrir hacia dónde se va es parte del ejercicio
    return {"tipo": "recta", "inicio": a, "cambio": cambio}


def _area(tema: str, expresion: str, resuelto: bool) -> dict | None:
    """Solo con sumas: un lado negativo no se puede dibujar."""
    modulo = {"polinomios": POLINOMIOS, "productos_notables": PRODUCTOS_NOTABLES,
              "factorizacion": FACTORIZACION}[tema]
    molde, n = modulo.buscar(expresion)
    if molde == "{a}*x*({b}*x + {c})":
        lados = [f"{n['b']}*x", str(n["c"])], [f"{n['a']}*x"]
        celdas = [[f"{n['a'] * n['b']}*x^2", f"{n['a'] * n['c']}*x"]]
    elif molde in ("(x + {a})^2", "({b}*x + {a})^2"):
        a, b = n["a"], n.get("b", 1)
        bx, medio = ("x" if b == 1 else f"{b}*x"), f"{a * b}*x"
        lados = [bx, str(a)], [bx, str(a)]
        celdas = [["x^2" if b == 1 else f"{b * b}*x^2", medio], [medio, str(a * a)]]
    elif molde in ("{a}*x + {d}", "{a}*x^2 + {d}*x"):
        a, d = n["a"], n["d"]
        cuadrado = "^2" in molde
        lados = ["x", str(d // a)], [f"{a}*x" if cuadrado else str(a)]
        celdas = [[f"{a}*x^2", f"{d}*x"] if cuadrado else [f"{a}*x", str(d)]]
    else:
        return None
    # Al factorizar se ven las partes y se buscan los lados; en lo demás, al revés.
    ver_lados = resuelto or tema != "factorizacion"
    ver_celdas = resuelto or tema == "factorizacion"
    ancho, alto = lados
    return {
        "tipo": "area",
        "ancho": [para_mostrar(t) for t in ancho] if ver_lados else None,
        "alto": [para_mostrar(t) for t in alto] if ver_lados else None,
        "celdas": [[para_mostrar(t) for t in fila] for fila in celdas] if ver_celdas else None,
    }
