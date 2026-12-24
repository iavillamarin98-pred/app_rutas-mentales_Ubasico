"""Ayudas que comparten los temas con x: reconocer la forma de una expresión y armar opciones.

Una "forma" es un molde como "{a}*x + {b}". Con a=2 y b=5 da "2*x + 5".
"""

import random
import re
from collections.abc import Callable
from functools import lru_cache


@lru_cache
def _patron(forma: str) -> re.Pattern:
    # "{a}*x" se convierte en un patrón que captura el número que está en el lugar de a.
    # Si {a} aparece otra vez, debe ser el mismo número.
    vistas = set()

    def capturar(letra: re.Match) -> str:
        repetida = letra[1] in vistas
        vistas.add(letra[1])
        return f"(?P={letra[1]})" if repetida else rf"(?P<{letra[1]}>\d+)"

    return re.compile(re.sub(r"\\\{(\w)\\\}", capturar, re.escape(forma)))


def separar(expresion: str, formas: list[str]) -> tuple[str, dict[str, int]]:
    """'2*x + 5' -> ('{a}*x + {b}', {'a': 2, 'b': 5})"""
    for forma in formas:
        encaja = _patron(forma).fullmatch(expresion)
        if encaja:
            return forma, {letra: int(n) for letra, n in encaja.groupdict().items()}
    raise ValueError(f"forma desconocida: {expresion}")


def elegir_por_forma(libres: list[str], formas: list[str]) -> str:
    """Primero la forma y luego los números: si no, saldría casi siempre la que más tiene."""
    grupos: dict[str, list[str]] = {}
    for expresion in libres:
        grupos.setdefault(separar(expresion, formas)[0], []).append(expresion)
    return random.choice(random.choice(list(grupos.values())))


def para_mostrar(expresion: str) -> str:
    return expresion.replace("*", "")  # 2*(x + 5) -> 2(x + 5)


def armar_opciones(correcta, confusiones: list, iguales: Callable) -> list[str]:
    """La correcta y las 3 primeras confusiones que no equivalgan a otra opción."""
    elegidas = [correcta]
    for confusion in confusiones:
        if len(elegidas) < 4 and not any(iguales(confusion, e) for e in elegidas):
            elegidas.append(confusion)
    opciones = [para_mostrar(str(e)) for e in elegidas]
    random.shuffle(opciones)
    return opciones


def opciones_numericas(correcta: int, confusiones: list[int]) -> list[str]:
    relleno = [correcta + 1, correcta - 1, correcta + 2]
    return armar_opciones(correcta, confusiones + relleno, lambda a, b: a == b)
