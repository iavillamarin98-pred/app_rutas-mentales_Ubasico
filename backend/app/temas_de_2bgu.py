"""Temas de 2.º de bachillerato: exponenciales, logaritmos y matrices.

Se guardan así: '2^(x + 1) = 16', 'log_2(8) + log_2(4)' y '3*[1, 2; 0, 4]'.
"""

import random
import re

from app.temas_por_formas import Forma, TemaPorFormas, casos, en_latex
from app.verificador import (
    calcular_logaritmos, operar_matrices, resolver_exponencial, resolver_logaritmo,
)

# Con resultados más grandes la cuenta es larga y ya no se practica la idea.
RESULTADO_MAXIMO = 1000


def _potencias(menor: int, mayor: int) -> list[tuple[int, int]]:
    """(base, exponente) con un resultado que se pueda calcular a mano."""
    return [(b, n) for b in range(2, 11) for n in range(menor, mayor + 1)
            if b ** n <= RESULTADO_MAXIMO]


def exponente(base: int, resultado: int) -> int:
    """exponente(2, 8) -> 3. Falla si no es una potencia exacta."""
    n = next((n for n in range(11) if base ** n == resultado), None)
    if n is None:
        raise ValueError("no es una potencia exacta")
    return n


def _enteros_cercanos(correcta: int, *confusiones: int) -> list[str]:
    return [str(n) for n in (*confusiones, correcta + 1, correcta - 1, correcta + 2)]


# ---------- Exponenciales ----------


def _ver_exponencial(expresion: str) -> str:
    """'2^(x + 1) = 16' -> '$2^{x + 1} = 16$'; 'f(3) ; f(x) = 5*2^x' -> '$f(3)$ si $f(x) = …$'."""
    if " ; " in expresion:
        # Entre 5 y 2^x hace falta el signo: "52^x" sería otra cosa.
        return " si ".join(f"${p.replace('*', ' × ')}$" for p in expresion.split(" ; "))
    return en_latex(re.sub(r"\^\((.+?)\)", r"^{\1}", expresion))


def _comprobar_exponencial(solucion: str, expresion: str) -> bool:
    if " ; " not in expresion:
        return int(solucion) == resolver_exponencial(expresion)
    x, k, base = map(int, re.fullmatch(
        r"f\((\d+)\) ; f\(x\) = (\d+)\*(\d+)\^x", expresion).groups())
    # Segunda cuenta, sin potencias: multiplicar una vez por cada paso.
    valor = k
    for _ in range(x):
        valor *= base
    return int(solucion) == valor


def _cierre_exponencial(expresion: str, solucion: str) -> str:
    if " ; " in expresion:
        x = expresion[2:expresion.index(")")]
        formula = expresion.split(" = ")[1].replace("*", " × ").replace("x", x)
        return f"$f({x}) = {formula} = {solucion}$"
    izquierda, derecha = expresion.split(" = ")
    base = izquierda.split("^")[0]
    return f"${base}^{exponente(int(base), int(derecha))} = {derecha}$: x = {solucion}"


EXPONENCIALES = TemaPorFormas(
    pregunta={
        "exponencial sencilla": "¿Qué valor de x cumple (expresión)?",
        "exponencial con dos pasos": "¿Qué valor de x cumple (expresión)?",
        "función exponencial": "¿Cuánto es (expresión)?",
    },
    raiz="valor|cuánto",
    comprobar=_comprobar_exponencial, iguales=lambda una, otra: int(una) == int(otra),
    ver_expresion=_ver_exponencial, ver_respuesta=str, cierre=_cierre_exponencial,
    tipos={
        "exponencial sencilla": [Forma(
            "{a}^x = {c}", lambda m: [{"a": b, "c": b ** n} for b, n in _potencias(2, m)],
            lambda a, c: str(exponente(a, c)),
            # Dividir una sola vez, restar, dar el resultado.
            lambda a, c: _enteros_cercanos(exponente(a, c), c // a, c - a),
        )],
        "exponencial con dos pasos": [Forma(
            "{a}^(x + {b}) = {c}",
            lambda m: [{"a": base, "b": b, "c": base ** n}
                       for base, n in _potencias(2, m) for b in range(1, n)],
            lambda a, b, c: str(exponente(a, c) - b),
            lambda a, b, c: _enteros_cercanos(
                exponente(a, c) - b, exponente(a, c), exponente(a, c) + b),
        ), Forma(
            "{a}^(x - {b}) = {c}",
            lambda m: [{"a": base, "b": b, "c": base ** n}
                       for base, n in _potencias(2, m) for b in range(1, 6)],
            lambda a, b, c: str(exponente(a, c) + b),
            lambda a, b, c: _enteros_cercanos(
                exponente(a, c) + b, exponente(a, c), exponente(a, c) - b),
        )],
        "función exponencial": [Forma(
            "f({n}) ; f(x) = {k}*{a}^x",
            lambda m: [{"n": n, "k": k, "a": a} for a, n in _potencias(2, m)
                       for k in range(2, 11) if k != a and k * a ** n <= RESULTADO_MAXIMO],
            lambda n, k, a: str(k * a ** n),
            # Multiplicar por el exponente, olvidar el primer número, multiplicar antes de elevar.
            lambda n, k, a: _enteros_cercanos(
                k * a ** n, k * a * n, a ** n, (k * a) ** n, k + a ** n),
        )],
    },
)

# ---------- Logaritmos ----------


def _ver_logaritmo(expresion: str) -> str:
    """'log_2(8)' -> '$\\log_2(8)$'; una base de dos cifras va entre llaves: '$\\log_{10}(100)$'"""
    return "$" + re.sub(r"log_(\d+)", lambda m: rf"\log_{m[1]}" if len(m[1]) == 1
                        else rf"\log_{{{m[1]}}}", expresion) + "$"


def _comprobar_logaritmo(solucion: str, expresion: str) -> bool:
    if "=" in expresion:
        return int(solucion) == resolver_logaritmo(expresion)
    return int(solucion) == calcular_logaritmos(expresion)


def _cierre_de_logaritmo(expresion: str, solucion: str) -> str:
    if "=" in expresion:
        base, n = re.findall(r"\d+", expresion)
        return f"${base}^{n} = {solucion}$: x = {solucion}"
    partes = re.findall(r"log_(\d+)\((\d+)\)", expresion)
    if len(partes) == 1:
        (base, numero), = partes
        return f"${base}^{solucion} = {numero}$: ${_ver_logaritmo(expresion)[1:-1]} = {solucion}$"
    una, otra = (exponente(int(base), int(numero)) for base, numero in partes)
    signo = "+" if "+" in expresion else "-"
    return f"${_ver_logaritmo(expresion)[1:-1]} = {una} {signo} {otra} = {solucion}$"


LOGARITMOS = TemaPorFormas(
    pregunta={
        "valor de un logaritmo": "¿Cuánto es (expresión)?",
        "logaritmo con x": "¿Qué valor de x cumple (expresión)?",
        "sumar y restar logaritmos": "¿Cuánto es (expresión)?",
    },
    raiz="valor|cuánto",
    comprobar=_comprobar_logaritmo, iguales=lambda una, otra: int(una) == int(otra),
    ver_expresion=_ver_logaritmo, ver_respuesta=str, cierre=_cierre_de_logaritmo,
    tipos={
        "valor de un logaritmo": [Forma(
            "log_{a}({c})", lambda m: [{"a": b, "c": b ** n} for b, n in _potencias(1, m)],
            lambda a, c: str(exponente(a, c)),
            lambda a, c: _enteros_cercanos(exponente(a, c), c // a, c - a),
        )],
        "logaritmo con x": [Forma(
            "log_{a}(x) = {n}", lambda m: [{"a": b, "n": n} for b, n in _potencias(2, m)],
            lambda a, n: str(a ** n),
            # Multiplicar, elevar al revés, sumar.
            lambda a, n: _enteros_cercanos(a ** n, a * n, n ** a, a + n),
        )],
        "sumar y restar logaritmos": [Forma(
            "log_{a}({c}) + log_{a}({d})",
            lambda m: [{"a": b, "c": b ** n, "d": b ** k} for b, n in _potencias(1, m)
                       for otra, k in _potencias(1, m) if b == otra],
            lambda a, c, d: str(exponente(a, c) + exponente(a, d)),
            lambda a, c, d: _enteros_cercanos(
                exponente(a, c) + exponente(a, d), exponente(a, c) * exponente(a, d), c + d),
        ), Forma(
            "log_{a}({c}) - log_{a}({d})",
            lambda m: [{"a": b, "c": b ** n, "d": b ** k} for b, n in _potencias(1, m)
                       for otra, k in _potencias(1, m) if b == otra and n > k],
            lambda a, c, d: str(exponente(a, c) - exponente(a, d)),
            lambda a, c, d: _enteros_cercanos(
                exponente(a, c) - exponente(a, d), exponente(a, c) + exponente(a, d), c - d),
        )],
    },
)

# ---------- Matrices ----------

CUANTAS_MATRICES = 1500


def _matriz(a: int, b: int, c: int, d: int) -> str:
    return f"[{a}, {b}; {c}, {d}]"


def ver_matriz(expresion: str) -> str:
    """'3*[1, 2; 0, 4]' -> '$3\\begin{pmatrix}1 & 2 \\\\ 0 & 4\\end{pmatrix}$'"""
    def una(m: re.Match) -> str:
        filas = m[1].replace(", ", " & ").replace("; ", r" \\ ")
        return rf"\begin{{pmatrix}}{filas}\end{{pmatrix}}"
    return en_latex(re.sub(r"\[(.+?)\]", una, expresion))


def _al_azar(letras: str, primero: int = 0):
    """Hay millones de matrices: se toman unas pocas, siempre las mismas para cada máximo."""
    def todos(maximo: int) -> list[dict]:
        azar = random.Random(maximo)
        return [{letra: azar.randint(primero, maximo) for letra in letras}
                for _ in range(CUANTAS_MATRICES)]
    return todos


def _multiplicar(a, b, c, d, e, f, g, h) -> tuple[int, int, int, int]:
    return a * e + b * g, a * f + b * h, c * e + d * g, c * f + d * h


MATRICES = TemaPorFormas(
    pregunta={
        "sumar y restar matrices": "¿Cuál es el resultado de (expresión)?",
        "número por matriz": "¿Cuál es el resultado de (expresión)?",
        "multiplicar matrices": "¿Cuál es el resultado de (expresión)?",
        "determinante": "¿Cuál es el determinante de (expresión)?",
    },
    raiz="resultado|determinante",
    comprobar=lambda solucion, expresion: solucion == operar_matrices(expresion),
    iguales=lambda una, otra: una == otra,
    ver_expresion=lambda e: ver_matriz(e.removeprefix("det ")),
    ver_respuesta=lambda r: ver_matriz(r) if "[" in r else r,
    cierre=lambda expresion, solucion: (
        f"El determinante es {solucion}." if expresion.startswith("det ")
        else ver_matriz(f"{expresion} = {solucion}")),
    tipos={
        "sumar y restar matrices": [Forma(
            "[{a}, {b}; {c}, {d}] + [{e}, {f}; {g}, {h}]", _al_azar("abcdefgh"),
            lambda a, b, c, d, e, f, g, h: _matriz(a + e, b + f, c + g, d + h),
            lambda a, b, c, d, e, f, g, h: [
                _matriz(a + e, b + f, c + g, d + h + 1), _matriz(a + f, b + e, c + h, d + g),
                _matriz(a * e, b * f, c * g, d * h), _matriz(a + e + 1, b + f, c + g, d + h),
                _matriz(a + e, b + f + 1, c + g, d + h)],
        ), Forma(
            "[{a}, {b}; {c}, {d}] - [{e}, {f}; {g}, {h}]", _al_azar("abcdefgh"),
            lambda a, b, c, d, e, f, g, h: _matriz(a - e, b - f, c - g, d - h),
            lambda a, b, c, d, e, f, g, h: [
                _matriz(e - a, f - b, g - c, h - d), _matriz(a + e, b + f, c + g, d + h),
                _matriz(a - e, b - f, c - g, d - h + 1), _matriz(a - e + 1, b - f, c - g, d - h),
                _matriz(a - e, b - f + 1, c - g, d - h)],
        )],
        "número por matriz": [Forma(
            "{k}*[{a}, {b}; {c}, {d}]",
            lambda m: [caso | {"k": 2 + i % 5}
                       for i, caso in enumerate(_al_azar("abcd", primero=1)(m))],
            lambda k, a, b, c, d: _matriz(k * a, k * b, k * c, k * d),
            # Multiplicar solo la primera fila, solo la diagonal, o sumar.
            lambda k, a, b, c, d: [
                _matriz(k * a, k * b, c, d), _matriz(k * a, b, c, k * d),
                _matriz(k + a, k + b, k + c, k + d), _matriz(k * a, k * b, k * c, k * d + 1)],
        )],
        "multiplicar matrices": [Forma(
            "[{a}, {b}; {c}, {d}]*[{e}, {f}; {g}, {h}]", _al_azar("abcdefgh"),
            lambda **n: _matriz(*_multiplicar(**n)),
            # Multiplicar casilla por casilla, o en el orden contrario.
            lambda a, b, c, d, e, f, g, h: [
                _matriz(a * e, b * f, c * g, d * h),
                _matriz(*_multiplicar(e, f, g, h, a, b, c, d)),
                _matriz(a + e, b + f, c + g, d + h),
                *(_matriz(p + 1, q, r, s) for p, q, r, s in [_multiplicar(a, b, c, d, e, f, g, h)]),
                *(_matriz(p, q, r, s + 1) for p, q, r, s in [_multiplicar(a, b, c, d, e, f, g, h)]),
                *(_matriz(p, q + 1, r, s) for p, q, r, s in [_multiplicar(a, b, c, d, e, f, g, h)])],
        )],
        "determinante": [Forma(
            "det [{a}, {b}; {c}, {d}]", _al_azar("abcd"),
            lambda a, b, c, d: str(a * d - b * c),
            # Sumar los dos productos, cambiar el orden, multiplicar por filas.
            lambda a, b, c, d: _enteros_cercanos(
                a * d - b * c, a * d + b * c, b * c - a * d, a * b - c * d),
        )],
    },
)
