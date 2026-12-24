"""Pruebas del tema Lenguaje algebraico."""

import pytest

from app import banco, ia
from app import lenguaje_algebraico as tema
from app.verificador import equivalentes
from ayudas import con_token, crear_estudiante, resolver
from test_banco import TRADUCCIONES, ia_buena, plantilla


def test_frases_opciones_y_niveles(cliente, bd):
    filas = bd.execute("SELECT * FROM plantillas WHERE tema = 'lenguaje_algebraico'").fetchall()
    assert len(filas) == 2
    todas = [(e, f["parametros"]) for f in filas for e in tema.expresiones_posibles(f["parametros"])]
    # Si dos expresiones tuvieran la misma frase, la frase sería ambigua.
    assert len(TRADUCCIONES) == len(todas) > 800
    assert {tema.nivel(*par) for par in todas} == {1, 2}
    for expresion, _ in todas[::7]:  # una de cada 7: SymPy es lento comparando todas
        opciones = tema.crear_opciones(expresion, "")
        assert len(opciones) == 4
        assert [equivalentes(o, expresion) for o in opciones].count(True) == 1


@pytest.mark.parametrize(
    ("expresion", "frase"),
    [
        ("x + 5", "un número más 5"), ("x - 5", "un número menos 5"),
        ("5 - x", "5 menos un número"), ("2*x", "el doble de un número"),
        ("4*x", "4 veces un número"), ("x/2", "la mitad de un número"),
        ("2*x + 5", "al doble de un número se le suma 5"),
        ("4*x - 5", "a 4 veces un número se le resta 5"),
        ("3*(x + 5)", "el triple de la suma de un número y 5"),
        ("3*(x - 5)", "el triple de la resta de un número menos 5"),
    ],
)
def test_frase(expresion, frase):
    assert tema.frase(expresion) == frase


@pytest.mark.parametrize(
    ("una", "otra", "iguales"),
    [
        ("2x + 6", "2*(x + 3)", True), ("5+x", "x + 5", True), ("x ÷ 2", "x/2", True),
        ("2·(x+3)", "2*x + 6", True), ("x - 5", "5 - x", False), ("2x + 3", "2*(x + 3)", False),
    ],
)
def test_equivalentes(una, otra, iguales):
    assert equivalentes(una, otra) is iguales


@pytest.mark.parametrize("texto", ["x**9", "__import__('os')", "y + 1", "x + 5 = 0", "x +", ""])
def test_expresiones_que_no_se_aceptan(texto):
    with pytest.raises(ValueError):
        equivalentes(texto, "x")


@pytest.mark.parametrize(
    ("enunciado", "respuesta", "sirve"),
    [
        ("¿Cómo se escribe «al doble de un número se le suma 5»?", "2x + 5", True),
        ("¿Cómo se escribe «Al doble de un número se le suma 5»?", "5 + 2*x", True),
        ("¿Cómo se escribe, con la letra x, «al doble de un número se le suma 5»?", "2x+5", True),
        ("¿Cómo se escribe «al doble de un número se le suma 5»?", "2(x + 5)", False),
        ("¿Cómo se escribe «el doble de un número y 5»?", "2x + 5", False),
        ("«al doble de un número se le suma 5» es 2x + 5, ¿verdad?", "2x + 5", False),
        ("«al doble de un número se le suma 5»", "2x + 5", False),
    ],
)
def test_verificar(enunciado, respuesta, sirve):
    propuesta = {"enunciado": enunciado, "respuesta": respuesta}
    correcta, errores = tema.verificar(propuesta, "2*x + 5", {})
    assert correcta == "2x + 5"
    assert (errores == []) is sirve


def test_del_banco_al_estudiante(cliente, bd, monkeypatch):
    monkeypatch.setattr(ia, "pedir_json", ia_buena)
    assert banco.generar_uno(plantilla(bd, "frase de dos pasos")) == "guardado"
    luna = con_token(crear_estudiante(cliente))
    pedido = {"tema": "lenguaje_algebraico"}
    ejercicio = cliente.post("/ejercicios/siguiente", json=pedido, headers=luna).json()
    assert ejercicio["tema"] == "lenguaje_algebraico"
    assert resolver(cliente, bd, luna, ejercicio).json()["correcto"] is True


def test_el_curso_abierto_no_mezcla_temas_del_banco_general(cliente, bd):
    luna = con_token(crear_estudiante(cliente))
    curso = cliente.get("/cursos-abiertos", headers=luna).json()["cursos"][0]["id"]
    ruta = f"/cursos-abiertos/{curso}/inscripcion"
    cliente.post(ruta, json={"acepto_permiso": True}, headers=luna)
    pedido = {"tema": "lenguaje_algebraico", "curso_id": curso}
    assert cliente.post("/ejercicios/siguiente", json=pedido, headers=luna).status_code == 404


def test_elegir_reparte_las_formas():
    libres = tema.expresiones_posibles({"pasos": 1, "maximo": 50})
    formas = [tema._separar(tema.elegir(libres))[0] for _ in range(200)]
    # Hay 147 sumas y restas y solo 18 de las otras; aun así salen a menudo.
    assert min(formas.count(f) for f in tema.FORMAS[1]) >= 15
