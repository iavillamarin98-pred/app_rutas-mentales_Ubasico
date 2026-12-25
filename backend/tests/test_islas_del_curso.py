"""Pruebas de las islas que el tutor elige para su curso."""

import pytest

from app.islas import ISLAS
from ayudas import con_token, crear_estudiante, crear_tutor, resolver
from test_banco import ia_buena, llenar, pedir

TODOS_LOS_TEMAS = [isla[0] for islas in ISLAS.values() for isla in islas]


@pytest.fixture
def aula(cliente, monkeypatch):
    """Un curso recién creado, sin islas, con Luna dentro."""
    monkeypatch.setattr("app.ia.pedir_json", ia_buena)
    tutor = con_token(crear_tutor(cliente))
    curso = cliente.post("/cursos", json={"nombre": "8.º A"}, headers=tutor).json()
    luna = con_token(crear_estudiante(cliente))
    datos = {"codigo": curso["codigo"], "acepto_permiso": True}
    cliente.post("/inscripciones", json=datos, headers=luna)
    return {"tutor": tutor, "luna": luna, "curso": curso["id"]}


def poner(cliente, aula, tema, desbloqueada=True, quien=None):
    return cliente.put(
        f"/cursos/{aula['curso']}/islas/{tema}",
        json={"desbloqueada": desbloqueada}, headers=quien or aula["tutor"],
    )


def quitar(cliente, aula, tema, quien=None):
    ruta = f"/cursos/{aula['curso']}/islas/{tema}"
    return cliente.delete(ruta, headers=quien or aula["tutor"])


def estados(cliente, aula):
    """Las islas que están en el curso, según el tutor."""
    datos = cliente.get(f"/cursos/{aula['curso']}/islas", headers=aula["tutor"]).json()
    islas = [isla for grado in datos["grados"] for isla in grado["islas"]]
    assert [isla["tema"] for isla in islas] == TODOS_LOS_TEMAS
    return {i["tema"]: i["desbloqueada"] for i in islas if i["desbloqueada"] is not None}


def lo_que_ve(cliente, aula):
    return cliente.get("/inscripciones", headers=aula["luna"]).json()[0]


def test_agregar_bloquear_desbloquear_y_quitar(cliente, bd, aula):
    llenar(bd, cantidad=3)
    assert estados(cliente, aula) == {} and lo_que_ve(cliente, aula)["islas"] == []
    assert pedir(cliente, aula["luna"], aula["curso"]).status_code == 403

    # La prepara, pero todavía no la ven.
    assert poner(cliente, aula, "enteros", False).status_code == 204
    assert estados(cliente, aula) == {"enteros": False}
    assert lo_que_ve(cliente, aula)["temas"] == []
    assert pedir(cliente, aula["luna"], aula["curso"]).status_code == 403

    poner(cliente, aula, "enteros")
    assert lo_que_ve(cliente, aula)["temas"] == ["enteros"]
    ejercicio = pedir(cliente, aula["luna"], aula["curso"]).json()
    resolver(cliente, bd, aula["luna"], ejercicio)
    assert lo_que_ve(cliente, aula)["islas"][0]["resueltos"] == 1

    # Quitarla no borra el avance.
    assert quitar(cliente, aula, "enteros").status_code == 204
    assert quitar(cliente, aula, "enteros").status_code == 404
    assert pedir(cliente, aula["luna"], aula["curso"]).status_code == 403
    reporte = cliente.get(f"/cursos/{aula['curso']}/reporte", headers=aula["tutor"]).json()
    assert reporte[0]["resueltos"] == 1
    # Por su cuenta la puede seguir practicando.
    assert pedir(cliente, aula["luna"]).status_code == 201


def test_se_puede_responder_lo_que_ya_estaba_en_pantalla(cliente, bd, aula):
    llenar(bd)
    poner(cliente, aula, "enteros")
    ejercicio = pedir(cliente, aula["luna"], aula["curso"]).json()
    poner(cliente, aula, "enteros", False)
    assert resolver(cliente, bd, aula["luna"], ejercicio).status_code == 200


def test_ve_islas_de_otro_grado_en_orden(cliente, aula):
    for tema in ("matrices", "polinomios", "valores"):
        poner(cliente, aula, tema)
    islas = lo_que_ve(cliente, aula)["islas"]
    assert [i["nombre"] for i in islas] == ["Valores", "Polinomios", "Matrices"]
    assert all(i["abierta"] and i["lugar"] and i["simbolo"] for i in islas)


def test_un_curso_antiguo_no_cambia_hasta_que_el_tutor_elige(cliente, bd, aula):
    bd.execute("UPDATE cursos SET islas_elegidas = false WHERE id = %s", (aula["curso"],))
    bd.commit()
    llenar(bd)
    antes = lo_que_ve(cliente, aula)
    assert (antes["temas"], antes["islas"]) == (TODOS_LOS_TEMAS, None)
    assert pedir(cliente, aula["luna"], aula["curso"]).status_code == 201

    poner(cliente, aula, "valores")
    assert lo_que_ve(cliente, aula)["temas"] == ["valores"]
    assert pedir(cliente, aula["luna"], aula["curso"]).status_code == 403


def test_solo_el_tutor_del_curso_y_temas_que_existen(cliente, aula):
    otro = con_token(crear_tutor(cliente, correo="otro@gmail.com"))
    for quien, codigo in ((otro, 404), (aula["luna"], 403)):
        assert poner(cliente, aula, "enteros", quien=quien).status_code == codigo
        assert quitar(cliente, aula, "enteros", quien=quien).status_code == codigo
        ruta = f"/cursos/{aula['curso']}/islas"
        assert cliente.get(ruta, headers=quien).status_code == codigo
    assert poner(cliente, aula, "fracciones").status_code == 422
