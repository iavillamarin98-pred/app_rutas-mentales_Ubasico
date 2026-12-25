"""Comprueba con SymPy cada ejercicio antes de guardarlo. Viene de pruebas/verificador.py."""

import re

from sympy import (
    Eq, Ge, Gt, Integer, Le, Line, Lt, Matrix, Point, Set, Symbol, expand, log, simplify, solve,
    solve_univariate_inequality,
)
from sympy.parsing.sympy_parser import parse_expr

X, Y = Symbol("x"), Symbol("y")

# La IA a veces escribe símbolos bonitos; SymPy necesita los de programación.
CAMBIOS = {"−": "-", "–": "-", "×": "*", "·": "*", "÷": "/", ":": "/", "[": "(", "]": ")"}


def normalizar(texto: str) -> str:
    """Mismos símbolos y sin espacios ni paréntesis: '3 + (−5)' y '3+(-5)' son iguales."""
    for viejo, nuevo in CAMBIOS.items():
        texto = texto.replace(viejo, nuevo)
    return re.sub(r"[\s()]", "", texto)


def calcular(expresion: str) -> int:
    """Devuelve el resultado exacto o lanza ValueError si no se puede usar."""
    # parse_expr ejecuta texto como código, así que antes solo dejamos pasar
    # números, + - * / y paréntesis.
    if not re.fullmatch(r"[0-9+\-*/() ]{1,60}", expresion) or "**" in expresion or "//" in expresion:
        raise ValueError("expresión no permitida")
    try:
        resultado = parse_expr(expresion)
    except Exception as error:
        raise ValueError("expresión mal escrita") from error
    if not getattr(resultado, "is_Integer", False):
        raise ValueError("el resultado no es un número entero")
    return int(resultado)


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


def _tabla(unidades: str, decenas: str, union: str) -> dict[str, int]:
    """Del 2 al 99 en inglés o portugués. Sin el 1: "one" y "um" casi nunca son una cantidad."""
    sueltas = {p: n for n, p in enumerate(unidades.split(), start=2)}
    tabla = dict(sueltas)
    for i, decena in enumerate(decenas.split(), start=2):
        tabla[decena] = i * 10
        tabla |= {f"{decena}{union}{p}": i * 10 + n for p, n in sueltas.items() if n < 10}
        tabla[f"{decena}{union}{'one' if union == '-' else 'um'}"] = i * 10 + 1
    return tabla


OTRAS_PALABRAS = _tabla(
    "two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen "
    "sixteen seventeen eighteen nineteen",
    "twenty thirty forty fifty sixty seventy eighty ninety", "-",
) | _tabla(
    "dois três quatro cinco seis sete oito nove dez onze doze treze quatorze quinze "
    "dezesseis dezessete dezoito dezenove",
    "vinte trinta quarenta cinquenta sessenta setenta oitenta noventa", " e ",
)
BUSCAR_OTRAS = re.compile(
    r"\b(" + "|".join(sorted(OTRAS_PALABRAS, key=len, reverse=True)) + r")\b")


def numeros_en_tres_idiomas(texto: str) -> set[int]:
    return numeros(BUSCAR_OTRAS.sub(lambda m: str(OTRAS_PALABRAS[m[0]]), texto.lower()))


def tiene_numeros(texto: str, idioma: str) -> bool:
    """Por idioma: "once" es un número en español, pero no en inglés; "dos" no lo es en portugués."""
    if idioma == "es":
        return bool(numeros(texto))
    return bool(re.search(r"\d", texto) or BUSCAR_OTRAS.search(texto.lower()))


def numeros(texto: str) -> set[int]:
    """Números del texto, sin signo: '5 bajo cero' y '-5' cuentan igual."""
    texto = BUSCAR_PALABRAS.sub(lambda m: str(PALABRAS[m[0]]), texto.lower())
    return {int(n) for n in re.findall(r"\d+", texto)}


def equivalentes(una: str, otra: str) -> bool:
    """True si dos expresiones con x valen siempre lo mismo: 2(x + 3) y 6 + 2x."""
    return expand(_leer_expresion(una) - _leer_expresion(otra)) == 0


OPERADORES = {">": Gt, "<": Lt, ">=": Ge, "<=": Le}


def resolver_inecuacion(inecuacion: str) -> Set:
    """Todos los números que cumplen '2*x + 3 >= 11', como un conjunto de SymPy."""
    izquierda, signo, derecha = re.split(r" (>=|<=|>|<) ", inecuacion)
    relacion = OPERADORES[signo](_leer_expresion(izquierda), _leer_expresion(derecha))
    return solve_univariate_inequality(relacion, X, relational=False)


def pendiente(punto: str, otro: str) -> int:
    """'(1, 3)' y '(4, 9)' -> 2. Falla si no es entera."""
    p, q = (Point(*map(int, re.findall(r"-?\d+", texto))) for texto in (punto, otro))
    return _entero(Line(p, q).slope)


def resolver_exponencial(ecuacion: str) -> int:
    """'2^(x + 1) = 16' -> 3"""
    encaja = re.fullmatch(r"(\d{1,2})\^(?:x|\(x ([+-]) (\d)\)) = (\d{1,4})", ecuacion)
    if encaja is None:
        raise ValueError("expresión no permitida")
    base, signo, suma, resultado = encaja.groups()
    exponente = X + int(f"{signo}{suma}") if suma else X
    soluciones = [simplify(s) for s in solve(Eq(Integer(base) ** exponente, int(resultado)), X)]
    reales = [s for s in soluciones if s.is_real]
    if len(reales) != 1:
        raise ValueError("la ecuación no tiene una única solución")
    return _entero(reales[0])


def calcular_logaritmos(expresion: str) -> int:
    """'log_2(8) + log_2(4)' -> 5"""
    if not re.fullmatch(r"log_\d{1,2}\(\d{1,4}\)( [+-] log_\d{1,2}\(\d{1,4}\))?", expresion):
        raise ValueError("expresión no permitida")
    total = Integer(0)
    for signo, base, numero in re.findall(r"([+-]?) ?log_(\d+)\((\d+)\)", expresion):
        total += (-1 if signo == "-" else 1) * log(Integer(numero), Integer(base))
    return _entero(simplify(total))


def resolver_logaritmo(ecuacion: str) -> int:
    """'log_2(x) = 5' -> 32"""
    encaja = re.fullmatch(r"log_(\d{1,2})\(x\) = (\d{1,2})", ecuacion)
    if encaja is None:
        raise ValueError("expresión no permitida")
    base, resultado = map(int, encaja.groups())
    soluciones = solve(Eq(log(X, base), resultado), X)
    if len(soluciones) != 1:
        raise ValueError("la ecuación no tiene una única solución")
    return _entero(soluciones[0])


def operar_matrices(expresion: str) -> str:
    """'[1, 2; 0, 4] + [1, 1; 1, 1]' -> '[2, 3; 1, 5]'; 'det [1, 2; 0, 4]' -> '4'"""
    una = r"\[\d+, \d+; \d+, \d+\]"
    if not re.fullmatch(rf"det {una}|\d+\*{una}|{una}( [+-] |\*){una}", expresion):
        raise ValueError("expresión no permitida")
    matrices = [Matrix(2, 2, [int(n) for n in re.findall(r"\d+", m)])
                for m in re.findall(una, expresion)]
    if expresion.startswith("det "):
        return str(_entero(matrices[0].det()))
    if len(matrices) == 1:
        resultado = int(expresion.split("*")[0]) * matrices[0]
    elif "] + [" in expresion:
        resultado = matrices[0] + matrices[1]
    elif "] - [" in expresion:
        resultado = matrices[0] - matrices[1]
    else:
        resultado = matrices[0] * matrices[1]
    a, b, c, d = resultado
    return f"[{a}, {b}; {c}, {d}]"


def raices(ecuacion: str) -> set[int]:
    """Las soluciones de 'x^2 - 5*x + 6 = 0'. Falla si alguna no es entera."""
    izquierda, derecha = ecuacion.split("=")
    return {_entero(n) for n in solve(_leer_expresion(izquierda) - _leer_expresion(derecha), X)}


def resolver_sistema(sistema: str) -> dict[str, int]:
    """'x + y = 8 ; x - y = 2' -> {'x': 5, 'y': 3}. Falla si no hay una única solución."""
    ecuaciones = []
    for ecuacion in sistema.split(" ; "):
        izquierda, derecha = ecuacion.split("=")
        ecuaciones.append(_leer_expresion(izquierda, "xy") - _leer_expresion(derecha, "xy"))
    soluciones = solve(ecuaciones, [X, Y], dict=True)
    if len(soluciones) != 1 or set(soluciones[0]) != {X, Y}:
        raise ValueError("el sistema no tiene una única solución")
    return {"x": _entero(soluciones[0][X]), "y": _entero(soluciones[0][Y])}


def _leer_expresion(texto: str, letras: str = "x"):
    for viejo, nuevo in CAMBIOS.items():
        texto = texto.replace(viejo, nuevo)
    # Igual que en calcular(): se filtra ANTES de que parse_expr lo ejecute.
    # Los exponentes van con ^ y solo de 2 a 4: uno enorme bloquearía el servidor.
    if (not re.fullmatch(rf"[0-9{letras}+\-*/^() ]{{1,60}}", texto) or "**" in texto or "//" in texto
            or re.search(r"\^(?![2-4](?![\d^]))", texto)):
        raise ValueError("expresión no permitida")
    texto = texto.replace("^", "**")
    # 2x -> 2*x, 2(x + 1) -> 2*(x + 1), x(x + 1) -> x*(x + 1)
    texto = re.sub(rf"(?<=[0-9){letras}])\s*(?=[{letras}(])", "*", texto)
    try:
        return parse_expr(texto, local_dict={"x": X, "y": Y})
    except Exception as error:
        raise ValueError("expresión mal escrita") from error


def evaluar(expresion: str, x: int) -> int:
    """Valor exacto de una expresión cuando x vale ese número."""
    return _entero(_leer_expresion(expresion).subs(X, x))


def resolver_ecuacion(ecuacion: str) -> int:
    """El valor de x en '2*x + 5 = 11'. Falla si no hay una única solución entera."""
    izquierda, derecha = ecuacion.split("=")
    soluciones = solve(_leer_expresion(izquierda) - _leer_expresion(derecha), X)
    if len(soluciones) != 1:
        raise ValueError("la ecuación no tiene una única solución")
    return _entero(soluciones[0])


def _entero(resultado) -> int:
    if not resultado.is_Integer:
        raise ValueError("el resultado no es un número entero")
    return int(resultado)


def revisar_enunciado(enunciado: str, numeros_esperados: set[int]) -> list[str]:
    """Lo que debe cumplir el texto de la IA en cualquier tema. Lista vacía = bien."""
    errores = []
    if not 5 <= len(enunciado.strip()) <= 300:
        errores.append("el enunciado es demasiado corto o demasiado largo")
    if "¿" not in enunciado or "?" not in enunciado:
        errores.append("el enunciado no hace una pregunta")
    # A veces la IA copia del ejemplo la palabra que debía reemplazar.
    if re.search(r"\((operación|frase|expresión|valor|ecuación)\)", enunciado.lower()):
        errores.append("el enunciado copió una marca del ejemplo")
    if numeros(enunciado) != numeros_esperados:
        errores.append("los números del enunciado no son los pedidos")
    return errores
