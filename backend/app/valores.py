"""Tema Valores: calcular una expresión cuando se conoce x.

Aquí una expresión se guarda junto con el valor de x: '2*x + 5 ; x = 3'.
"""

from app.formas import elegir_por_forma, opciones_numericas, para_mostrar, separar
from app.verificador import evaluar, normalizar, numeros, revisar_enunciado

RESPUESTA_DE_LA_IA = {"type": "integer"}
REGLA_DE_RESPUESTA = '"respuesta": el resultado exacto, un número entero. No lo digas en el enunciado.'

FORMAS = {
    1: ["x + {b} ; x = {x}", "x - {b} ; x = {x}", "{a}*x ; x = {x}"],
    2: ["{a}*x + {b} ; x = {x}", "{a}*x - {b} ; x = {x}"],
}
TODAS = FORMAS[2] + FORMAS[1]


def expresiones_posibles(parametros: dict) -> list[str]:
    return list(dict.fromkeys(
        forma.format(a=a, b=b, x=x)
        for forma in FORMAS[parametros["pasos"]]
        for a in range(2, 11)
        for b in range(1, parametros["maximo"] + 1)
        for x in range(1, 11)
    ))


def elegir(libres: list[str]) -> str:
    return elegir_por_forma(libres, TODAS)


def _partes(expresion: str) -> tuple[str, int]:
    formula, _, valor = expresion.partition(" ; x = ")
    return formula, int(valor)


def nivel(expresion: str, parametros: dict) -> int:
    """Fácil: x hasta 5 y resultado que no es negativo."""
    formula, x = _partes(expresion)
    _, n = separar(expresion, TODAS)
    resultado = n.get("a", 1) * x + n.get("b", 0) * (-1 if " - " in formula else 1)
    return 1 if x <= 5 and resultado >= 0 else 2


def mensaje(expresion: str, parametros: dict) -> str:
    formula, x = _partes(expresion)
    return (
        f"Expresión: {para_mostrar(formula)}\nValor: x = {x}\n"
        "El enunciado es una sola pregunta que contiene el valor y la expresión copiados "
        "exactamente así. Por ejemplo: Si (valor), ¿cuánto es (expresión)?"
    )


def verificar(propuesta: dict, expresion: str, parametros: dict) -> tuple[str, list[str]]:
    formula, x = _partes(expresion)
    correcta = evaluar(formula, x)
    enunciado = normalizar(propuesta["enunciado"])
    errores = revisar_enunciado(propuesta["enunciado"], numeros(expresion))
    if normalizar(para_mostrar(formula)) not in enunciado or f"x={x}" not in enunciado:
        errores.append("el enunciado no muestra la expresión y el valor de x")
    if propuesta["respuesta"] != correcta:
        errores.append("la respuesta de la IA no coincide con SymPy")
    return str(correcta), errores


def crear_opciones(expresion: str, respuesta: str) -> list[str]:
    forma, n = separar(expresion, TODAS)
    a, b, x = n.get("a", 1), n.get("b", 0), n["x"]
    signo = -1 if " - " in forma else 1
    confusiones = []
    if a > 1:
        confusiones += [
            int(f"{a}{x}") + signo * b,  # leer 2x con x = 3 como 23
            a + x + signo * b,           # sumar en vez de multiplicar
        ]
    if b:
        confusiones += [a * x - signo * b, a * x]  # cambiar el signo, olvidar el número
    return opciones_numericas(int(respuesta), confusiones)


def resolver(expresion: str) -> str:
    formula, x = _partes(expresion)
    con_numeros = formula.replace("*x", f" × {x}").replace("x", str(x))
    return f"{para_mostrar(formula)} con x = {x}: {con_numeros} = {evaluar(formula, x)}"
