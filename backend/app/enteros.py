"""Tema Enteros: elige los números y prepara las opciones. Todo esto lo hace Python, no la IA."""

import random

from app.verificador import calcular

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


def crear_opciones(expresion: str, respuesta: int) -> list[int]:
    """La respuesta y 3 errores comunes, en orden al azar."""
    primero, _, segundo = expresion.replace("(", "").replace(")", "").split()
    a, b = int(primero), int(segundo)
    errores_comunes = [
        -respuesta,           # equivocarse de signo
        a + b, a - b,         # confundir la operación
        abs(a) + abs(b),      # olvidar los signos
        respuesta + 1, respuesta - 1, respuesta + 2, respuesta - 2,
    ]
    # dict.fromkeys quita los repetidos y conserva el orden.
    distintos = [n for n in dict.fromkeys(errores_comunes) if n != respuesta]
    opciones = [respuesta, *distintos[:3]]
    random.shuffle(opciones)
    return opciones


def resolver(expresion: str) -> str:
    return f"{para_mostrar(expresion)} = {calcular(expresion)}"
