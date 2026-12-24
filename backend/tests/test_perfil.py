"""Pruebas del perfil y del avance por isla."""

import pytest

from ayudas import con_token, crear_estudiante, crear_tutor, resolver
from test_respuestas import entrar_al_reto, llenar, pedir


@pytest.fixture
def luna(cliente):
    return con_token(crear_estudiante(cliente))


def cambiar(cliente, quien, datos):
    return cliente.patch("/yo/perfil", json=datos, headers=quien)


def test_guarda_solo_lo_que_se_envia(cliente, luna):
    configuracion = {"idioma": "es", "modo_dislexia": True, "tamano_letra": 1.2, "nivel": 2}
    todo = {"companero": "sofia", "avatar": {"piel": "tono3"}, "configuracion": configuracion}
    assert cambiar(cliente, luna, todo).json() == todo
    assert cambiar(cliente, luna, {"avatar": {"piel": "tono1"}}).json() == todo | {
        "avatar": {"piel": "tono1"}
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
    {"companero": "platon"}, {"avatar": {"piel": "x" * 41}}, {"avatar": None},
    {"configuracion": {str(n): 1 for n in range(31)}}, {"configuracion": {"a": {"b": 1}}},
])
def test_perfil_no_permitido(cliente, luna, malo):
    assert cambiar(cliente, luna, malo).status_code == 422


def test_avance_por_isla(cliente, bd, luna):
    islas = ["enteros", "lenguaje_algebraico", "terminos_semejantes", "valores", "balanza"]
    avance = cliente.get("/yo/avance", headers=luna).json()
    assert avance == [{"tema": t, "resueltos": 0, "al_primer_intento": 0} for t in islas]

    llenar(bd)
    llenar(bd, "suma (reto)")
    resolver(cliente, bd, luna, pedir(cliente, luna))
    ejercicio = pedir(cliente, luna, entrar_al_reto(cliente, luna))
    resolver(cliente, bd, luna, ejercicio, bien=False)
    resolver(cliente, bd, luna, ejercicio)
    pedir(cliente, luna)  # mostrado sin resolver: no cuenta
    avance = cliente.get("/yo/avance", headers=luna).json()
    assert avance[0] == {"tema": "enteros", "resueltos": 2, "al_primer_intento": 1}
