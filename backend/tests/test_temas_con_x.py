"""Pruebas de Términos semejantes, Valores y Balanza."""

import random

import pytest

from app import balanza, banco, ia, terminos_semejantes, valores
from app.verificador import equivalentes, evaluar, resolver_ecuacion
from ayudas import con_token, crear_estudiante, resolver
from test_banco import ia_buena

TEMAS = {
    "terminos_semejantes": terminos_semejantes, "valores": valores, "balanza": balanza,
}


@pytest.mark.parametrize("nombre", TEMAS)
def test_todo_lo_que_puede_salir_es_valido(cliente, bd, nombre):
    tema = TEMAS[nombre]
    filas = bd.execute("SELECT * FROM plantillas WHERE tema = %s", (nombre,)).fetchall()
    assert len(filas) >= 2
    azar = random.Random(1)
    for fila in filas:
        parametros = fila["parametros"]
        todas = tema.expresiones_posibles(parametros)
        assert len(todas) == len(set(todas)) >= 400
        assert {tema.nivel(e, parametros) for e in todas} == {1, 2}
        # SymPy es lento: se revisan 80 de cada plantilla, siempre las mismas.
        for expresion in azar.sample(todas, 80):
            propuesta = ia_buena("", tema.mensaje(expresion, parametros), {})
            respuesta, errores = tema.verificar(propuesta, expresion, parametros)
            assert errores == []
            opciones = tema.crear_opciones(expresion, respuesta)
            assert len(set(opciones)) == 4 and respuesta in opciones, expresion
            assert respuesta in tema.resolver(expresion)


@pytest.mark.parametrize(
    ("expresion", "respuesta", "explicacion"),
    [
        ("3*x + 5*x", "8x", "3x + 5x = 8x"),
        ("5*x - 4*x", "x", "5x - 4x = x"),
        ("3*x + 4 + 2*x", "5x + 4", "3x + 4 + 2x = 5x + 4"),
        ("5*x + 4 - 2*x", "3x + 4", "5x + 4 - 2x = 3x + 4"),
    ],
)
def test_terminos_semejantes(expresion, respuesta, explicacion):
    enunciado = f"¿Cómo se simplifica {expresion.replace('*', '')}?"
    buena = {"enunciado": enunciado, "respuesta": respuesta}
    assert terminos_semejantes.verificar(buena, expresion, {}) == (respuesta, [])
    assert terminos_semejantes.resolver(expresion) == explicacion
    for mala in ("9x", expresion, "no sé"):  # equivocada, sin simplificar, sin sentido
        assert terminos_semejantes.verificar(buena | {"respuesta": mala}, expresion, {})[1]
    otras = [o for o in terminos_semejantes.crear_opciones(expresion, respuesta) if o != respuesta]
    assert not any(equivalentes(o, expresion) for o in otras)


def test_valores():
    expresion = "2*x + 5 ; x = 3"
    buena = {"enunciado": "Si x = 3, ¿cuánto es 2x + 5?", "respuesta": 11}
    assert valores.verificar(buena, expresion, {}) == ("11", [])
    assert valores.verificar(buena | {"respuesta": 28}, expresion, {})[1]
    assert valores.verificar(buena | {"enunciado": "¿Cuánto es 2x + 5 con 3?"}, expresion, {})[1]
    assert "28" in valores.crear_opciones(expresion, "11")  # leer 2x como 23
    assert valores.resolver(expresion) == "2x + 5 con x = 3: 2 × 3 + 5 = 11"
    assert valores.resolver("x - 7 ; x = 3") == "x - 7 con x = 3: 3 - 7 = -4"


def test_balanza():
    expresion = "2*x + 5 = 11"
    buena = {"enunciado": "¿Qué valor de x equilibra 2x + 5 = 11?", "respuesta": 3}
    assert balanza.verificar(buena, expresion, {}) == ("3", [])
    assert balanza.verificar(buena | {"respuesta": 6}, expresion, {})[1]
    assert balanza.verificar(buena | {"enunciado": "¿Cuánto vale x en 2x = 11 - 5?"}, expresion, {})[1]
    con_marca = {"enunciado": "¿Qué valor equilibra la balanza (ecuación) 2x + 5 = 11?"}
    assert balanza.verificar(buena | con_marca, expresion, {})[1]
    assert balanza.resolver(expresion) == "x = 3, porque 2 × 3 + 5 = 11"


def test_sympy_rechaza_lo_que_no_sirve():
    for mala in ("2*x = 5", "x = x", "x = x + 1"):  # fracción, infinitas y ninguna solución
        with pytest.raises(ValueError):
            resolver_ecuacion(mala)
    with pytest.raises(ValueError):
        evaluar("x/2", 3)


@pytest.mark.parametrize("nombre", TEMAS)
def test_del_banco_al_estudiante(cliente, bd, monkeypatch, nombre):
    monkeypatch.setattr(ia, "pedir_json", ia_buena)
    fila = bd.execute("SELECT * FROM plantillas WHERE tema = %s LIMIT 1", (nombre,)).fetchone()
    assert banco.generar_uno(fila) == "guardado"
    luna = con_token(crear_estudiante(cliente))
    ejercicio = cliente.post("/ejercicios/siguiente", json={"tema": nombre}, headers=luna).json()
    resultado = resolver(cliente, bd, luna, ejercicio).json()
    assert resultado["correcto"] is True and resultado["explicacion"]
