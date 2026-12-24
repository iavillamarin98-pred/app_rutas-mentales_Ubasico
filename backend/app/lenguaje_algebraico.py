"""Tema Lenguaje algebraico: de una frase a una expresión con x.

Python escribe la frase, así que su significado es seguro. La IA redacta la pregunta y además
traduce la frase por su cuenta: si su expresión no equivale a la nuestra, se descarta.
"""

import random
import re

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
    for forma in FORMAS[2] + FORMAS[1]:
        patron = re.escape(forma).replace(r"\{a\}", r"(?P<a>\d+)").replace(r"\{b\}", r"(?P<b>\d+)")
        encaja = re.fullmatch(patron, expresion)
        if encaja:
            partes = encaja.groupdict()
            return forma, int(partes.get("a") or 0), int(partes.get("b") or 0)
    raise ValueError(f"forma desconocida: {expresion}")


def expresiones_posibles(parametros: dict) -> list[str]:
    # Desde 2: "1 vez un número" confunde. dict.fromkeys quita las repetidas.
    return list(dict.fromkeys(
        forma.format(a=a, b=b)
        for forma in FORMAS[parametros["pasos"]]
        for a in range(2, 11)
        for b in range(2, parametros["maximo"] + 1)
    ))


def elegir(libres: list[str]) -> str:
    """Primero la forma y luego los números: si no, casi todas serían sumas y restas."""
    forma = random.choice(sorted({_separar(e)[0] for e in libres}))
    return random.choice([e for e in libres if _separar(e)[0] == forma])


def nivel(expresion: str, parametros: dict) -> int:
    """Aquí lo difícil es la forma, no el tamaño de los números."""
    return 2 if _separar(expresion)[0] in FORMAS_DIFICILES else 1


def para_mostrar(expresion: str) -> str:
    return expresion.replace("*", "")  # 2*(x + 5) -> 2(x + 5)


def frase(expresion: str) -> str:
    forma, a, b = _separar(expresion)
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
    elegidas = [expresion]
    for confusion in confusiones:
        candidata = confusion.format(a=a, b=b)
        if len(elegidas) < 4 and not any(equivalentes(candidata, e) for e in elegidas):
            elegidas.append(candidata)
    opciones = [para_mostrar(e) for e in elegidas]
    random.shuffle(opciones)
    return opciones


def resolver(expresion: str) -> str:
    return f"«{frase(expresion).capitalize()}» se escribe {para_mostrar(expresion)}"
