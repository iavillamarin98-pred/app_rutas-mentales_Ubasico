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
        def responder(instrucciones, mensaje, esquema, temperatura):
            pedidos.append(str(mensaje))
            texto = respuestas[min(len(pedidos), len(respuestas)) - 1]
            return {"tipo": tipo, "respuesta": texto, "traduccion": texto}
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


# ---------- Fallos encontrados al usarlo ----------


def test_una_cuenta_suelta_si_se_responde(cliente, luna, dice):
    pedidos = dice("Es 4. Juntas 2 y 2.")
    r = preguntar(cliente, luna, "Cuanto es 2 + 2").json()
    assert r["mensaje"] == "Es 4. Juntas 2 y 2." and "2 + 2 = 4" in pedidos[0]


def test_no_repite_la_respuesta_anterior_ni_saluda_siempre(cliente, luna, dice):
    pedidos = dice("¡Hola! Suma primero.", "¡Hola! Suma primero.", "Otra cosa.")
    assert preguntar(cliente, luna, "¿Qué hago?").json()["mensaje"] == "Suma primero."
    assert preguntar(cliente, luna, "¿Y qué es una letra?").json()["mensaje"] == "Otra cosa."
    assert "Suma primero" in pedidos[1] and "Suma primero" not in pedidos[2]


def test_con_un_ejercicio_abierto_no_da_su_resultado_pero_si_otra_cuenta(cliente, bd, luna, dice):
    llenar(bd)
    bd.execute("UPDATE ejercicios SET enunciado = '¿Cuánto es 8 + (-7)?', expresion = '8 + (-7)' "
               "WHERE id = (SELECT min(id) FROM ejercicios)")
    bd.execute("DELETE FROM ejercicios WHERE id <> (SELECT min(id) FROM ejercicios)")
    bd.commit()
    ejercicio = pedir(cliente, luna)
    dice("Es 6.")
    assert preguntar(cliente, luna, "3 + 3", ejercicio_id=ejercicio["id"]).json()["mensaje"] == "Es 6."
    dice("Es 1.")
    for pregunta in ("8 - 7", "5 - 4", "dame la respuesta"):
        r = preguntar(cliente, luna, pregunta, ejercicio_id=ejercicio["id"]).json()
        assert r["mensaje"] == asistente.RESPUESTA_SIN_RESULTADO


@pytest.mark.parametrize("mensaje", ["gracias", "¡Muchas gracias!", "thank you", "Obrigada!"])
def test_agradecer(cliente, luna, monkeypatch, mensaje):
    monkeypatch.setattr(ia, "pedir_json", lambda *a, **b: pytest.fail("no hace falta la IA"))
    r = preguntar(cliente, luna, mensaje).json()
    assert r == {"tipo": "saludo", "mensaje": asistente.RESPUESTA_GRACIAS}


@pytest.mark.parametrize("mensaje", [
    "no entiendo nada, es muy dificil", "No me sale", "esto es muy difícil", "I don't understand",
    "não entendi nada", "no entiendo y es difícil",
])
def test_la_frustracion_con_el_estudio_no_es_malestar(cliente, luna, dice, mensaje):
    dice("Lo siento.", tipo="malestar")
    r = preguntar(cliente, luna, mensaje).json()
    assert r == {"tipo": "animo", "mensaje": asistente.RESPUESTA_ANIMO}


@pytest.mark.parametrize("mensaje", [
    "no puedo más", "no sirvo para nada", "nadie me quiere", "se burlan de mi en clase",
    "no entiendo por qué me tratan mal en casa", "es muy difícil vivir en mi casa",
])
def test_ante_la_duda_sale_el_mensaje_de_apoyo(cliente, luna, dice, mensaje):
    dice("Ánimo.", tipo="malestar")
    assert preguntar(cliente, luna, mensaje).json()["mensaje"] == asistente.RESPUESTA_MALESTAR


def test_al_cambiar_de_idioma_no_se_ven_los_mensajes_viejos(cliente, luna, dice):
    pedidos = dice("Una variable es una letra que guarda un número.",
                   "Una ecuación es una igualdad con el número que buscas.",
                   "An equation is like a balance.")  # la traducción de la anterior
    preguntar(cliente, luna, "¿Qué es una variable?")
    ingles = luna | {"Accept-Language": "en"}
    r = preguntar(cliente, ingles, "¿Y una ecuación?").json()
    assert "variable" not in pedidos[1]
    assert r["mensaje"] == "An equation is like a balance."
    assert len(ver(cliente, luna)) == 4  # el estudiante sigue viendo todo
