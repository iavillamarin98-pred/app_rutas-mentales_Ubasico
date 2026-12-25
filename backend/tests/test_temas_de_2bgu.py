"""Exponenciales, logaritmos, matrices y el repaso de 3.º."""

import re

import pytest

from app import asistente, contenido
from app.aventura import MODULOS
from app.dibujo import dibujar
from app.formas import separar
from app.repaso import TEMAS_DEL_REPASO, tema_de
from app.temas_de_2bgu import EXPONENCIALES, LOGARITMOS, MATRICES
from app.verificador import calcular_logaritmos, operar_matrices, resolver_exponencial


@pytest.mark.parametrize("nombre", ["exponenciales", "logaritmos", "matrices", "repaso"])
def test_soluciones_y_opciones(cliente, bd, nombre):
    tema = MODULOS[nombre]
    filas = bd.execute(
        "SELECT tema, parametros FROM plantillas WHERE tema = %s", (nombre,)).fetchall()
    if nombre != "repaso":
        assert {f["parametros"]["tipo"] for f in filas} == set(tema.tipos)
    for fila in filas:
        posibles = tema.expresiones_posibles(fila["parametros"])
        assert len(posibles) >= 20
        for expresion in posibles[:: max(1, len(posibles) // 40)]:
            opciones = tema.crear_opciones(expresion, "")
            propuesta = {"enunciado": tema.mensaje(expresion, fila["parametros"])
                         .split("Por ejemplo: ")[1]}
            respuesta, errores = tema.verificar(propuesta, expresion, fila["parametros"])
            assert errores == []
            assert len(set(opciones)) == 4 and opciones.count(respuesta) == 1
            assert "None" not in tema.resolver(expresion)
            assert tema.nivel(expresion, fila["parametros"]) in (1, 2)
            dibujar(nombre, expresion), dibujar(nombre, expresion, resuelto=True)
            for idioma in ("en", "pt"):
                texto = contenido.enunciado(fila | {"expresion": expresion, "enunciado": ""}, idioma)
                assert " si " not in texto and not texto.startswith("¿")


def test_todas_las_exponenciales_y_logaritmos():
    """Son pocas: se comprueban todas con potencias, sin SymPy."""
    for tema in (EXPONENCIALES, LOGARITMOS):
        for tipo in tema.tipos:
            for expresion in tema.expresiones_posibles({"tipo": tipo, "maximo": 9}):
                x = int(tema.solucion(expresion))
                if tipo.startswith("exponencial"):
                    izquierda, derecha = expresion.replace("^", "**").split(" = ")
                    assert eval(izquierda, {"x": x}) == int(derecha)
                elif tipo == "logaritmo con x":
                    base, n = map(int, re.findall(r"\d+", expresion))
                    assert base ** n == x


def test_verificador():
    assert resolver_exponencial("2^(x + 1) = 16") == 3
    assert calcular_logaritmos("log_2(32) - log_2(4)") == 3
    assert operar_matrices("[1, 2; 3, 4]*[0, 1; 1, 0]") == "[2, 1; 4, 3]"
    assert operar_matrices("[1, 2; 3, 4] - [2, 2; 2, 2]") == "[-1, 0; 1, 2]"
    assert operar_matrices("det [1, 2; 3, 4]") == "-2"
    for funcion, malo in ((resolver_exponencial, "2^x = 7"), (calcular_logaritmos, "log_2(6)"),
                          (operar_matrices, "[1, 2; 3, 4]"), (operar_matrices, "print(1)")):
        with pytest.raises(ValueError):
            funcion(malo)


def test_textos():
    assert EXPONENCIALES.ver_expresion("2^(x + 1) = 16") == "$2^{x + 1} = 16$"
    assert EXPONENCIALES.ver_expresion("f(3) ; f(x) = 5*2^x") == "$f(3)$ si $f(x) = 5 × 2^x$"
    assert EXPONENCIALES.resolver("f(3) ; f(x) = 5*2^x") == "$f(3) = 5 × 2^3 = 40$"
    assert EXPONENCIALES.resolver("2^(x + 1) = 16") == "$2^4 = 16$: x = 3"
    assert LOGARITMOS.resolver("log_2(8)") == r"$2^3 = 8$: $\log_2(8) = 3$"
    assert LOGARITMOS.resolver("log_2(8) + log_2(4)") == r"$\log_2(8) + \log_2(4) = 3 + 2 = 5$"
    assert LOGARITMOS.resolver("log_10(100)") == r"$10^2 = 100$: $\log_{10}(100) = 2$"
    assert MATRICES.ver_expresion("det [1, 2; 3, 4]") == (
        r"$\begin{pmatrix}1 & 2 \\ 3 & 4\end{pmatrix}$")


def test_dibujos():
    antes = {"tipo": "potencias", "base": 2, "pasos": [1], "meta": 8}
    assert dibujar("exponenciales", "2^x = 8") == dibujar("logaritmos", "log_2(8)") == antes
    assert dibujar("logaritmos", "log_2(8)", resuelto=True) == antes | {"pasos": [1, 2, 4, 8]}
    assert dibujar("matrices", "det [1, 2; 3, 4]") is None


def test_el_repaso_reconoce_cada_expresion(cliente):
    for nombre, tema in TEMAS_DEL_REPASO.items():
        for tipo in tema.tipos:
            for expresion in tema.expresiones_posibles({"tipo": tipo, "maximo": 6})[::7]:
                assert tema_de(expresion) == nombre
                separar(expresion, [f.molde for f in tema.tipos[tipo]])
    assert dibujar("repaso", "2*x + y = 13 ; x + y = 8")["tipo"] == "sistema"


@pytest.mark.parametrize(("respuesta", "mensaje", "revela"), [
    (r"$x \ge 5$", "Los valores son x ≥ 5.", True),
    (r"$x \ge 5$", "Los números mayores o iguales que cinco.", True),
    (r"$x \ge 5$", "Deja la x sola.", False),
    (r"$\begin{pmatrix}6 & 8 \\ 10 & 12\end{pmatrix}$", "La primera casilla es 6.", True),
    (r"$\begin{pmatrix}6 & 8 \\ 10 & 12\end{pmatrix}$", "Suma casilla por casilla.", False),
])
def test_el_chat_no_dice_la_respuesta(respuesta, mensaje, revela):
    ejercicio = {"enunciado": "¿Cuál es el resultado de 2x + 1 y 3?", "respuesta": respuesta}
    assert asistente._revela(mensaje, "ayuda", ejercicio) is revela
