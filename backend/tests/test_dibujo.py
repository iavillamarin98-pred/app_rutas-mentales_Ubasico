"""El dibujo de cada operación coincide con ella y no revela la respuesta."""

import pytest

from app.aventura import MODULOS
from app.dibujo import dibujar
from app.islas import ISLAS
from app.verificador import calcular, equivalentes, evaluar, resolver_ecuacion
from ayudas import con_token, crear_estudiante, resolver
from test_idiomas import guardar

TEMAS_REVISADOS = [isla[0] for grado in ("8egb", "9egb", "10egb") for isla in ISLAS[grado]]


def bolsas(cantidad, contenido=None, resta=False):
    return {"cantidad": cantidad, "pieza": "bolsa", "contenido": contenido, "resta": resta}


def manzanas(cantidad, resta=False):
    return {"cantidad": cantidad, "pieza": "manzana", "contenido": None, "resta": resta}


def total(terminos, x):
    return sum((-1 if t["resta"] else 1) * t["cantidad"] * (x if t["pieza"] == "bolsa" else 1)
               for t in terminos)


@pytest.mark.parametrize(("tema", "expresion", "esperado"), [
    ("balanza", "2*x + 3*x = 15", {"tipo": "ecuacion", "izquierda": [bolsas(2), bolsas(3)],
                                   "derecha": [manzanas(15)]}),
    ("terminos_semejantes", "9*x + 10 - 2*x",
     {"tipo": "expresion", "terminos": [bolsas(9), manzanas(10), bolsas(2, resta=True)]}),
    ("valores", "x + 2 ; x = 6", {"tipo": "expresion", "terminos": [bolsas(1, 6), manzanas(2)]}),
    ("enteros", "3 * (-4)", {"tipo": "expresion", "terminos": [bolsas(3, -4)]}),
    ("enteros", "-3 * 4", None),
    ("enteros", "-12 / 4", None),
    ("enteros", "-3 + 4", {"tipo": "recta", "inicio": -3, "cambio": 4}),
    ("enteros", "-3 - 4", {"tipo": "recta", "inicio": -3, "cambio": -4}),
    ("enteros", "-3 - (-4)", {"tipo": "recta", "inicio": -3, "cambio": None}),
    ("enteros", "-15 + (-9)", None),
    ("lenguaje_algebraico", "x + 4", None),
    ("polinomios", "3*x*(2*x + 5)",
     {"tipo": "area", "ancho": ["2x", "5"], "alto": ["3x"], "celdas": None}),
    ("polinomios", "3*x*(2*x - 5)", None),
    ("productos_notables", "(x + 3)^2",
     {"tipo": "area", "ancho": ["x", "3"], "alto": ["x", "3"], "celdas": None}),
    ("factorizacion", "6*x^2 + 48*x",
     {"tipo": "area", "ancho": None, "alto": None, "celdas": [["6x^2", "48x"]]}),
])
def test_dibujos(tema, expresion, esperado):
    assert dibujar(tema, expresion) == esperado


def test_al_acertar_se_abren_las_bolsas():
    dibujo = dibujar("balanza", "2*x + 3*x = 15", resuelto=True)
    assert dibujo["izquierda"] == [bolsas(2, 3), bolsas(3, 3)]
    assert dibujar("terminos_semejantes", "2*x + 3*x", resuelto=True)["terminos"] == [bolsas(5)]
    assert dibujar("enteros", "-3 - (-4)", resuelto=True)["cambio"] == 4


def test_todos_los_dibujos_valen_lo_mismo_que_su_expresion(cliente, bd):
    for fila in bd.execute("SELECT tema, parametros FROM plantillas WHERE curso_id IS NULL"):
        tema = fila["tema"]
        if tema not in TEMAS_REVISADOS:
            continue  # los de bachillerato tienen sus propias pruebas
        for expresion in MODULOS[tema].expresiones_posibles(fila["parametros"])[::5]:
            antes, despues = dibujar(tema, expresion), dibujar(tema, expresion, resuelto=True)
            assert (antes is None) == (despues is None)
            if antes is None:
                continue
            if antes["tipo"] == "ecuacion":
                x = resolver_ecuacion(expresion)
                assert total(antes["izquierda"], x) == total(antes["derecha"], x)
                assert all(t["contenido"] is None for t in antes["izquierda"])
            elif antes["tipo"] == "recta":
                assert despues["inicio"] + despues["cambio"] == calcular(expresion)
            elif antes["tipo"] == "sistema":
                for ecuacion in despues["ecuaciones"]:
                    lados = [sum((-1 if t["resta"] else 1) * t["cantidad"] * (t["contenido"] or 1)
                                 for t in ecuacion[lado]) for lado in ("izquierda", "derecha")]
                    assert lados[0] == lados[1]
            elif tema == "cuadraticas":
                assert int(despues["ancho"][0]) ** 2 == int(despues["celdas"][0][0])
            elif antes["tipo"] == "area":
                partes = [c for fila_ in despues["celdas"] for c in fila_]
                lados = [" + ".join(despues[lado]) for lado in ("ancho", "alto")]
                assert equivalentes(" + ".join(partes), expresion)
                assert equivalentes(f"({lados[0]})*({lados[1]})", expresion)
                assert None in (antes["celdas"], antes["ancho"])
            elif tema == "terminos_semejantes":
                assert total(antes["terminos"], 7) == total(despues["terminos"], 7) == evaluar(
                    expresion, 7)
            elif tema == "valores":
                formula, x = expresion.split(" ; x = ")
                assert total(antes["terminos"], int(x)) == evaluar(formula, int(x))


def test_llega_con_el_ejercicio_y_al_acertar(cliente, bd):
    luna = con_token(crear_estudiante(cliente))
    guardar(bd, "ecuación con términos semejantes", "2*x + 3*x = 15",
            ["x = 3", "x = 15", "x = 5", "x = 10"])
    ejercicio = cliente.post("/ejercicios/siguiente", json={"tema": "balanza"}, headers=luna).json()
    assert ejercicio["dibujo"]["izquierda"] == [bolsas(2), bolsas(3)]
    assert resolver(cliente, bd, luna, ejercicio, bien=False).json()["dibujo"] is None
    bien = resolver(cliente, bd, luna, ejercicio).json()
    assert bien["dibujo"]["izquierda"] == [bolsas(2, 3), bolsas(3, 3)]
