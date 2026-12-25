"""Pruebas de los temas por formas: polinomios, productos notables y factorización."""

import pytest

from app import banco, ia
from app.temas_por_formas import FACTORIZACION, POLINOMIOS, PRODUCTOS_NOTABLES, en_latex, polinomio
from app.verificador import equivalentes, evaluar
from ayudas import con_token, crear_estudiante, resolver

TEMAS = {"polinomios": POLINOMIOS, "productos_notables": PRODUCTOS_NOTABLES,
         "factorizacion": FACTORIZACION}


@pytest.mark.parametrize("nombre", TEMAS)
def test_soluciones_y_opciones(cliente, bd, nombre):
    tema = TEMAS[nombre]
    filas = bd.execute("SELECT parametros FROM plantillas WHERE tema = %s", (nombre,)).fetchall()
    assert {f["parametros"]["tipo"] for f in filas} == set(tema.tipos)
    for fila in filas:
        posibles = tema.expresiones_posibles(fila["parametros"])
        assert len(posibles) >= 30
        niveles = {tema.nivel(e, fila["parametros"]) for e in posibles}
        assert 1 in niveles
        for expresion in posibles[:: max(1, len(posibles) // 60)]:  # una muestra repartida
            correcta = tema.solucion(expresion)
            # Segunda comprobación, con números: vale lo mismo para varios x.
            assert all(evaluar(correcta, x) == evaluar(expresion, x) for x in (-3, 2, 7))
            opciones = tema.crear_opciones(expresion, "")
            assert len(set(opciones)) == 4 and opciones.count(en_latex(correcta)) == 1
            assert all(len(o) <= 60 and o.count("$") == 2 for o in opciones)
            assert sum(equivalentes(o.strip("$"), expresion) for o in opciones) == 1
        if nombre == "factorizacion":
            assert all("(" in tema.solucion(e) for e in posibles[:50])


def test_polinomio():
    assert polinomio(3, -1, 0) == "3*x^2 - x"
    assert polinomio(-1, 0, 5) == "-x^2 + 5"
    assert polinomio(1, 0, 4, 0, 0) == "x^4 + 4*x^2"


@pytest.mark.parametrize("texto", ["x^9", "2^44", "x^2^2", "x^", "9^(9)", "x**2"])
def test_exponentes_no_permitidos(texto):
    with pytest.raises(ValueError):
        equivalentes(texto, "x")


@pytest.mark.parametrize(("enunciado", "sirve"), [
    ("¿Cómo se desarrolla $(x + 3)^2$?", True),
    ("¿Cómo se desarrolla [E]?", True),
    ("¿Cómo se desarrolla [E]? ¿Y [E]?", False),
    ("¿Cómo se desarrolla (x + 3)^2?", False),
    ("¿Cómo se factoriza $(x + 3)^2$?", False),
    ("¿Cómo se desarrolla $(x + 3)^2$? Es $x^2 + 6x + 9$", False),
    ("Desarrolla $(x + 3)^2$.", False),
])
def test_verificar(enunciado, sirve):
    respuesta, errores = PRODUCTOS_NOTABLES.verificar({"enunciado": enunciado}, "(x + 3)^2", {})
    assert respuesta == "$x^2 + 6x + 9$" and (errores == []) is sirve


def test_llega_al_estudiante_y_abre_la_isla(cliente, bd, monkeypatch):
    monkeypatch.setattr(ia, "pedir_json", lambda instrucciones, mensaje, esquema: {
        "enunciado": "¿Cómo se factoriza [E]?"})
    fila = bd.execute("SELECT * FROM plantillas WHERE nombre = 'trinomio'").fetchone()
    assert banco.generar_uno(fila) == "guardado"
    luna = con_token(crear_estudiante(cliente))
    cliente.patch("/yo/perfil", json={"grado": "9egb"}, headers=luna)
    mapa = cliente.get("/yo/avance", headers=luna).json()
    assert [isla["abierta"] for isla in mapa] == [False, False, True]
    ejercicio = cliente.post(
        "/ejercicios/siguiente", json={"tema": "factorizacion"}, headers=luna).json()
    bien = resolver(cliente, bd, luna, ejercicio).json()
    assert bien["correcto"] and "=" in bien["explicacion"]
