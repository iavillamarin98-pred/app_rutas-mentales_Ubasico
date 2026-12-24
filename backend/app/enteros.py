"""Tema Enteros: elige los números y prepara las opciones. Todo esto lo hace Python, no la IA."""

import random
import re

from app.verificador import calcular, normalizar, numeros, revisar_enunciado

# Lo que cambia de un tema a otro en el pedido a la IA.
RESPUESTA_DE_LA_IA = {"type": "integer"}
REGLA_DE_RESPUESTA = '"respuesta": el resultado exacto, un número entero. No lo digas en el enunciado.'

SIMBOLOS = {"*": "×", "/": "÷"}


def expresiones_posibles(parametros: dict) -> list[str]:
    """Todas las operaciones que permite la plantilla, por ejemplo '3 + (-5)'."""
    operacion, maximo = parametros["operacion"], parametros["maximo"]
    valores = [n for n in range(-maximo, maximo + 1) if n != 0]
    expresiones = []
    for a in valores:
        for b in valores:
            if a > 0 and b > 0:
                continue  # siempre hay al menos un negativo
            if parametros["formato"] == "historia" and a * b > 0:
                continue  # en las historias uno sube y el otro baja
            # En la división, "a" es el resultado: así siempre es exacta.
            primero = a * b if operacion == "/" else a
            if operacion == "/" and primero > 0 and b > 0:
                continue
            segundo = f"({b})" if b < 0 else str(b)
            expresiones.append(f"{primero} {operacion} {segundo}")
    return expresiones


def elegir(libres: list[str]) -> str:
    return random.choice(libres)


def nivel(expresion: str, parametros: dict) -> int:
    """1 si los números están en la mitad baja del rango de la plantilla; si no, 2."""
    primero, _, segundo = expresion.replace("(", "").replace(")", "").split()
    if parametros["operacion"] == "/":
        # 40 ÷ 5 es fácil aunque 40 sea grande: cuentan el resultado y el divisor.
        primero = calcular(expresion)
    return 1 if 2 * max(abs(int(primero)), abs(int(segundo))) <= parametros["maximo"] else 2


def para_mostrar(expresion: str) -> str:
    for viejo, nuevo in SIMBOLOS.items():
        expresion = expresion.replace(viejo, nuevo)
    return expresion


def mensaje(expresion: str, parametros: dict) -> str:
    texto = f"Operación: {para_mostrar(expresion)}"
    if parametros["formato"] == "calculo":
        texto += (
            "\nEl enunciado es una pregunta que contiene la operación copiada exactamente "
            "así, con sus signos. Por ejemplo: ¿Cuánto es (operación)?"
        )
    return texto


def verificar(propuesta: dict, expresion: str, parametros: dict) -> tuple[str, list[str]]:
    """Compara lo que respondió la IA con la operación que pidió el backend.

    Devuelve la respuesta de SymPy y la lista de errores. Lista vacía = se puede usar.
    """
    correcta = calcular(expresion)
    errores = revisar_enunciado(propuesta["enunciado"], numeros(expresion))
    if propuesta["respuesta"] != correcta:
        errores.append("la respuesta de la IA no coincide con SymPy")
    # "A 5 metros de profundidad" puede responderse 5 o -5: el signo debe verse.
    if re.search(r"profundidad|bajo (cero|el nivel|el mar|el agua)", propuesta["enunciado"].lower()):
        errores.append("no queda claro si la respuesta lleva signo")
    # En un cálculo directo, el estudiante debe ver la operación tal cual, con sus signos.
    if parametros["formato"] == "calculo" and normalizar(expresion) not in normalizar(
        propuesta["enunciado"]
    ):
        errores.append("el enunciado no muestra la operación pedida")
    return str(correcta), errores


def crear_opciones(expresion: str, respuesta: str) -> list[str]:
    """La respuesta y 3 errores comunes, en orden al azar."""
    primero, _, segundo = expresion.replace("(", "").replace(")", "").split()
    a, b = int(primero), int(segundo)
    correcta = int(respuesta)
    errores_comunes = [
        -correcta,            # equivocarse de signo
        a + b, a - b,         # confundir la operación
        abs(a) + abs(b),      # olvidar los signos
        correcta + 1, correcta - 1, correcta + 2, correcta - 2,
    ]
    # dict.fromkeys quita los repetidos y conserva el orden.
    distintos = [n for n in dict.fromkeys(errores_comunes) if n != correcta]
    opciones = [str(n) for n in (correcta, *distintos[:3])]
    random.shuffle(opciones)
    return opciones


def resolver(expresion: str) -> str:
    return f"{para_mostrar(expresion)} = {calcular(expresion)}"
