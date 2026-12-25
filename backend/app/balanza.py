"""Tema Balanza: encontrar el valor de x que equilibra una ecuación."""

from app.formas import elegir_por_forma, opciones_numericas, para_mostrar, separar
from app.verificador import normalizar, numeros, resolver_ecuacion, revisar_enunciado

RESPUESTA_DE_LA_IA = {"type": "integer"}
REGLA_DE_RESPUESTA = '"respuesta": el valor de x, un número entero. No lo digas en el enunciado.'

FORMAS = {
    1: ["x + {b} = {c}", "x - {b} = {c}", "{a}*x = {c}"],
    2: ["{a}*x + {b} = {c}", "{a}*x - {b} = {c}"],
    3: ["{a}*x + {b}*x = {c}", "{a}*x - {b}*x = {c}"],  # primero se juntan las x
}
TODAS = FORMAS[3] + FORMAS[2] + FORMAS[1]


def expresiones_posibles(parametros: dict) -> list[str]:
    """Primero elige x y después calcula el otro lado: así x siempre es entero."""
    if parametros["pasos"] == 3:
        return [
            forma.format(a=a, b=b, c=x * (a - b if "-" in forma else a + b))
            for forma in FORMAS[3] for a in range(2, 9) for b in range(2, 7)
            # Al restar deben quedar al menos 2 x: con una sola ya estaría resuelta.
            if "-" not in forma or a - b >= 2
            for x in range(1, parametros["maximo"] + 1)
        ]
    expresiones = []
    for forma in FORMAS[parametros["pasos"]]:
        for a in range(2, 11) if "{a}" in forma else [1]:
            for b in range(1, parametros["maximo"] + 1) if "{b}" in forma else [0]:
                for x in range(1, parametros["maximo"] + 1):
                    c = a * x - b if "-" in forma else a * x + b
                    if c >= 0:  # en una balanza no hay pesos negativos
                        expresiones.append(forma.format(a=a, b=b, c=c))
    return expresiones


def elegir(libres: list[str]) -> str:
    return elegir_por_forma(libres, TODAS)


def nivel(expresion: str, parametros: dict) -> int:
    """Fácil: sin restas y con x en la mitad baja del rango."""
    signo = -1 if " - " in expresion else 1
    x = resolver_ecuacion(expresion)
    return 1 if signo == 1 and 2 * x <= parametros["maximo"] else 2


def mensaje(expresion: str, parametros: dict) -> str:
    return (
        f"Ecuación: {para_mostrar(expresion)}\n"
        "El enunciado es una sola pregunta que contiene la ecuación copiada exactamente así. "
        "Por ejemplo: ¿Qué valor de x equilibra la balanza (ecuación)?"
    )


def verificar(propuesta: dict, expresion: str, parametros: dict) -> tuple[str, list[str]]:
    correcta = resolver_ecuacion(expresion)
    errores = revisar_enunciado(propuesta["enunciado"], numeros(expresion))
    if normalizar(para_mostrar(expresion)) not in normalizar(propuesta["enunciado"]):
        errores.append("el enunciado no muestra la ecuación pedida")
    # Con 2x + 3x la IA casi nunca acierta. No importa: la respuesta que se guarda es la de SymPy.
    if parametros.get("pasos") != 3 and propuesta["respuesta"] != correcta:
        errores.append("la respuesta de la IA no coincide con SymPy")
    return str(correcta), errores


def crear_opciones(expresion: str, respuesta: str) -> list[str]:
    forma, n = separar(expresion, TODAS)
    a, b, c = n.get("a", 1), n.get("b", 0), n["c"]
    signo = -1 if " - " in forma else 1
    if forma in FORMAS[3]:
        juntas = a + signo * b
        # No dividir, restar en vez de dividir, dividir solo para uno, cambiar la operación.
        return opciones_numericas(int(respuesta), [c, c - juntas, c // a, juntas])
    confusiones = []
    if b:
        confusiones += [c + signo * b, c]        # no hacer lo contrario, olvidar el número
    if a > 1:
        confusiones += [c - signo * b, c - signo * b - a]  # no dividir, restar en vez de dividir
    return opciones_numericas(int(respuesta), confusiones)


def resolver(expresion: str) -> str:
    x = resolver_ecuacion(expresion)
    con_numeros = expresion.replace("*x", f" × {x}").replace("x", str(x))
    return f"x = {x}, porque {con_numeros}"
