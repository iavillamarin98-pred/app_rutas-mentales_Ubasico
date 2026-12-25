"""Pruebas de cursos, códigos de invitación y permiso del estudiante."""

import pytest

from app import cursos
from app.islas import ISLAS
from ayudas import con_token, crear_estudiante, crear_tutor

TODOS_LOS_TEMAS = [isla[0] for islas in ISLAS.values() for isla in islas]


@pytest.fixture
def tutor(cliente):
    return con_token(crear_tutor(cliente))


@pytest.fixture
def estudiante(cliente):
    return con_token(crear_estudiante(cliente))


def crear_curso(cliente, tutor, nombre="8.º A"):
    respuesta = cliente.post("/cursos", json={"nombre": nombre}, headers=tutor)
    assert respuesta.status_code == 201
    return respuesta.json()


def unirse(cliente, estudiante, codigo, acepto=True):
    datos = {"codigo": codigo, "acepto_permiso": acepto}
    return cliente.post("/inscripciones", json=datos, headers=estudiante)


def test_recorrido_completo(cliente, tutor, estudiante):
    curso = crear_curso(cliente, tutor)
    assert len(curso["codigo"]) == 6

    invitacion = cliente.get(f"/invitaciones/{curso['codigo']}", headers=estudiante).json()
    assert invitacion["curso"] == "8.º A"
    assert invitacion["rol_del_tutor"] == "docente"
    assert invitacion["que_vera_el_tutor"]
    # Mirar la invitación no inscribe.
    assert cliente.get("/inscripciones", headers=estudiante).json() == []

    assert unirse(cliente, estudiante, curso["codigo"]).status_code == 201
    assert cliente.get("/inscripciones", headers=estudiante).json() == [
        {"id": curso["id"], "curso": "8.º A", "tipo": "privado", "temas": TODOS_LOS_TEMAS}
    ]
    assert cliente.get("/cursos", headers=tutor).json() == [curso | {"estudiantes": 1}]
    lista = cliente.get(f"/cursos/{curso['id']}/estudiantes", headers=tutor).json()
    assert [e["apodo"] for e in lista] == ["Luna"]


def test_sin_permiso_no_hay_inscripcion(cliente, tutor, estudiante):
    codigo = crear_curso(cliente, tutor)["codigo"]
    assert unirse(cliente, estudiante, codigo, acepto=False).status_code == 422
    sin_campo = cliente.post("/inscripciones", json={"codigo": codigo}, headers=estudiante)
    assert sin_campo.status_code == 422
    assert cliente.get("/inscripciones", headers=estudiante).json() == []


def test_unirse_despues_no_borra_el_progreso(cliente, tutor, estudiante, bd):
    bd.execute("UPDATE estudiantes SET dracmas = 120, racha = 2, companero = 'sofia'")
    bd.commit()
    antes = cliente.get("/yo", headers=estudiante).json()
    unirse(cliente, estudiante, crear_curso(cliente, tutor)["codigo"])
    assert antes["dracmas"] == 120
    assert cliente.get("/yo", headers=estudiante).json() == antes


def test_unirse_dos_veces_cuenta_una(cliente, tutor, estudiante):
    codigo = crear_curso(cliente, tutor)["codigo"]
    for _ in range(2):
        assert unirse(cliente, estudiante, codigo).status_code == 201
    assert cliente.get("/cursos", headers=tutor).json()[0]["estudiantes"] == 1


def test_el_codigo_acepta_minusculas_guion_y_espacios(cliente, tutor, estudiante):
    codigo = crear_curso(cliente, tutor)["codigo"].lower()
    assert unirse(cliente, estudiante, f" {codigo[:3]}-{codigo[3:]} ").status_code == 201


def test_codigo_inexistente(cliente, estudiante):
    assert unirse(cliente, estudiante, "ZZZZZZ").status_code == 404
    assert cliente.get("/invitaciones/ZZZZZZ", headers=estudiante).status_code == 404


def test_un_tutor_no_ve_los_cursos_de_otro(cliente, tutor):
    curso = crear_curso(cliente, tutor)
    otro = con_token(crear_tutor(cliente, correo="otro@gmail.com"))
    assert cliente.get("/cursos", headers=otro).json() == []
    assert cliente.get(f"/cursos/{curso['id']}/estudiantes", headers=otro).status_code == 404


def test_cada_tipo_de_usuario_solo_usa_sus_rutas(cliente, tutor, estudiante):
    curso = crear_curso(cliente, tutor)
    assert cliente.post("/cursos", json={"nombre": "X"}, headers=estudiante).status_code == 403
    assert cliente.get("/cursos", headers=estudiante).status_code == 403
    assert cliente.get(f"/cursos/{curso['id']}/estudiantes", headers=estudiante).status_code == 403
    assert unirse(cliente, tutor, curso["codigo"]).status_code == 403
    assert cliente.get("/cursos").status_code == 401


def test_si_el_codigo_ya_existe_se_crea_otro(cliente, tutor, monkeypatch):
    letras = iter("AAAAAA" + "AAAAAA" + "BBBBBB")
    monkeypatch.setattr(cursos.secrets, "choice", lambda _: next(letras))
    assert crear_curso(cliente, tutor)["codigo"] == "AAAAAA"
    assert crear_curso(cliente, tutor)["codigo"] == "BBBBBB"


def test_nombre_vacio_no_permitido(cliente, tutor):
    assert cliente.post("/cursos", json={"nombre": "   "}, headers=tutor).status_code == 422


def test_salir_del_curso_conserva_el_progreso(cliente, tutor, estudiante):
    curso = crear_curso(cliente, tutor)
    unirse(cliente, estudiante, curso["codigo"])
    antes = cliente.get("/yo", headers=estudiante).json()
    ruta = f"/inscripciones/{curso['id']}"
    assert cliente.delete(ruta, headers=estudiante).status_code == 204
    assert cliente.get(f"/cursos/{curso['id']}/estudiantes", headers=tutor).json() == []
    assert cliente.get("/yo", headers=estudiante).json() == antes
    assert cliente.delete(ruta, headers=estudiante).status_code == 404


def test_solo_el_tutor_del_curso_saca_estudiantes(cliente, tutor, estudiante):
    curso = crear_curso(cliente, tutor)
    unirse(cliente, estudiante, curso["codigo"])
    lista = f"/cursos/{curso['id']}/estudiantes"
    ruta = f"{lista}/{cliente.get(lista, headers=tutor).json()[0]['id']}"
    otro = con_token(crear_tutor(cliente, correo="otro@gmail.com"))
    assert cliente.delete(ruta, headers=otro).status_code == 404
    assert cliente.delete(ruta, headers=estudiante).status_code == 403
    assert len(cliente.get(lista, headers=tutor).json()) == 1
    assert cliente.delete(ruta, headers=tutor).status_code == 204
    assert cliente.get(lista, headers=tutor).json() == []


def test_cambiar_el_codigo_anula_el_anterior(cliente, tutor, estudiante):
    curso = crear_curso(cliente, tutor)
    unirse(cliente, estudiante, curso["codigo"])
    nuevo = cliente.post(f"/cursos/{curso['id']}/codigo", headers=tutor).json()
    assert nuevo["codigo"] != curso["codigo"]
    otra = con_token(crear_estudiante(cliente, "Sol"))
    assert unirse(cliente, otra, curso["codigo"]).status_code == 404
    assert unirse(cliente, otra, nuevo["codigo"]).status_code == 201
    # Quien ya estaba no pierde su lugar.
    assert cliente.get("/cursos", headers=tutor).json()[0]["estudiantes"] == 2


def test_curso_abierto_sin_codigo_pero_con_permiso(cliente, estudiante):
    abiertos = cliente.get("/cursos-abiertos", headers=estudiante).json()
    assert "Tu apodo" in abiertos["que_veran_los_demas"]
    curso = abiertos["cursos"][0]
    assert curso["inscrito"] is False
    ruta = f"/cursos-abiertos/{curso['id']}/inscripcion"
    sin_permiso = cliente.post(ruta, json={"acepto_permiso": False}, headers=estudiante)
    assert sin_permiso.status_code == 422
    assert cliente.post(ruta, json={"acepto_permiso": True}, headers=estudiante).status_code == 201
    assert cliente.get("/cursos-abiertos", headers=estudiante).json()["cursos"][0]["inscrito"]
    assert cliente.delete(f"/inscripciones/{curso['id']}", headers=estudiante).status_code == 204


def test_a_un_curso_privado_no_se_entra_sin_codigo(cliente, tutor, estudiante):
    curso = crear_curso(cliente, tutor)
    lista = cliente.get("/cursos-abiertos", headers=estudiante).json()["cursos"]
    assert curso["id"] not in [c["id"] for c in lista]
    respuesta = cliente.post(
        f"/cursos-abiertos/{curso['id']}/inscripcion",
        json={"acepto_permiso": True}, headers=estudiante,
    )
    assert respuesta.status_code == 404


def test_un_tutor_no_administra_un_curso_abierto(cliente, tutor, estudiante):
    abierto = cliente.get("/cursos-abiertos", headers=estudiante).json()["cursos"][0]["id"]
    assert cliente.get("/cursos", headers=tutor).json() == []
    assert cliente.get(f"/cursos/{abierto}/estudiantes", headers=tutor).status_code == 404
    assert cliente.post(f"/cursos/{abierto}/codigo", headers=tutor).status_code == 404


def test_temas_y_nombre_de_un_curso_abierto(cliente, estudiante):
    curso = cliente.get("/cursos-abiertos", headers=estudiante).json()["cursos"][0]
    cliente.post(f"/cursos-abiertos/{curso['id']}/inscripcion",
                 json={"acepto_permiso": True}, headers=estudiante)

    def mio(idioma):
        cabecera = estudiante | {"Accept-Language": idioma}
        return cliente.get("/inscripciones", headers=cabecera).json()[0]
    assert mio("es")["curso"] == "Reto de Enteros" and mio("es")["temas"] == ["enteros"]
    assert mio("en")["curso"] not in ("Reto de Enteros", mio("pt")["curso"])
