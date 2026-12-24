"""Comprueba con SymPy los ejercicios de Enteros que inventa la IA."""

import re

from sympy import Integer
from sympy.parsing.sympy_parser import parse_expr

# La IA a veces escribe símbolos bonitos; SymPy necesita los de programación.
CAMBIOS = {"−": "-", "–": "-", "×": "*", "·": "*", "÷": "/", ":": "/", "[": "(", "]": ")"}


def normalizar(expresion: str) -> str:
    for viejo, nuevo in CAMBIOS.items():
        expresion = expresion.replace(viejo, nuevo)
    return expresion.strip()


def calcular(expresion: str) -> Integer:
    """Devuelve el resultado exacto o lanza ValueError si no se puede usar."""
    limpia = normalizar(expresion)
    # parse_expr ejecuta texto como código, así que antes solo dejamos pasar
    # números, + - * / y paréntesis. Sin esto, la IA podría colar cualquier cosa.
    if not re.fullmatch(r"[0-9+\-*/() ]{1,60}", limpia) or "**" in limpia or "//" in limpia:
        raise ValueError("expresión no permitida")
    try:
        # Integer(...) en vez de int normal: así 7/2 es una fracción exacta.
        resultado = parse_expr(limpia)
    except Exception as error:
        raise ValueError("expresión mal escrita") from error
    if not getattr(resultado, "is_Integer", False):
        raise ValueError("el resultado no es un número entero")
    return resultado


def _numeros_en_palabras() -> dict[str, int]:
    """'cero' a 'cien'. Falta 'un/una' a propósito: casi siempre es un artículo."""
    palabras = ("cero uno dos tres cuatro cinco seis siete ocho nueve diez once doce trece catorce "
                "quince dieciséis diecisiete dieciocho diecinueve veinte veintiuno veintidós veintitrés "
                "veinticuatro veinticinco veintiséis veintisiete veintiocho veintinueve").split()
    tabla = {palabra: n for n, palabra in enumerate(palabras)}
    decenas = "treinta cuarenta cincuenta sesenta setenta ochenta noventa".split()
    for i, decena in enumerate(decenas, start=3):
        tabla[decena] = i * 10
        for unidad in range(1, 10):
            tabla[f"{decena} y {palabras[unidad]}"] = i * 10 + unidad
    return tabla | {"cien": 100}


PALABRAS = _numeros_en_palabras()
# Las más largas primero, para leer "cuarenta y cinco" como 45 y no como 40 y 5.
BUSCAR_PALABRAS = re.compile(r"\b(" + "|".join(sorted(PALABRAS, key=len, reverse=True)) + r")\b")


def numeros(texto: str) -> set[int]:
    """Números del texto, sin signo: '5 bajo cero' y '-5' cuentan igual."""
    texto = BUSCAR_PALABRAS.sub(lambda m: str(PALABRAS[m[0]]), texto.lower())
    return {int(n) for n in re.findall(r"\d+", texto)}


def operaciones(expresion: str) -> set[str]:
    """Operaciones entre dos números; el signo de un negativo no cuenta."""
    limpia = normalizar(expresion).replace(" ", "")
    return set(re.findall(r"(?<=[0-9)])[+\-*/]", limpia))


def verificar(ejercicio: dict, plantilla: dict, pedida: str | None = None) -> dict:
    """Separa los errores que descartan el ejercicio de los avisos para revisar."""
    errores, avisos = [], []
    expresion = ejercicio["expresion"]
    try:
        correcta = int(calcular(expresion))
    except ValueError as error:
        return {"correcta": None, "errores": [str(error)], "avisos": []}

    if ejercicio["respuesta"] != correcta:
        errores.append("la respuesta no coincide con SymPy")
    opciones = ejercicio["opciones"]
    if correcta not in opciones:
        errores.append("la respuesta correcta no está en las opciones")
    if len(set(opciones)) != 4:
        errores.append("no hay 4 opciones distintas")
    if operaciones(expresion) != set(plantilla["operaciones"]):
        errores.append("no usa la operación pedida")
    if any(n > plantilla["maximo"] for n in numeros(expresion)):
        errores.append("números fuera del rango")

    # Sin espacios ni paréntesis: "-6 / -6" y "-6 / (-6)" son lo mismo.
    if pedida and re.sub(r"[ ()]", "", normalizar(expresion)) != re.sub(r"[ ()]", "", pedida):
        errores.append("cambió los números que pidió el backend")

    # SymPy no entiende la redacción: esto solo compara los números que aparecen.
    if numeros(ejercicio["enunciado"]) != numeros(expresion):
        avisos.append("los números del enunciado no son los de la expresión")
    return {"correcta": correcta, "errores": errores, "avisos": avisos}
