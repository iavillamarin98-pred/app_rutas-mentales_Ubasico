"""Temas de 10.º EGB: sistemas de dos ecuaciones y ecuaciones cuadráticas.

Un sistema se escribe 'x + y = 8 ; x - y = 2' y su solución 'x = 5, y = 3'.
Las soluciones siempre son enteras: Python elige primero la solución y después la ecuación.
"""

from app.formas import para_mostrar
from app.temas_por_formas import Forma, TemaPorFormas, casos, dos_numeros, en_latex, raiz
from app.verificador import raices, resolver_sistema

# ---------- Sistemas ----------


def leer_valores(texto: str) -> list[tuple[str, int]]:
    """'x = 5, y = 3' -> [('x', 5), ('y', 3)]"""
    return [(parte.split(" = ")[0], int(parte.split(" = ")[1])) for parte in texto.split(", ")]


def _par(x: int, y: int) -> str:
    return f"x = {x}, y = {y}"


def _ver_sistema(sistema: str) -> str:
    return para_mostrar(sistema).replace(" ; ", ", ")


def _comprobar_en_el_sistema(sistema: str, solucion: str) -> str:
    """'x = 5, y = 3: 5 + 3 = 8, 5 - 3 = 2'"""
    con_numeros = sistema
    for letra, valor in leer_valores(solucion):
        con_numeros = con_numeros.replace(f"*{letra}", f" × {valor}").replace(letra, str(valor))
    return f"{solucion}: {con_numeros.replace(' ; ', ', ')}"


def _confusiones(x: int, y: int) -> list[str]:
    # Cambiarlas de lugar, y pares que cumplen solo una de las dos ecuaciones o ninguna.
    return [_par(y, x), _par(x + 1, y - 1), _par(x - 1, y + 1), _par(x, y + 1), _par(x + 1, y)]


def _forma_de_sistema(molde: str, todos, x_e_y) -> Forma:
    return Forma(molde, todos, lambda **n: _par(*x_e_y(**n)),
                 lambda **n: _confusiones(*x_e_y(**n)))


def _pares(maximo: int) -> list[tuple[int, int]]:
    return [(x, y) for x in range(1, maximo + 1) for y in range(1, maximo + 1)]


SISTEMAS = TemaPorFormas(
    pregunta="¿Cuánto valen x e y si (expresión)?", raiz="val",
    comprobar=lambda solucion, sistema: dict(leer_valores(solucion)) == resolver_sistema(sistema),
    iguales=lambda una, otra: una == otra,
    ver_expresion=_ver_sistema, ver_respuesta=str, cierre=_comprobar_en_el_sistema,
    tipos={
        "sistema con suma y resta": [_forma_de_sistema(
            "x + y = {s} ; x - y = {d}",
            lambda m: [{"s": x + y, "d": x - y} for x, y in _pares(m) if x > y],
            lambda s, d: ((s + d) // 2, (s - d) // 2),
        )],
        "sistema con una letra despejada": [_forma_de_sistema(
            "y = {a}*x ; x + y = {s}",
            lambda m: [{"a": a, "s": x + a * x} for a in range(2, 6) for x in range(1, m + 1)],
            lambda a, s: (s // (1 + a), a * s // (1 + a)),
        ), _forma_de_sistema(
            "y = x + {b} ; x + y = {s}",
            lambda m: [{"b": y - x, "s": x + y} for x, y in _pares(m) if y > x],
            lambda b, s: ((s - b) // 2, (s + b) // 2),
        )],
        "sistema por reducción": [_forma_de_sistema(
            "{a}*x + y = {c} ; x + y = {d}",
            lambda m: [{"a": a, "c": a * x + y, "d": x + y}
                       for a in range(2, 5) for x, y in _pares(m) if x != y],
            lambda a, c, d: ((c - d) // (a - 1), d - (c - d) // (a - 1)),
        ), _forma_de_sistema(
            "{a}*x + {b}*y = {c} ; {a}*x - {b}*y = {d}",
            lambda m: [{"a": a, "b": b, "c": a * x + b * y, "d": a * x - b * y}
                       for a in range(2, 5) for b in range(2, 5) for x, y in _pares(m)
                       if x != y and a * x > b * y],
            lambda a, b, c, d: ((c + d) // (2 * a), (c - d) // (2 * b)),
        )],
    },
)

# ---------- Ecuaciones cuadráticas ----------


def _raices(una: int, otra: int) -> str:
    return f"x = {una}, x = {otra}"


def _mas_menos(n: int) -> str:
    return _raices(n, -n)


def _sumas_y_productos(maximo: int) -> list[dict]:
    return casos(a=range(1, maximo + 1), b=range(2, maximo + 1), cumple=lambda a, b: a < b)


CUADRATICAS = TemaPorFormas(
    pregunta="¿Qué valores de x cumplen (expresión)?", raiz="valor",
    comprobar=lambda solucion, ecuacion: {n for _, n in leer_valores(solucion)} == raices(ecuacion),
    iguales=lambda una, otra: set(leer_valores(una)) == set(leer_valores(otra)),
    ver_respuesta=str, cierre=lambda ecuacion, solucion: f"{en_latex(ecuacion)}: {solucion}",
    tipos={
        "cuadrática sencilla": [Forma(
            "x^2 = {c}", lambda m: [{"c": n * n} for n in range(2, m + 1)],
            lambda c: _mas_menos(raiz(c)),
            # Olvidar la negativa, dividir para 2, no sacar la raíz.
            lambda c: [f"x = {raiz(c)}", _mas_menos(c), _mas_menos(raiz(c) + 1),
                       _mas_menos(raiz(c) + 2)],
        ), Forma(
            "x^2 - {c} = 0", lambda m: [{"c": n * n} for n in range(2, m + 1)],
            lambda c: _mas_menos(raiz(c)),
            lambda c: [f"x = {raiz(c)}", _mas_menos(c), _raices(0, c), _mas_menos(raiz(c) + 1)],
        ), Forma(
            "{a}*x^2 = {c}",
            lambda m: [{"a": a, "c": a * n * n} for a in range(2, 6) for n in range(2, m + 1)],
            lambda a, c: _mas_menos(raiz(c // a)),
            lambda a, c: [f"x = {raiz(c // a)}", _mas_menos(c // a), _mas_menos(raiz(c // a) + 1),
                          _mas_menos(a * raiz(c // a))],
        )],
        "cuadrática con factor común": [Forma(
            "x^2 + {b}*x = 0", lambda m: casos(b=range(2, m + 1)),
            lambda b: _raices(0, -b),
            lambda b: [_raices(0, b), f"x = {-b}", _mas_menos(b), _raices(1, -b)],
        ), Forma(
            "x^2 - {b}*x = 0", lambda m: casos(b=range(2, m + 1)),
            lambda b: _raices(0, b),
            lambda b: [_raices(0, -b), f"x = {b}", _mas_menos(b), _raices(1, b)],
        ), Forma(
            "{a}*x^2 - {d}*x = 0",
            lambda m: [{"a": a, "d": a * k} for a in range(2, 6) for k in range(2, m + 1)],
            lambda a, d: _raices(0, d // a),
            lambda a, d: [_raices(0, d), _raices(0, -d // a), f"x = {d // a}", _raices(a, d)],
        )],
        "cuadrática completa": [Forma(
            "x^2 - {s}*x + {p} = 0",
            lambda m: [{"s": n["a"] + n["b"], "p": n["a"] * n["b"]} for n in _sumas_y_productos(m)],
            lambda s, p: _raices(*dos_numeros(s, p)),
            lambda s, p: [_raices(*(-n for n in dos_numeros(s, p))), _raices(s, p),
                          _raices(1, p), _raices(dos_numeros(s, p)[0], -dos_numeros(s, p)[1])],
        ), Forma(
            "x^2 + {s}*x + {p} = 0",
            lambda m: [{"s": n["a"] + n["b"], "p": n["a"] * n["b"]} for n in _sumas_y_productos(m)],
            lambda s, p: _raices(*(-n for n in dos_numeros(s, p))),
            lambda s, p: [_raices(*dos_numeros(s, p)), _raices(-s, -p), _raices(-1, -p),
                          _raices(-dos_numeros(s, p)[0], dos_numeros(s, p)[1])],
        )],
    },
)
