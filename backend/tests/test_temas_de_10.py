"""Sistemas y ecuaciones cuadráticas."""

import pytest

from app import asistente
from app.dibujo import dibujar
from app.temas_de_10 import CUADRATICAS, SISTEMAS, leer_valores
from app.verificador import raices, resolver_sistema


def cumple(expresion, valores):
    """Segunda comprobación, sin SymPy: se reemplazan las letras y se hacen las cuentas."""
    for ecuacion in expresion.split(" ; "):
        izquierda, derecha = (
            eval(lado.replace("^", "**"), {"__builtins__": {}}, valores)
            for lado in ecuacion.split(" = "))
        if izquierda != derecha:
            return False
    return True


@pytest.mark.parametrize(("nombre", "tema"), [("sistemas", SISTEMAS), ("cuadraticas", CUADRATICAS)])
def test_soluciones_y_opciones(cliente, bd, nombre, tema):
    filas = bd.execute("SELECT parametros FROM plantillas WHERE tema = %s", (nombre,)).fetchall()
    assert {f["parametros"]["tipo"] for f in filas} == set(tema.tipos)
    for fila in filas:
        posibles = tema.expresiones_posibles(fila["parametros"])
        assert len(posibles) >= 40
        for expresion in posibles[:: max(1, len(posibles) // 60)]:
            valores = leer_valores(tema.solucion(expresion))
            if nombre == "sistemas":
                assert cumple(expresion, dict(valores))
            else:
                assert len({n for _, n in valores}) == 2
                assert all(cumple(expresion, {"x": n}) for _, n in valores)
            opciones = tema.crear_opciones(expresion, "")
            assert len(set(opciones)) == 4 and opciones.count(tema.solucion(expresion)) == 1
            assert sum(tema.comprobar(o, expresion) for o in opciones) == 1
            dibujar(nombre, expresion), dibujar(nombre, expresion, resuelto=True)


def test_verificador():
    assert resolver_sistema("x + y = 8 ; x - y = 2") == {"x": 5, "y": 3}
    assert raices("x^2 - 5*x + 6 = 0") == {2, 3}
    for malo in ("x + y = 8 ; x + y = 8", "x + y = 8 ; x + y = 9", "2*x + y = 8 ; y = 1"):
        with pytest.raises(ValueError):
            resolver_sistema(malo)
    with pytest.raises(ValueError):
        raices("x^2 = 7")


def test_textos():
    assert SISTEMAS.ver_expresion("2*x + y = 11 ; x + y = 8") == "2x + y = 11, x + y = 8"
    assert SISTEMAS.resolver("2*x + y = 13 ; x + y = 8") == (
        "x = 5, y = 3: 2 × 5 + 3 = 13, 5 + 3 = 8")
    assert CUADRATICAS.resolver("x^2 = 25") == "$x^2 = 25$: x = 5, x = -5"


def test_dibujos():
    sistema = dibujar("sistemas", "2*x + y = 13 ; x - y = 2")
    assert [t["pieza"] for t in sistema["ecuaciones"][0]["izquierda"]] == ["bolsa", "caja"]
    assert sistema["ecuaciones"][1]["izquierda"][1] == {
        "cantidad": 1, "pieza": "caja", "contenido": None, "resta": True}
    resuelto = dibujar("sistemas", "2*x + y = 13 ; x + y = 8", resuelto=True)
    assert [t["contenido"] for t in resuelto["ecuaciones"][0]["izquierda"]] == [5, 3]
    assert dibujar("cuadraticas", "x^2 = 25") == {
        "tipo": "area", "ancho": ["x"], "alto": ["x"], "celdas": [["25"]]}
    assert dibujar("cuadraticas", "x^2 - 5*x + 6 = 0") is None


def test_el_chat_no_dice_ni_un_valor():
    ejercicio = {"enunciado": "¿Cuánto valen x e y si x + y = 8, x - y = 2?",
                 "respuesta": "x = 5, y = 3"}
    assert asistente._revela("La x vale 5.", "ayuda", ejercicio)
    assert not asistente._revela("Suma las dos ecuaciones.", "ayuda", ejercicio)
