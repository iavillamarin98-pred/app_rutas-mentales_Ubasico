"""El dibujo de una operación: bolsas, manzanas, recta numérica o área.

Sale de la misma expresión que comprueba SymPy, así que siempre coincide con el ejercicio.
x es CUÁNTAS manzanas guarda cada bolsa, no la manzana: 2x son 2 bolsas iguales.
En los sistemas, y es cuántas guarda cada caja.
Antes de responder nunca muestra la respuesta. Con resuelto=True, las bolsas se abren.
"""

import logging
import re

from app import terminos_semejantes
from app.formas import para_mostrar
from app.repaso import tema_de
from app.temas_de_10 import CUADRATICAS
from app.temas_de_1bgu import INECUACIONES
from app.temas_de_2bgu import exponente
from app.temas_por_formas import FACTORIZACION, POLINOMIOS, PRODUCTOS_NOTABLES
from app.verificador import calcular, raices, resolver_ecuacion, resolver_sistema

registro = logging.getLogger("uvicorn.error")

LIMITE_DE_LA_RECTA = 20
PIEZAS = {"x": "bolsa", "y": "caja", "": "manzana"}


def dibujar(tema: str, expresion: str, resuelto: bool = False) -> dict | None:
    """None = esta operación no tiene un dibujo que ayude."""
    try:
        return _dibujar(tema, expresion, resuelto)
    except ValueError:  # sin dibujo, el ejercicio sirve igual
        registro.exception("No se pudo dibujar %s", expresion)
        return None


def _dibujar(tema: str, expresion: str, resuelto: bool) -> dict | None:
    if tema == "repaso":
        tema = tema_de(expresion)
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
    if tema == "sistemas":
        return _sistema(expresion, resuelto)
    if tema == "cuadraticas":
        return _cuadrado(expresion, resuelto)
    if tema == "funciones" and expresion.startswith("("):
        return {"tipo": "plano", "puntos": [
            [int(n) for n in re.findall(r"\d+", punto)] for punto in expresion.split(" ; ")]}
    if tema == "inecuaciones":
        return _inecuacion(expresion, resuelto)
    if tema in ("exponenciales", "logaritmos"):
        return _potencias(expresion, resuelto)
    return None  # en Lenguaje algebraico, el dibujo sería la traducción que se pregunta


def _expresion(formula: str, x: int | None = None) -> dict:
    return {"tipo": "expresion", "terminos": _terminos(formula, x)}


def _terminos(formula: str, x: int | None, y: int | None = None) -> list[dict]:
    """'3*x - 2' -> 3 bolsas y 2 manzanas que se quitan."""
    terminos = []
    for signo, parte in re.findall(r"(?:^|([+-]) )(\d+\*[xy]|\d+|[xy])", formula):
        letra = parte[-1] if parte[-1] in "xy" else ""
        numero = parte.rstrip("*xy")
        terminos.append({
            "cantidad": int(numero or 1), "pieza": PIEZAS[letra],
            "contenido": {"x": x, "y": y}.get(letra), "resta": signo == "-",
        })
    return terminos


def _sistema(sistema: str, resuelto: bool) -> dict:
    """Dos balanzas con las mismas bolsas (x) y cajas (y)."""
    valores = resolver_sistema(sistema) if resuelto else {"x": None, "y": None}
    balanzas = []
    for ecuacion in sistema.split(" ; "):
        izquierda, derecha = ecuacion.split(" = ")
        balanzas.append({"izquierda": _terminos(izquierda, valores["x"], valores["y"]),
                         "derecha": _terminos(derecha, valores["x"], valores["y"])})
    return {"tipo": "sistema", "ecuaciones": balanzas}


def _cuadrado(ecuacion: str, resuelto: bool) -> dict | None:
    """x^2 = 25 es un cuadrado de área 25: ¿cuánto mide su lado?"""
    molde, n = CUADRATICAS.buscar(ecuacion)
    if molde != "x^2 = {c}":
        return None
    lado = str(max(raices(ecuacion))) if resuelto else "x"
    return {"tipo": "area", "ancho": [lado], "alto": [lado], "celdas": [[str(n["c"])]]}


def _inecuacion(inecuacion: str, resuelto: bool) -> dict | None:
    """Antes, una balanza inclinada. Al acertar, la parte de la recta que cumple."""
    if resuelto:
        _, signo, numero = INECUACIONES.solucion(inecuacion).split()
        return {"tipo": "semirrecta", "desde": int(numero), "incluido": "=" in signo,
                "hacia": "derecha" if ">" in signo else "izquierda"}
    izquierda, signo, derecha = re.split(r" (>=|<=|>|<) ", inecuacion)
    if "-" in izquierda:
        return None  # no se pueden pesar bolsas negativas
    return {"tipo": "inecuacion", "izquierda": _terminos(izquierda, None), "signo": signo,
            "derecha": _terminos(derecha, None)}


def _potencias(expresion: str, resuelto: bool) -> dict | None:
    """2^x = 8 y log_2(8) son la misma pregunta: ¿cuántas veces se multiplica por 2?"""
    encaja = re.fullmatch(r"(\d+)\^x = (\d+)|log_(\d+)\((\d+)\)", expresion)
    if encaja is None:
        return None
    base, meta = (int(n) for n in encaja.groups() if n)
    veces = exponente(base, meta)
    # Sin resolver solo se ve el comienzo; la app dibuja puntos suspensivos hasta la meta.
    pasos = [base ** n for n in range(veces + 1 if resuelto else 1)]
    return {"tipo": "potencias", "base": base, "pasos": pasos, "meta": meta}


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
