"""Funciones e inecuaciones."""

import re

import pytest

from app import contenido
from app.dibujo import dibujar
from app.temas_de_1bgu import FUNCIONES, INECUACIONES
from app.verificador import pendiente


def cumple(inecuacion, x):
    """Segunda comprobación, sin SymPy: se pone un número en el lugar de x."""
    return eval(inecuacion, {"__builtins__": {}}, {"x": x})


@pytest.mark.parametrize(("nombre", "tema"), [
    ("funciones", FUNCIONES), ("inecuaciones", INECUACIONES)])
def test_soluciones_y_opciones(cliente, bd, nombre, tema):
    filas = bd.execute(
        "SELECT tema, parametros FROM plantillas WHERE tema = %s", (nombre,)).fetchall()
    assert {f["parametros"]["tipo"] for f in filas} == set(tema.tipos)
    for fila in filas:
        posibles = tema.expresiones_posibles(fila["parametros"])
        assert len(posibles) >= 100
        for expresion in posibles[:: max(1, len(posibles) // 50)]:
            solucion = tema.solucion(expresion)
            if nombre == "inecuaciones":
                assert all(cumple(solucion, x) == cumple(expresion, x) for x in range(-60, 61))
            opciones = tema.crear_opciones(expresion, "")
            assert len(set(opciones)) == 4 and opciones.count(tema.ver_respuesta(solucion)) == 1
            assert "None" not in tema.resolver(expresion)
            dibujar(nombre, expresion), dibujar(nombre, expresion, resuelto=True)
            for idioma in ("en", "pt"):
                texto = contenido.enunciado(
                    fila | {"expresion": expresion, "enunciado": ""}, idioma)
                assert " si " not in texto and " y " not in texto


def test_textos():
    assert FUNCIONES.ver_expresion("f(4) ; f(x) = 2*x + 3") == "$f(4)$ si $f(x) = 2x + 3$"
    assert FUNCIONES.resolver("f(4) ; f(x) = 2*x + 3") == "$f(4) = 2 × 4 + 3 = 11$"
    assert FUNCIONES.resolver("f(3) ; f(x) = x^2 + 1") == "$f(3) = 3^2 + 1 = 10$"
    assert FUNCIONES.resolver("f(x) = 0 ; f(x) = 2*x + 6") == "$f(-3) = 2 × (-3) + 6 = 0$"
    assert FUNCIONES.resolver("(1, 9) ; (4, 3)") == "(3 - 9) ÷ (4 - 1) = -2"
    assert INECUACIONES.solucion("-2*x >= 6") == "x <= -3"
    assert INECUACIONES.ver_expresion("2*x + 3 >= 11") == r"$2x + 3 \ge 11$"


def test_pendiente_entera():
    assert pendiente("(1, 3)", "(4, 9)") == 2
    for otro in ("(4, 4)", "(1, 8)"):
        with pytest.raises((ValueError, AttributeError)):
            pendiente("(1, 3)", otro)


def test_dibujos():
    assert dibujar("funciones", "(1, 3) ; (4, 9)") == {"tipo": "plano", "puntos": [[1, 3], [4, 9]]}
    assert dibujar("funciones", "f(4) ; f(x) = 2*x + 3") is None
    antes = dibujar("inecuaciones", "2*x + 3 >= 11")
    assert antes["tipo"] == "inecuacion" and antes["signo"] == ">="
    assert dibujar("inecuaciones", "2*x + 3 >= 11", resuelto=True) == {
        "tipo": "semirrecta", "desde": 4, "incluido": True, "hacia": "derecha"}
    assert dibujar("inecuaciones", "-2*x > 6") is None
    assert not re.search("4", str(antes))
