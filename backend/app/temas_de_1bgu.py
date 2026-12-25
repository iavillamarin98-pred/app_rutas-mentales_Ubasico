"""Temas de 1.º de bachillerato: funciones e inecuaciones.

Se guardan así: 'f(4) ; f(x) = 2*x + 3', '(1, 3) ; (4, 9)' y '2*x + 3 >= 11'.
"""

import re

from app.temas_por_formas import Forma, TemaPorFormas, casos, en_latex
from app.verificador import evaluar, pendiente, resolver_ecuacion, resolver_inecuacion

# ---------- Funciones ----------


def _comprobar_funcion(solucion: str, expresion: str) -> bool:
    pedido, datos = expresion.split(" ; ")
    if pedido.startswith("("):
        return int(solucion) == pendiente(pedido, datos)
    formula = datos.removeprefix("f(x) = ")
    if pedido == "f(x) = 0":
        return int(solucion) == resolver_ecuacion(f"{formula} = 0")
    return int(solucion) == evaluar(formula, int(pedido[2:-1]))


def _ver_funcion(expresion: str) -> str:
    """'$f(4)$ si $f(x) = 2x + 3$'. contenido.py traduce el 'si' y el 'y'."""
    pedido, datos = expresion.split(" ; ")
    union = " y " if pedido.startswith("(") else " si "
    return en_latex(pedido) + union + en_latex(datos)


def _cierre_de_funcion(expresion: str, solucion: str) -> str:
    pedido, datos = expresion.split(" ; ")
    if pedido.startswith("("):
        (p, q), (r, s) = (re.findall(r"\d+", punto) for punto in (pedido, datos))
        return f"({s} - {q}) ÷ ({r} - {p}) = {solucion}"
    x = solucion if pedido == "f(x) = 0" else pedido[2:-1]
    valor = "0" if pedido == "f(x) = 0" else solucion
    puesto = f"({x})" if x.startswith("-") else x
    formula = datos.removeprefix("f(x) = ").replace("*x", f" × {puesto}").replace("x", puesto)
    return en_latex(f"f({x}) = {formula} = {valor}")


def inclinacion(p: int, q: int, r: int, s: int) -> int:
    return (s - q) // (r - p)


FUNCIONES = TemaPorFormas(
    pregunta={
        "valor de una función": "¿Cuánto es (expresión)?",
        "cero de una función": "¿Qué valor de x cumple (expresión)?",
        "pendiente de una recta": "¿Cuál es la pendiente de la recta que pasa por (expresión)?",
    },
    raiz="cuánto|valor|pendiente",
    comprobar=_comprobar_funcion, iguales=lambda una, otra: int(una) == int(otra),
    ver_expresion=_ver_funcion, ver_respuesta=str, cierre=_cierre_de_funcion,
    tipos={
        "valor de una función": [Forma(
            "f({k}) ; f(x) = {a}*x + {b}",
            lambda m: casos(k=range(2, m + 1), a=range(2, 7), b=range(1, m + 1)),
            lambda k, a, b: str(a * k + b),
            # Sumar en vez de multiplicar, olvidar el número, multiplicar todo.
            lambda k, a, b: [str(a + k + b), str(a * k), str(a * (k + b)), str(a * k + b + 1),
                             str(a * k + b + 2)],
        ), Forma(
            "f({k}) ; f(x) = {a}*x - {b}",
            lambda m: casos(k=range(2, m + 1), a=range(2, 7), b=range(1, m + 1)),
            lambda k, a, b: str(a * k - b),
            lambda k, a, b: [str(a * k + b), str(a + k - b), str(a * k), str(a * k - b + 1),
                             str(a * k - b + 2)],
        ), Forma(
            "f({k}) ; f(x) = x^2 + {b}",
            lambda m: casos(k=range(2, m + 1), b=range(1, m + 1)),
            lambda k, b: str(k * k + b),
            lambda k, b: [str(2 * k + b), str((k + b) ** 2), str(k * k), str(k * k + b + 1),
                          str(k * k + b + 2)],
        )],
        "cero de una función": [Forma(
            "f(x) = 0 ; f(x) = {a}*x - {d}",
            lambda m: [{"a": a, "d": a * k} for a in range(2, 8) for k in range(1, m + 1)],
            lambda a, d: str(d // a),
            lambda a, d: [str(-d // a), str(d), str(d - a), str(d // a + 1), str(d // a + 2)],
        ), Forma(
            "f(x) = 0 ; f(x) = {a}*x + {d}",
            lambda m: [{"a": a, "d": a * k} for a in range(2, 8) for k in range(1, m + 1)],
            lambda a, d: str(-d // a),
            lambda a, d: [str(d // a), str(-d), str(d), str(-d // a - 1), str(-d // a - 2)],
        )],
        "pendiente de una recta": [Forma(
            "({p}, {q}) ; ({r}, {s})",
            lambda m: [{"p": p, "q": q, "r": r, "s": q + sube * (r - p)}
                       for p in range(0, 5) for r in range(p + 1, 7) for q in range(0, m + 1)
                       for sube in (-3, -2, -1, 1, 2, 3)
                       if 0 <= q + sube * (r - p) <= m],
            lambda p, q, r, s: str(inclinacion(p, q, r, s)),
            # Restar y no dividir, equivocarse de signo.
            lambda p, q, r, s: [str(s - q), str(-inclinacion(p, q, r, s)), str(r - p),
                                str(inclinacion(p, q, r, s) + 1), str(inclinacion(p, q, r, s) + 2),
                                str(inclinacion(p, q, r, s) + 3)],
        )],
    },
)

# ---------- Inecuaciones ----------

SIGNOS = (">", "<", ">=", "<=")
AL_REVES = {">": "<", "<": ">", ">=": "<=", "<=": ">="}
CON_IGUAL = {">": ">=", "<": "<=", ">=": ">", "<=": "<"}


def ver_desigualdad(texto: str) -> str:
    return en_latex(texto.replace(">=", r"\ge").replace("<=", r"\le"))


def _formas(lado: str, todos, numero, da_vuelta: bool = False, otros=lambda **n: []) -> list[Forma]:
    """El mismo molde con cada signo. "numero" es el valor donde cambia la desigualdad."""
    def con(signo: str) -> Forma:
        final = AL_REVES[signo] if da_vuelta else signo

        def confusiones(**n) -> list[str]:
            k = numero(**n)
            return [f"x {AL_REVES[final]} {k}", *(f"x {final} {otro}" for otro in otros(**n)),
                    f"x {CON_IGUAL[final]} {k}", f"x {final} {k + 1}"]
        return Forma(f"{lado} {signo} {{c}}", todos, lambda **n: f"x {final} {numero(**n)}",
                     confusiones)
    return [con(signo) for signo in SIGNOS]


INECUACIONES = TemaPorFormas(
    pregunta="¿Qué valores de x cumplen (expresión)?", raiz="valor",
    comprobar=lambda solucion, inecuacion: (
        resolver_inecuacion(solucion) == resolver_inecuacion(inecuacion)),
    iguales=lambda una, otra: una == otra,
    ver_expresion=ver_desigualdad, ver_respuesta=ver_desigualdad,
    cierre=lambda inecuacion, solucion: (
        f"{ver_desigualdad(inecuacion)}: {ver_desigualdad(solucion)}"),
    tipos={
        "inecuación de un paso": [
            *_formas("x + {b}", lambda m: [{"b": b, "c": b + k} for b in range(1, m + 1)
                                           for k in range(1, m + 1)],
                     lambda b, c: c - b, otros=lambda b, c: [c + b]),
            *_formas("x - {b}", lambda m: [{"b": b, "c": c} for b in range(1, m + 1)
                                           for c in range(1, m + 1)],
                     lambda b, c: c + b, otros=lambda b, c: [c - b]),
            *_formas("{a}*x", lambda m: [{"a": a, "c": a * k} for a in range(2, 8)
                                         for k in range(1, m + 1)],
                     lambda a, c: c // a, otros=lambda a, c: [c - a]),
        ],
        "inecuación de dos pasos": [
            *_formas("{a}*x + {b}", lambda m: [{"a": a, "b": b, "c": a * k + b}
                                               for a in range(2, 6) for b in range(1, m + 1)
                                               for k in range(1, m + 1)],
                     lambda a, b, c: (c - b) // a, otros=lambda a, b, c: [c - b]),
            *_formas("{a}*x - {b}", lambda m: [{"a": a, "b": b, "c": a * k - b}
                                               for a in range(2, 6) for b in range(1, m + 1)
                                               for k in range(1, m + 1) if a * k >= b],
                     lambda a, b, c: (c + b) // a, otros=lambda a, b, c: [c + b]),
        ],
        "inecuación que cambia de signo": [
            *_formas("-{a}*x", lambda m: [{"a": a, "c": a * k} for a in range(2, 8)
                                          for k in range(1, m + 1)],
                     lambda a, c: -c // a, da_vuelta=True, otros=lambda a, c: [c // a]),
            *_formas("{b} - {a}*x", lambda m: [{"a": a, "b": a * k + c, "c": c}
                                               for a in range(2, 6) for k in range(1, m + 1)
                                               for c in range(1, 6)],
                     lambda a, b, c: (b - c) // a, da_vuelta=True,
                     otros=lambda a, b, c: [b - c]),
        ],
    },
)
