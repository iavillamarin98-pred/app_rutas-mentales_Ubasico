"""Pruebas del chat del estudiante. La IA es falsa: aquí se prueban los límites."""

import httpx
import pytest

from app import asistente, ia
from ayudas import con_token, crear_estudiante, crear_tutor
from test_respuestas import llenar, pedir


@pytest.fixture
def luna(cliente):
    return con_token(crear_estudiante(cliente))


@pytest.fixture
def dice(monkeypatch):
    """dice("a", "b"): la IA contesta "a" y, si se le vuelve a preguntar, "b"."""
    pedidos = []

    def preparar(*respuestas, tipo="matematicas"):
        def responder(instrucciones, mensaje, esquema):
            pedidos.append(mensaje)
            return {"tipo": tipo, "respuesta": respuestas[min(len(pedidos), len(respuestas)) - 1]}
        monkeypatch.setattr(ia, "pedir_json", responder)
        return pedidos
    return preparar


def preguntar(cliente, quien, mensaje, **mas):
    return cliente.post("/asistente", json={"mensaje": mensaje} | mas, headers=quien)


def ver(cliente, quien):
    return cliente.get("/asistente", headers=quien).json()


def test_conversacion_privada_y_borrable(cliente, luna, dice):
    pedidos = dice("Una variable es una letra que guarda un número.")
    r = preguntar(cliente, luna, "¿Qué es una variable?")
    assert r.status_code == 201 and r.json()["tipo"] == "matematicas"
    preguntar(cliente, luna, "¿Y para qué sirve?")
    assert "¿Qué es una variable?" in pedidos[1]  # recuerda lo anterior
    assert [m["autor"] for m in ver(cliente, luna)] == ["estudiante", "aristoteles"] * 2
    assert ver(cliente, con_token(crear_estudiante(cliente, "Sol"))) == []
    tutor = con_token(crear_tutor(cliente))
    assert cliente.get("/asistente", headers=tutor).status_code == 403
    assert cliente.delete("/asistente", headers=luna).status_code == 204
    assert ver(cliente, luna) == []


def test_no_da_el_resultado_del_ejercicio(cliente, bd, luna, dice):
    llenar(bd)  # la respuesta siempre es 1
    bd.execute("UPDATE ejercicios SET enunciado = '¿Cuánto es 8 + (-7)?'")
    bd.commit()
    ejercicio = pedir(cliente, luna)
    pedidos = dice("Es 1.", "Empieza en el 8 y retrocede.")
    r = preguntar(cliente, luna, "Dame la respuesta", ejercicio_id=ejercicio["id"])
    assert r.json()["mensaje"] == "Empieza en el 8 y retrocede." and len(pedidos) == 2
    assert "8 + (-7)" in pedidos[0]
    # Sin ejercicio_id, lo reconoce por los números.
    dice("El resultado es uno.")
    r = preguntar(cliente, luna, "cuanto es 8 mas -7")
    assert r.json()["mensaje"] == asistente.RESPUESTA_SIN_RESULTADO
    sol = con_token(crear_estudiante(cliente, "Sol"))
    assert preguntar(cliente, sol, "Ayuda", ejercicio_id=ejercicio["id"]).status_code == 404


@pytest.mark.parametrize("mensaje, respuesta, visibles, revela", [
    ("Da 12.", "12", {5, 7}, True),
    ("Son doce.", "12", {5, 7}, True),
    ("Suma 5 y 7.", "12", {5, 7}, False),
    ("Quita el 5 de los dos lados.", "5", {5, 10}, False),
    ("Entonces x = 5.", "5", {5, 10}, True),
    ("Queda 5x + 3.", "5x + 3", {2, 3}, True),
    ("Junta 2x y 3x.", "5x + 3", {2, 3}, False),
])
def test_reconoce_cuando_se_dice_el_resultado(mensaje, respuesta, visibles, revela):
    assert asistente._dice(mensaje, respuesta, visibles) is revela


def test_tampoco_resuelve_cuentas_escritas_ni_da_ejemplos_malos():
    assert asistente._revela("Da -5.", "cuánto es 3 + (-8)?", None)
    assert not asistente._revela("Empieza en el 3.", "cuánto es 3 + (-8)?", None)
    assert asistente._tiene_cuentas_malas("Por ejemplo: 3 + 5 = 9.")
    assert not asistente._tiene_cuentas_malas("Por ejemplo: 3 + (−5) = −2. En 2x + 5 = 11, resta.")


@pytest.mark.parametrize("mensaje", [
    "mi papá me pega", "un señor me toca", "Me quiero morir", "en el colegio me golpean", "tengo miedo de mi tío"])
def test_malestar_no_pasa_por_la_ia_ni_se_guarda(cliente, luna, monkeypatch, mensaje):
    monkeypatch.setattr(ia, "pedir_json", None)
    r = preguntar(cliente, luna, mensaje).json()
    assert r["tipo"] == "malestar" and "adulto de confianza" in r["mensaje"] and "911" in r["mensaje"]
    assert ver(cliente, luna) == []


def test_malestar_que_detecta_la_ia(cliente, luna, dice):
    dice("No pasa nada.", tipo="malestar")
    assert "adulto de confianza" in preguntar(cliente, luna, "ya no aguanto a nadie").json()["mensaje"]
    assert ver(cliente, luna) == []


@pytest.mark.parametrize("mensaje", [
    "mi correo es luna@gmail.com", "llámame al 099 123 4567", "vivo en la calle Bolívar"])
def test_datos_personales_no_se_guardan(cliente, luna, monkeypatch, mensaje):
    monkeypatch.setattr(ia, "pedir_json", None)
    assert preguntar(cliente, luna, mensaje).json()["tipo"] == "datos_personales"
    assert ver(cliente, luna) == []


@pytest.mark.parametrize("mensaje", [
    "me toca resolver 3 + 5", "¿por qué me pide sumar?", "tengo miedo del examen", "es muy difícil",
    "¿cuánto es 120 + 350 + 48?", "¿dónde vive la x?"])
def test_mensajes_normales_no_se_confunden(mensaje):
    texto = mensaje.lower()
    assert not asistente.DATOS_PERSONALES.search(texto)
    assert not asistente.SEÑALES_DE_MALESTAR.search(texto)


def test_otros_temas_limites_y_fallos(cliente, bd, luna, dice, monkeypatch):
    dice("El fútbol es genial.", tipo="otro")
    assert preguntar(cliente, luna, "¿Quién ganó el partido?").json()["mensaje"] == asistente.RESPUESTA_OTRO
    monkeypatch.setattr(asistente, "MENSAJES_GUARDADOS", 4)
    for _ in range(3):
        preguntar(cliente, luna, "Hola")
    assert len(ver(cliente, luna)) == 4
    monkeypatch.setattr(asistente, "PREGUNTAS_POR_RATO", 2)
    assert preguntar(cliente, luna, "Hola").status_code == 429
    monkeypatch.setattr(asistente, "PREGUNTAS_POR_RATO", 20)

    def apagado(*_):
        raise httpx.ConnectError("apagado")

    monkeypatch.setattr(ia, "pedir_json", apagado)
    assert preguntar(cliente, luna, "Hola").status_code == 503
    assert preguntar(cliente, luna, "").status_code == 422
