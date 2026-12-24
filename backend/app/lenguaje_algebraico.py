"""Tema Lenguaje algebraico: de una frase a una expresión con x.

Python escribe la frase, así que su significado es seguro. La IA redacta la pregunta y además
traduce la frase por su cuenta: si su expresión no equivale a la nuestra, se descarta.
"""

import re

from app.formas import armar_opciones, elegir_por_forma, para_mostrar, separar
from app.verificador import equivalentes, normalizar, numeros, revisar_enunciado

RESPUESTA_DE_LA_IA = {"type": "string"}
REGLA_DE_RESPUESTA = (
    '"respuesta": la expresión que corresponde a la frase, con la letra x. '
    "Por ejemplo: x + 1. No la escribas en el enunciado."
)

# Cada forma posible. {a} multiplica o divide; {b} se suma o se resta.
FORMAS = {
    1: ["x + {b}", "x - {b}", "{b} - x", "{a}*x", "x/{a}"],
    2: ["{a}*x + {b}", "{a}*x - {b}", "{a}*(x + {b})", "{a}*(x - {b})"],
}
FORMAS_DIFICILES = ("{b} - x", "x/{a}", "{a}*(x + {b})", "{a}*(x - {b})")
VECES = {2: "el doble de", 3: "el triple de"}
PARTES = {2: "la mitad de un número", 3: "la tercera parte de un número"}


def _separar(expresion: str) -> tuple[str, int, int]:
    """'2*x + 5' -> ('{a}*x + {b}', 2, 5). Si falta a o b, vale 0."""
    forma, numeros_de = separar(expresion, FORMAS[2] + FORMAS[1])
    return forma, numeros_de.get("a", 0), numeros_de.get("b", 0)


def expresiones_posibles(parametros: dict) -> list[str]:
    # Desde 2: "1 vez un número" confunde. dict.fromkeys quita las repetidas.
    return list(dict.fromkeys(
        forma.format(a=a, b=b)
        for forma in FORMAS[parametros["pasos"]]
        for a in range(2, 11)
        for b in range(2, parametros["maximo"] + 1)
    ))


def elegir(libres: list[str]) -> str:
    return elegir_por_forma(libres, FORMAS[2] + FORMAS[1])


def nivel(expresion: str, parametros: dict) -> int:
    """Aquí lo difícil es la forma, no el tamaño de los números."""
    return 2 if _separar(expresion)[0] in FORMAS_DIFICILES else 1


def _frases_en(a: int, b: int) -> dict[str, str]:
    veces = {2: "twice", 3: "three times"}.get(a, f"{a} times")
    return {
        "x + {b}": f"a number plus {b}",
        "x - {b}": f"a number minus {b}",
        "{b} - x": f"{b} minus a number",
        "{a}*x": f"{veces} a number",
        "x/{a}": {2: "half of a number", 3: "one third of a number"}.get(a, f"a number divided by {a}"),
        "{a}*x + {b}": f"{veces} a number, and then add {b}",
        "{a}*x - {b}": f"{veces} a number, and then subtract {b}",
        "{a}*(x + {b})": f"{veces} the sum of a number and {b}",
        "{a}*(x - {b})": f"{veces} the result of a number minus {b}",
    }


def _frases_pt(a: int, b: int) -> dict[str, str]:
    dobro = {2: "o dobro", 3: "o triplo"}.get(a)
    veces, de_la = (f"{dobro} de", f"{dobro} da") if dobro else (f"{a} vezes", f"{a} vezes a")
    return {
        "x + {b}": f"um número mais {b}",
        "x - {b}": f"um número menos {b}",
        "{b} - x": f"{b} menos um número",
        "{a}*x": f"{veces} um número",
        "x/{a}": {2: "a metade de um número", 3: "a terça parte de um número"}.get(
            a, f"um número dividido por {a}"),
        "{a}*x + {b}": f"{veces} um número, e depois somar {b}",
        "{a}*x - {b}": f"{veces} um número, e depois subtrair {b}",
        "{a}*(x + {b})": f"{de_la} soma de um número e {b}",
        "{a}*(x - {b})": f"{de_la} diferença entre um número e {b}",
    }


FRASES = {"en": _frases_en, "pt": _frases_pt}


def frase(expresion: str, idioma: str = "es") -> str:
    forma, a, b = _separar(expresion)
    if idioma != "es":
        return FRASES[idioma](a, b)[forma]
    veces = VECES.get(a, f"{a} veces")
    # "a" + "el doble" se escribe "al doble".
    a_veces = f"a{veces[1:]}" if veces.startswith("el ") else f"a {veces}"
    return {
        "x + {b}": f"un número más {b}",
        "x - {b}": f"un número menos {b}",
        "{b} - x": f"{b} menos un número",
        "{a}*x": f"{veces} un número",
        "x/{a}": PARTES.get(a, f"un número dividido entre {a}"),
        "{a}*x + {b}": f"{a_veces} un número se le suma {b}",
        "{a}*x - {b}": f"{a_veces} un número se le resta {b}",
        "{a}*(x + {b})": f"{veces} la suma de un número y {b}",
        "{a}*(x - {b})": f"{veces} la resta de un número menos {b}",
    }[forma]


def mensaje(expresion: str, parametros: dict) -> str:
    return (
        f"Frase: {frase(expresion)}\n"
        "El enunciado es una sola pregunta que contiene la frase copiada exactamente así, "
        "entre comillas « ». Por ejemplo: ¿Qué expresión corresponde a «(frase)»?"
    )


def verificar(propuesta: dict, expresion: str, parametros: dict) -> tuple[str, list[str]]:
    texto = frase(expresion)
    errores = revisar_enunciado(propuesta["enunciado"], numeros(texto))
    if texto not in propuesta["enunciado"].lower():
        errores.append("el enunciado no contiene la frase pedida")
    if "x" in re.findall(r"\w+", propuesta["enunciado"].lower().replace("letra x", "")) or (
        normalizar(para_mostrar(expresion)) in normalizar(propuesta["enunciado"])
    ):
        errores.append("el enunciado muestra una expresión con x")
    try:
        if not equivalentes(propuesta["respuesta"], expresion):
            errores.append("la expresión de la IA no equivale a la nuestra según SymPy")
    except ValueError as error:
        errores.append(f"respuesta de la IA: {error}")
    return para_mostrar(expresion), errores


def crear_opciones(expresion: str, respuesta: str) -> list[str]:
    """La respuesta y 3 confusiones comunes, ninguna equivalente a otra."""
    forma, a, b = _separar(expresion)
    confusiones = {
        "x + {b}": ["x - {b}", "{b}*x", "{b} - x"],
        "x - {b}": ["{b} - x", "x + {b}", "{b}*x"],     # cambiar el orden
        "{b} - x": ["x - {b}", "x + {b}", "{b}*x"],
        "{a}*x": ["x + {a}", "x/{a}", "x - {a}"],
        "x/{a}": ["{a}*x", "x - {a}", "x + {a}"],
        "{a}*x + {b}": ["{a}*(x + {b})", "{a}*x - {b}", "{b}*x + {a}", "x + {b}"],
        "{a}*x - {b}": ["{a}*(x - {b})", "{a}*x + {b}", "{b}*x - {a}", "x - {b}"],
        "{a}*(x + {b})": ["{a}*x + {b}", "{a}*(x - {b})", "{b}*(x + {a})", "x + {b}"],
        "{a}*(x - {b})": ["{a}*x - {b}", "{a}*(x + {b})", "{b}*(x - {a})", "x - {b}"],
    }[forma]
    return armar_opciones(expresion, [c.format(a=a, b=b) for c in confusiones], equivalentes)


def resolver(expresion: str) -> str:
    return f"«{frase(expresion).capitalize()}» se escribe {para_mostrar(expresion)}"
