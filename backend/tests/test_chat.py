"""Pruebas del chat del tutor, sus plantillas y la revisión de historias."""

import httpx
import pytest

from app import banco, chat, ia
from ayudas import abrir_islas, con_token, crear_estudiante, crear_tutor
from test_banco import ia_buena, llenar, pedir


class IAFalsa:
    """Responde al chat lo que se le diga y guarda lo que recibió."""

    def __init__(self):
        self.pedido = {"ejercicios": [], "no_disponible": ""}
        self.recibido = []

    def __call__(self, instrucciones, mensaje, esquema):
        if instrucciones != chat.INSTRUCCIONES:
            return ia_buena(instrucciones, mensaje, esquema)
        self.recibido.append(mensaje)
        return self.pedido

    def elegir(self, *tipos, maximo=0, contexto="", no_disponible=""):
        self.pedido = {
            "ejercicios": [{"tipo": t, "maximo": maximo, "contexto": contexto} for t in tipos],
            "no_disponible": no_disponible,
        }


@pytest.fixture
def ia_falsa(monkeypatch):
    falsa = IAFalsa()
    monkeypatch.setattr(ia, "pedir_json", falsa)
    return falsa


@pytest.fixture
def aula(cliente):
    tutor = con_token(crear_tutor(cliente))
    curso = cliente.post("/cursos", json={"nombre": "8.º A"}, headers=tutor).json()
    abrir_islas(cliente, tutor, curso["id"], "enteros")
    luna = con_token(crear_estudiante(cliente))
    datos = {"codigo": curso["codigo"], "acepto_permiso": True}
    cliente.post("/inscripciones", json=datos, headers=luna)
    return {"tutor": tutor, "luna": luna, "curso": curso["id"], "ruta": f"/cursos/{curso['id']}"}


def escribir(cliente, aula, texto="sumas"):
    respuesta = cliente.post(
        f"{aula['ruta']}/chat", json={"mensaje": texto}, headers=aula["tutor"]
    )
    assert respuesta.status_code == 201
    return respuesta.json()


def test_del_pedido_al_estudiante(cliente, bd, aula, ia_falsa):
    llenar(bd)  # el banco general tiene una suma
    ia_falsa.elegir("resta", maximo=20)
    (propuesta,) = escribir(cliente, aula, "restas hasta 20")["propuestas"]
    assert (propuesta["tema"], propuesta["tipo"], propuesta["maximo"]) == ("enteros", "resta", 20)
    assert propuesta["nombre_del_tema"] == "Enteros"
    assert len(propuesta["ejemplos"]) == 3 and propuesta["ejercicios_posibles"] > 1000

    # Sin aprobar no cambia nada: el curso sigue con el banco general.
    fila = bd.execute("SELECT * FROM plantillas WHERE id = %s", (propuesta["id"],)).fetchone()
    assert fila["id"] not in [p["id"] for p in banco.plantillas_con_reserva()]
    assert " + " in pedir(cliente, aula["luna"], aula["curso"]).json()["enunciado"]
    bd.execute("UPDATE asignaciones SET resuelta_en = now()")
    bd.commit()

    ruta = f"{aula['ruta']}/plantillas/{propuesta['id']}"
    aprobada = cliente.post(f"{ruta}/aprobacion", headers=aula["tutor"])
    assert aprobada.json() == {"isla_a_la_vista": True}
    assert cliente.post(f"{ruta}/aprobacion", headers=aula["tutor"]).status_code == 404
    assert banco.generar_uno(fila) == "guardado"
    assert " - " in pedir(cliente, aula["luna"], aula["curso"]).json()["enunciado"]

    # Al retirarla, el curso vuelve al banco general.
    assert cliente.delete(ruta, headers=aula["tutor"]).status_code == 204
    assert cliente.get(f"{aula['ruta']}/plantillas", headers=aula["tutor"]).json() == []


def test_todo_el_catalogo_se_puede_proponer(cliente, bd, aula, ia_falsa):
    base = bd.execute("SELECT nombre FROM plantillas WHERE curso_id IS NULL").fetchall()
    assert {f["nombre"] for f in base} == set(chat.CATALOGO)
    for tipo in chat.CATALOGO:
        for maximo in (1, 0, 999):  # se ajusta a lo permitido
            ia_falsa.elegir(tipo, maximo=maximo)
            (propuesta,) = escribir(cliente, aula, f"hasta {maximo}")["propuestas"]
            assert chat.MINIMO <= propuesta["maximo"] <= chat.MAXIMO
            assert 3 <= propuesta["ejercicios_posibles"] < 100_000


def test_ignora_numeros_inventados_y_tipos_repetidos(cliente, aula, ia_falsa):
    ia_falsa.elegir("suma", "suma", maximo=37)
    (propuesta,) = escribir(cliente, aula, "quiero sumas")["propuestas"]
    assert propuesta["maximo"] == 10  # el de la plantilla base


def test_dice_lo_que_no_puede(cliente, aula, ia_falsa):
    ia_falsa.elegir("ecuación de dos pasos", maximo=20, no_disponible="dos incógnitas")
    respuesta = escribir(cliente, aula, "ecuaciones con 2 incógnitas, del 1 al 20")
    assert "Todavía no puedo crear: dos incógnitas." in respuesta["mensaje"]
    ia_falsa.elegir()
    respuesta = escribir(cliente, aula, "hola")
    assert respuesta["propuestas"] == [] and "¿Qué necesitas?" in respuesta["mensaje"]


def test_cada_curso_tiene_su_chat(cliente, aula, ia_falsa):
    escribir(cliente, aula, "mensaje del primero")
    otro = cliente.post("/cursos", json={"nombre": "8.º B"}, headers=aula["tutor"]).json()
    segundo = aula | {"ruta": f"/cursos/{otro['id']}"}
    escribir(cliente, segundo, "mensaje del segundo")
    assert "mensaje del primero" not in ia_falsa.recibido[1]
    escribir(cliente, aula, "otra vez en el primero")
    assert "mensaje del primero" in ia_falsa.recibido[2]
    assert "mensaje del segundo" not in ia_falsa.recibido[2]
    conversacion = cliente.get(f"{segundo['ruta']}/chat", headers=aula["tutor"]).json()
    assert [m["autor"] for m in conversacion] == ["tutor", "aristoteles"]


def test_solo_el_tutor_del_curso(cliente, aula, ia_falsa):
    ia_falsa.elegir("suma")
    propuesta = escribir(cliente, aula)["propuestas"][0]["id"]
    otro = con_token(crear_tutor(cliente, correo="otro@gmail.com"))
    curso_ajeno = cliente.post("/cursos", json={"nombre": "X"}, headers=otro).json()["id"]
    ruta = aula["ruta"]
    for quien, codigo in ((otro, 404), (aula["luna"], 403)):
        assert cliente.get(f"{ruta}/chat", headers=quien).status_code == codigo
        assert cliente.post(f"{ruta}/chat", json={"mensaje": "a"}, headers=quien).status_code == codigo
        assert cliente.get(f"{ruta}/plantillas", headers=quien).status_code == codigo
        assert cliente.get(f"{ruta}/por-revisar", headers=quien).status_code == codigo
        aprobar = f"{ruta}/plantillas/{propuesta}/aprobacion"
        assert cliente.post(aprobar, headers=quien).status_code == codigo
    # Tampoco pasando la plantilla ajena por un curso propio.
    aprobar = f"/cursos/{curso_ajeno}/plantillas/{propuesta}/aprobacion"
    assert cliente.post(aprobar, headers=otro).status_code == 404


def test_historias_con_contexto_y_revision(cliente, bd, aula, ia_falsa):
    ia_falsa.elegir("problema", contexto="partidos de fútbol")
    propuesta = escribir(cliente, aula, "historias de fútbol")["propuestas"][0]["id"]
    cliente.post(f"{aula['ruta']}/plantillas/{propuesta}/aprobacion", headers=aula["tutor"])
    fila = bd.execute("SELECT * FROM plantillas WHERE id = %s", (propuesta,)).fetchone()
    assert "partidos de fútbol" in fila["instrucciones"]
    for _ in range(2):
        assert banco.generar_uno(fila) == "guardado"

    lista = cliente.get(f"{aula['ruta']}/por-revisar", headers=aula["tutor"]).json()
    assert len(lista) == 2
    assert pedir(cliente, aula["luna"], aula["curso"]).status_code == 503
    for ejercicio, aprobado in zip(lista, (True, False)):
        ruta = f"{aula['ruta']}/ejercicios/{ejercicio['id']}/revision"
        assert cliente.post(ruta, json={"aprobado": aprobado}, headers=aula["tutor"]).status_code == 204
        assert cliente.post(ruta, json={"aprobado": True}, headers=aula["tutor"]).status_code == 404
    recibido = pedir(cliente, aula["luna"], aula["curso"]).json()
    assert recibido["enunciado"] == lista[0]["enunciado"]


def test_si_la_ia_falla_no_queda_nada_a_medias(cliente, bd, aula, monkeypatch):
    def apagada(*_):
        raise httpx.ConnectError("apagada")

    respuestas_malas = (apagada, lambda *_: {}, lambda *_: {"ejercicios": [{}], "no_disponible": ""})
    for falla in respuestas_malas:
        monkeypatch.setattr(ia, "pedir_json", falla)
        respuesta = cliente.post(
            f"{aula['ruta']}/chat", json={"mensaje": "sumas"}, headers=aula["tutor"]
        )
        assert respuesta.status_code == 503
    assert bd.execute("SELECT count(*) AS n FROM mensajes_chat").fetchone()["n"] == 0
