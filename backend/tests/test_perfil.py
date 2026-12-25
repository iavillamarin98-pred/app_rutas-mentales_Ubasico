"""Pruebas del perfil y del avance por isla."""

import pytest

from app.banco import TEMAS
from app.islas import GRADOS, ISLAS
from ayudas import CLAVE, con_codigo, con_token, crear_estudiante, crear_tutor, resolver
from test_respuestas import entrar_al_reto, llenar, pedir


@pytest.fixture
def luna(cliente):
    return con_token(crear_estudiante(cliente))


def cambiar(cliente, quien, datos):
    return cliente.patch("/yo/perfil", json=datos, headers=quien)


def test_guarda_solo_lo_que_se_envia(cliente, luna):
    configuracion = {"idioma": "es", "modo_dislexia": True, "tamano_letra": 1.2, "nivel": 2}
    todo = {"companero": "sofia", "avatar": {"piel": "tono3"}, "configuracion": configuracion}
    assert cambiar(cliente, luna, todo).json() == todo | {"grado": "8egb"}
    assert cambiar(cliente, luna, {"avatar": {"piel": "tono1"}}).json() == todo | {
        "avatar": {"piel": "tono1"}, "grado": "8egb"
    }
    # null quita al compañero; no enviarlo lo deja como estaba.
    assert cambiar(cliente, luna, {"companero": None}).json()["companero"] is None
    yo = cliente.get("/yo", headers=luna).json()
    assert (yo["companero"], yo["configuracion"]) == (None, configuracion)
    assert cambiar(cliente, luna, {}).json()["configuracion"] == configuracion


def test_no_afecta_a_otros_ni_sirve_para_tutores(cliente, luna):
    sol, tutor = con_token(crear_estudiante(cliente, "Sol")), con_token(crear_tutor(cliente))
    cambiar(cliente, luna, {"companero": "rutin"})
    assert cliente.get("/yo", headers=sol).json()["companero"] is None
    assert cambiar(cliente, tutor, {"companero": "rutin"}).status_code == 403
    assert cliente.get("/yo/avance", headers=tutor).status_code == 403


@pytest.mark.parametrize("malo", [
    {"companero": "platon"}, {"grado": "7egb"}, {"grado": None}, {"avatar": {"piel": "x" * 41}}, {"avatar": None},
    {"configuracion": {str(n): 1 for n in range(31)}}, {"configuracion": {"a": {"b": 1}}},
])
def test_perfil_no_permitido(cliente, luna, malo):
    assert cambiar(cliente, luna, malo).status_code == 422


def test_avance_por_isla(cliente, bd, luna):
    islas = ["enteros", "lenguaje_algebraico", "terminos_semejantes", "valores", "balanza"]
    avance = cliente.get("/yo/avance", headers=luna).json()
    assert [isla["tema"] for isla in avance] == islas
    assert avance[0] == {
        "tema": "enteros", "nombre": "Enteros", "lugar": "Colina de los signos", "simbolo": "±",
        "abierta": False, "resueltos": 0, "al_primer_intento": 0, "juegos": ["memoria", "rompecabezas", "laberinto"],
    }

    llenar(bd)
    llenar(bd, "suma (reto)")
    resolver(cliente, bd, luna, pedir(cliente, luna))
    ejercicio = pedir(cliente, luna, entrar_al_reto(cliente, luna))
    resolver(cliente, bd, luna, ejercicio, bien=False)
    resolver(cliente, bd, luna, ejercicio)
    pedir(cliente, luna)  # mostrado sin resolver: no cuenta
    avance = cliente.get("/yo/avance", headers=luna).json()
    assert (avance[0]["resueltos"], avance[0]["al_primer_intento"]) == (2, 1)
    assert [isla["abierta"] for isla in avance] == [True, False, False, False, False]


def test_grado(cliente, bd):
    grados = [g["id"] for g in cliente.get("/grados").json()]
    assert grados == list(GRADOS) == list(ISLAS) and len(grados) == 6
    datos = {"apodo": "Sol", "contrasena": CLAVE, "grado": "9egb"} | con_codigo("sol@gmail.com")
    sol = con_token(cliente.post("/cuentas/estudiantes", json=datos))
    assert cliente.get("/yo", headers=sol).json()["grado"] == "9egb"
    assert cambiar(cliente, sol, {"companero": "rutin"}).json()["grado"] == "9egb"
    llenar(bd)
    for grado in grados:
        assert cambiar(cliente, sol, {"grado": grado}).json()["grado"] == grado
        mapa = cliente.get("/yo/avance", headers=sol).json()
        assert [isla["tema"] for isla in mapa] == [isla[0] for isla in ISLAS[grado]]


def test_cada_tema_esta_en_un_solo_grado():
    temas = [isla[0] for islas in ISLAS.values() for isla in islas]
    assert len(temas) == len(set(temas)) and set(TEMAS) <= set(temas)
