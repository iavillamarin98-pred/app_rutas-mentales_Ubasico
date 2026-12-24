"""Tema Términos semejantes: juntar los términos que tienen x."""

from app.formas import armar_opciones, elegir_por_forma, para_mostrar, separar
from app.verificador import equivalentes, normalizar, numeros, revisar_enunciado

RESPUESTA_DE_LA_IA = {"type": "string"}
REGLA_DE_RESPUESTA = (
    '"respuesta": la expresión ya simplificada, con los términos juntos. '
    "No la escribas en el enunciado."
)

FORMAS = {
    "solo x": ["{a}*x + {b}*x", "{a}*x - {b}*x"],
    "con número": ["{a}*x + {c} + {b}*x", "{a}*x + {c} - {b}*x"],
}
TODAS = [forma for formas in FORMAS.values() for forma in formas]


def expresiones_posibles(parametros: dict) -> list[str]:
    valores = range(2, parametros["maximo"] + 1)
    return list(dict.fromkeys(
        forma.format(a=a, b=b, c=c)
        for forma in FORMAS[parametros["tipo"]]
        for a in valores
        for b in valores
        # Al restar, a > b: el resultado no es negativo ni desaparece la x.
        if "-" not in forma or a > b
        for c in (valores if "{c}" in forma else [0])
    ))


def elegir(libres: list[str]) -> str:
    return elegir_por_forma(libres, TODAS)


def nivel(expresion: str, parametros: dict) -> int:
    return 2 if "-" in expresion else 1


def _expresion(coeficiente: int, numero: int = 0) -> str:
    """(8, 4) -> '8*x + 4'. Escribe 'x' en vez de '1*x' y omite el + 0."""
    x = "x" if coeficiente == 1 else f"{coeficiente}*x"
    if numero == 0:
        return x
    return f"{x} {'+' if numero > 0 else '-'} {abs(numero)}"


def _simplificar(expresion: str) -> str:
    forma, n = separar(expresion, TODAS)
    coeficiente = n["a"] - n["b"] if "-" in forma else n["a"] + n["b"]
    return _expresion(coeficiente, n.get("c", 0))


def mensaje(expresion: str, parametros: dict) -> str:
    return (
        f"Expresión: {para_mostrar(expresion)}\n"
        "El enunciado es una sola pregunta que contiene la expresión copiada exactamente así. "
        "Por ejemplo: ¿Cómo se simplifica (expresión)?"
    )


def verificar(propuesta: dict, expresion: str, parametros: dict) -> tuple[str, list[str]]:
    correcta = _simplificar(expresion)
    if not equivalentes(correcta, expresion):  # SymPy también revisa nuestra cuenta
        raise ValueError("la simplificación de Python no coincide con SymPy")
    errores = revisar_enunciado(propuesta["enunciado"], numeros(expresion))
    if normalizar(para_mostrar(expresion)) not in normalizar(propuesta["enunciado"]):
        errores.append("el enunciado no muestra la expresión pedida")
    try:
        if not equivalentes(propuesta["respuesta"], expresion):
            errores.append("la respuesta de la IA no equivale a la expresión según SymPy")
        elif propuesta["respuesta"].count("x") != 1:
            errores.append("la IA no juntó los términos")
    except ValueError as error:
        errores.append(f"respuesta de la IA: {error}")
    return para_mostrar(correcta), errores


def crear_opciones(expresion: str, respuesta: str) -> list[str]:
    forma, n = separar(expresion, TODAS)
    a, b, c = n["a"], n["b"], n.get("c", 0)
    bien, al_reves = (a - b, a + b) if "-" in forma else (a + b, abs(a - b))
    confusiones = []
    if c:
        confusiones += [
            _expresion(bien + c),         # juntar también el número
            _expresion(al_reves or 1, c), # cambiar la operación
            _expresion(bien, -c),         # cambiar el signo del número
        ]
    else:
        confusiones += [
            str(bien),                    # olvidar la x
            _expresion(al_reves or 1),    # cambiar la operación
            _expresion(a * b),            # multiplicar en vez de juntar
        ]
    confusiones += [_expresion(bien + 1, c), _expresion(bien + 2, c), _expresion(bien + 3, c)]
    return armar_opciones(_simplificar(expresion), confusiones, equivalentes)


def resolver(expresion: str) -> str:
    return f"{para_mostrar(expresion)} = {para_mostrar(_simplificar(expresion))}"
