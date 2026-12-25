"""Temas desde 9.º: cada tipo de ejercicio es una lista de moldes con su solución.

Python elige los números y escribe la solución; SymPy la comprueba;
la IA redacta la pregunta. Lo que lleva potencias se muestra en LaTeX, entre signos $.
Para agregar un tema basta otro TemaPorFormas, como los de temas_de_10.py.
"""

import re
from collections.abc import Callable
from dataclasses import dataclass
from itertools import product
from math import gcd

from app.formas import armar_opciones, elegir_por_forma, para_mostrar, separar
from app.verificador import equivalentes, numeros, revisar_enunciado


MARCA = "[E]"


@dataclass(frozen=True)
class Forma:
    molde: str                                      # "(x + {a})^2"
    casos: Callable[[int], list[dict]]              # números permitidos hasta un máximo
    solucion: Callable[..., str]
    confusiones: Callable[..., list[str]]           # errores comunes


def en_latex(expresion: str) -> str:
    """'3*x^2 + 5*x' -> '$3x^2 + 5x$'. Los exponentes son de una cifra."""
    return f"${para_mostrar(expresion)}$"


def _igualdad(expresion: str, solucion: str) -> str:
    return en_latex(f"{expresion} = {solucion}")


@dataclass(frozen=True)
class TemaPorFormas:
    tipos: dict[str, list[Forma]]
    # El ejemplo que ve la IA, "¿Cómo se factoriza (expresión)?", o uno por cada tipo.
    pregunta: str | dict[str, str]
    raiz: str               # "factoriz": debe aparecer en lo que escribe la IA. a|b = una de las dos
    # Lo que cambia cuando la solución no es otra expresión, como en una ecuación.
    comprobar: Callable[[str, str], bool] = equivalentes    # ¿SymPy acepta (solución, expresión)?
    iguales: Callable[[str, str], bool] = equivalentes      # ¿dos opciones dicen lo mismo?
    ver_expresion: Callable[[str], str] = en_latex
    ver_respuesta: Callable[[str], str] = en_latex
    cierre: Callable[[str, str], str] = _igualdad           # el final de la explicación

    # La respuesta no se le pide a la IA: la pone Python y la comprueba SymPy.
    RESPUESTA_DE_LA_IA = None
    REGLA_DE_RESPUESTA = f"Escribe {MARCA} donde va la expresión. No la copies ni la resuelvas."

    @property
    def _moldes(self) -> list[str]:
        return [forma.molde for formas in self.tipos.values() for forma in formas]

    def buscar(self, expresion: str) -> tuple[str, dict]:
        """El molde de una expresión y sus números."""
        return separar(expresion, self._moldes)

    def _buscar(self, expresion: str) -> tuple[Forma, dict]:
        molde, n = self.buscar(expresion)
        formas = (forma for formas in self.tipos.values() for forma in formas)
        return next(forma for forma in formas if forma.molde == molde), n

    def expresiones_posibles(self, parametros: dict) -> list[str]:
        return list(dict.fromkeys(
            forma.molde.format(**caso)
            for forma in self.tipos[parametros["tipo"]]
            for caso in forma.casos(parametros["maximo"])
        ))

    def elegir(self, libres: list[str]) -> str:
        return elegir_por_forma(libres, self._moldes)

    def nivel(self, expresion: str, parametros: dict) -> int:
        """Fácil: el primer molde de su tipo, que es el más sencillo, sin restas."""
        primero = self.tipos[parametros["tipo"]][0].molde
        return 1 if separar(expresion, self._moldes)[0] == primero else 2

    def mensaje(self, expresion: str, parametros: dict) -> str:
        pregunta = self.pregunta if isinstance(self.pregunta, str) else (
            self.pregunta[parametros["tipo"]])
        return (
            f"Expresión: {self.ver_expresion(expresion)}\n"
            f"El enunciado es una sola pregunta. En lugar de la expresión escribe la marca {MARCA}, "
            f"una sola vez. Por ejemplo: {pregunta.replace('(expresión)', MARCA)}"
        )

    def solucion(self, expresion: str) -> str:
        forma, n = self._buscar(expresion)
        correcta = forma.solucion(**n)
        if not self.comprobar(correcta, expresion):
            raise ValueError("la solución de Python no coincide con SymPy")
        return correcta

    def verificar(self, propuesta: dict, expresion: str, parametros: dict) -> tuple[str, list[str]]:
        enunciado, visible = propuesta["enunciado"], self.ver_expresion(expresion)
        # Python pone la expresión donde la IA dejó la marca: así no puede copiarla mal.
        propuesta["enunciado"] = enunciado = enunciado.replace(MARCA, visible)
        errores = revisar_enunciado(enunciado, numeros(expresion))
        if enunciado.count(visible) != 1 or enunciado.count("$") != visible.count("$"):
            errores.append("el enunciado no muestra la expresión pedida")
        if not re.search(self.raiz, enunciado.lower()):
            errores.append("el enunciado no hace la pregunta de este tema")
        return self.ver_respuesta(self.solucion(expresion)), errores

    def crear_opciones(self, expresion: str, respuesta: str) -> list[str]:
        forma, n = self._buscar(expresion)
        # Una confusión que por casualidad también sea correcta no puede ser una opción.
        malas = [c for c in forma.confusiones(**n) if not self.comprobar(c, expresion)]
        opciones = armar_opciones(self.solucion(expresion), malas, self.iguales)
        return [self.ver_respuesta(opcion) for opcion in opciones]

    def resolver(self, expresion: str) -> str:
        return self.cierre(expresion, self.solucion(expresion))


def polinomio(*coeficientes: int) -> str:
    """(3, -1, 0) -> '3*x^2 - x'. Del grado mayor al número suelto."""
    texto = ""
    for grado, n in zip(range(len(coeficientes) - 1, -1, -1), coeficientes):
        if n == 0:
            continue
        letra = {0: "", 1: "x"}.get(grado, f"x^{grado}")
        cifra = "" if abs(n) == 1 and letra else str(abs(n))
        termino = "*".join(filter(None, [cifra, letra]))
        signo = ("-" if n < 0 else "") if not texto else (" - " if n < 0 else " + ")
        texto += signo + termino
    return texto or "0"


def casos(cumple: Callable[..., bool] = lambda **n: True, **rangos) -> list[dict]:
    todos = (dict(zip(rangos, valores)) for valores in product(*rangos.values()))
    return [caso for caso in todos if cumple(**caso)]


def _hasta(maximo: int) -> range:
    return range(2, maximo + 1)  # desde 2: "1x" confunde


# ---------- 9.º EGB: polinomios ----------

POLINOMIOS = TemaPorFormas(pregunta="¿Cómo se simplifica (expresión)?", raiz="simplific", tipos={
    "sumar polinomios": [Forma(
        "({a}*x^2 + {b}*x) + ({c}*x^2 + {d}*x)",
        lambda m: casos(a=_hasta(m), b=_hasta(m), c=_hasta(m), d=_hasta(m)),
        lambda a, b, c, d: polinomio(a + c, b + d, 0),
        lambda a, b, c, d: [
            polinomio(a + b + c + d, 0, 0),             # juntar x² con x
            polinomio(a + c, 0, b + d, 0, 0),           # sumar también los exponentes
            polinomio(a * c, b * d, 0),                 # multiplicar en vez de sumar
            polinomio(a + c, b + d + 1, 0), polinomio(a + c + 1, b + d, 0),
        ])],
    "restar polinomios": [Forma(
        "({a}*x^2 + {b}*x) - ({c}*x^2 + {d}*x)",
        lambda m: casos(lambda a, b, c, d: a > c and b != d,
                         a=_hasta(m), b=_hasta(m), c=_hasta(m), d=_hasta(m)),
        lambda a, b, c, d: polinomio(a - c, b - d, 0),
        lambda a, b, c, d: [
            polinomio(a - c, b + d, 0),                 # no cambiar el segundo signo
            polinomio(a + c, b + d, 0),                 # sumar en vez de restar
            polinomio(a - c, d - b, 0),                 # restar al revés
            polinomio(a - c + 1, b - d, 0),
        ])],
    "monomio por polinomio": [Forma(
        "{a}*x*({b}*x + {c})",
        lambda m: casos(a=_hasta(m), b=_hasta(m), c=_hasta(m)),
        lambda a, b, c: polinomio(a * b, a * c, 0),
        lambda a, b, c: [
            polinomio(a * b, 0, c),                     # multiplicar solo el primero
            polinomio(a * b + a * c, 0),                # olvidar el exponente y juntar
            polinomio(a + b, a + c, 0),                 # sumar en vez de multiplicar
            polinomio(a * b, a * c + 1, 0),
        ]), Forma(
        "{a}*x*({b}*x - {c})",
        lambda m: casos(a=_hasta(m), b=_hasta(m), c=_hasta(m)),
        lambda a, b, c: polinomio(a * b, -a * c, 0),
        lambda a, b, c: [
            polinomio(a * b, 0, -c), polinomio(a * b, a * c, 0), polinomio(a + b, a - c, 0),
            polinomio(a * b, -a * c - 1, 0),
        ])],
})

# ---------- 9.º EGB: productos notables ----------


def _primos_entre_si(maximo: int) -> list[dict]:
    # (3x + 5) sí; (2x + 4) no, porque todavía se puede sacar factor común.
    return casos(lambda b, a: gcd(a, b) == 1, b=range(2, 6), a=_hasta(maximo))


PRODUCTOS_NOTABLES = TemaPorFormas(pregunta="¿Cómo se desarrolla (expresión)?", raiz="desarroll", tipos={
    "cuadrado de una suma": [Forma(
        "(x + {a})^2", lambda m: casos(a=_hasta(m)),
        lambda a: polinomio(1, 2 * a, a * a),
        lambda a: [polinomio(1, 0, a * a), polinomio(1, a, a * a), polinomio(1, 2 * a, 2 * a),
                   polinomio(1, -2 * a, a * a), polinomio(1, 2 * a, a)],
    ), Forma(
        "({b}*x + {a})^2", _primos_entre_si,
        lambda b, a: polinomio(b * b, 2 * a * b, a * a),
        lambda b, a: [polinomio(b * b, 0, a * a), polinomio(b * b, a * b, a * a),
                      polinomio(b, 2 * a * b, a * a), polinomio(b * b, -2 * a * b, a * a)],
    )],
    "cuadrado de una resta": [Forma(
        "(x - {a})^2", lambda m: casos(a=_hasta(m)),
        lambda a: polinomio(1, -2 * a, a * a),
        lambda a: [polinomio(1, 0, -a * a), polinomio(1, -2 * a, -a * a),
                   polinomio(1, -a, a * a), polinomio(1, 2 * a, a * a)],
    ), Forma(
        "({b}*x - {a})^2", _primos_entre_si,
        lambda b, a: polinomio(b * b, -2 * a * b, a * a),
        lambda b, a: [polinomio(b * b, 0, -a * a), polinomio(b * b, -2 * a * b, -a * a),
                      polinomio(b * b, -a * b, a * a), polinomio(b * b, 2 * a * b, a * a)],
    )],
    "suma por diferencia": [Forma(
        "(x + {a})*(x - {a})", lambda m: casos(a=_hasta(m)),
        lambda a: polinomio(1, 0, -a * a),
        lambda a: [polinomio(1, 0, a * a), polinomio(1, -2 * a, a * a), polinomio(1, 2 * a, -a * a),
                   polinomio(1, 0, -2 * a), polinomio(1, 0, -a)],
    ), Forma(
        "({b}*x + {a})*({b}*x - {a})", _primos_entre_si,
        lambda b, a: polinomio(b * b, 0, -a * a),
        lambda b, a: [polinomio(b * b, 0, a * a), polinomio(b, 0, -a * a),
                      polinomio(b * b, -2 * a * b, a * a), polinomio(b * b, 2 * a * b, -a * a)],
    )],
})

# ---------- 9.º EGB: factorización ----------


def raiz(n: int) -> int:
    return round(n ** 0.5)


def dos_numeros(suma: int, producto: int) -> tuple[int, int]:
    """Los dos números que suman y multiplican eso: (7, 12) -> (3, 4)."""
    return next((a, suma - a) for a in range(1, suma) if a * (suma - a) == producto)


def _sumas_y_productos(maximo: int) -> list[dict]:
    return [{"s": a + b, "p": a * b} for a in _hasta(maximo) for b in range(a + 1, maximo + 1)]


FACTORIZACION = TemaPorFormas(pregunta="¿Cómo se factoriza (expresión)?", raiz="factoriz", tipos={
    "factor común": [Forma(
        "{a}*x + {d}",
        lambda m: [{"a": a, "d": a * b} for a in _hasta(m) for b in _hasta(m)],
        lambda a, d: f"{a}*(x + {d // a})",
        lambda a, d: [f"{a}*(x + {d})", f"x*({a} + {d})", f"{a}*(x + {a})", f"{a}*(x - {d // a})",
                      f"{a}*(x + {d // a + 1})"],
    ), Forma(
        "{a}*x^2 + {d}*x",
        lambda m: [{"a": a, "d": a * b} for a in _hasta(m) for b in _hasta(m)],
        lambda a, d: f"{a}*x*(x + {d // a})",
        lambda a, d: [f"{a}*x*(x + {d})", f"{a}*(x^2 + {d // a})", f"{a}*x*(x - {d // a})",
                      f"{a}*x*(x + {d // a + 1})"],
    )],
    "diferencia de cuadrados": [Forma(
        "x^2 - {d}", lambda m: [{"d": a * a} for a in _hasta(m)],
        lambda d: f"(x + {raiz(d)})*(x - {raiz(d)})",
        lambda d: [f"(x - {raiz(d)})^2", f"(x + {raiz(d)})^2", f"(x + {d})*(x - {d})",
                   f"(x + 1)*(x - {d})"],
    ), Forma(
        "{c}*x^2 - {d}",
        lambda m: [{"c": n["b"] ** 2, "d": n["a"] ** 2} for n in _primos_entre_si(m)],
        lambda c, d: f"({raiz(c)}*x + {raiz(d)})*({raiz(c)}*x - {raiz(d)})",
        lambda c, d: [f"({raiz(c)}*x - {raiz(d)})^2", f"({raiz(c)}*x + {raiz(d)})^2",
                      f"({c}*x + {raiz(d)})*(x - {raiz(d)})",
                      f"({raiz(c)}*x + {d})*({raiz(c)}*x - 1)"],
    )],
    "trinomio": [Forma(
        "x^2 + {s}*x + {p}", _sumas_y_productos,
        lambda s, p: "(x + {})*(x + {})".format(*dos_numeros(s, p)),
        lambda s, p: ["(x - {})*(x - {})".format(*dos_numeros(s, p)),
                      "(x + {})*(x - {})".format(*dos_numeros(s, p)),
                      f"(x + {s})*(x + {p})", f"(x + 1)*(x + {p})"],
    ), Forma(
        "x^2 - {s}*x + {p}", _sumas_y_productos,
        lambda s, p: "(x - {})*(x - {})".format(*dos_numeros(s, p)),
        lambda s, p: ["(x + {})*(x + {})".format(*dos_numeros(s, p)),
                      "(x + {})*(x - {})".format(*dos_numeros(s, p)),
                      f"(x - {s})*(x + {p})", f"(x - 1)*(x - {p})"],
    )],
})
