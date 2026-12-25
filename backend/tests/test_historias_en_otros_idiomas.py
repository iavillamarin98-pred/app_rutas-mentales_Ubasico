"""Aventura en inglés y en portugués."""

import re

import pytest

from app import aventura, ia
from app.idiomas import parece_otro_idioma
from app.traducciones_de_historias import DE_HISTORIAS, HECHOS, IDEAS, MOTIVOS, PIEZAS
from app.verificador import numeros
from ayudas import con_token, crear_estudiante
from test_historias import escena_dada, escribir_todo

IDIOMAS = ("en", "pt")
NARRACION = {"en": "Aristotle and his companion look at {}.",
             "pt": "Aristóteles e seu companheiro olham {}."}


def test_no_falta_ninguna_traduccion():
    for paso in aventura.PASOS.values():
        assert paso.idea in IDEAS and paso.hecho in HECHOS and paso.pregunta in HECHOS
    for piezas in (aventura.LUGARES, aventura.MOMENTOS, aventura.PERSONAJES, aventura.DECORADO,
                   aventura.OBJETOS):
        assert set(piezas.values()) <= set(PIEZAS)
    assert set(aventura.MOTIVOS) == set(MOTIVOS)
    for texto in (aventura.INSTRUCCIONES, aventura.PEDIDO_INICIAL, aventura.PEDIDO_DE_ESCENA,
                  aventura.TITULO_DE_RESERVA, aventura.OBJETIVO_DE_RESERVA,
                  *aventura.AVANCE, *aventura.NARRACIONES_DE_RESERVA):
        assert texto in DE_HISTORIAS


def test_conservan_los_huecos():
    for español, versiones in DE_HISTORIAS.items():
        for version in versiones:
            # {ps} puede repetirse: en inglés se dice "x coins" y "b coins".
            assert set(re.findall(r"\{\w+\}", version)) == set(re.findall(r"\{\w+\}", español))
            assert ("-{a}" in version) == ("-{a}" in español)


@pytest.mark.parametrize("idioma", IDIOMAS)
@pytest.mark.parametrize("nombre", aventura.PASOS)
def test_cada_paso_en_otro_idioma(nombre, idioma):
    paso = aventura.PASOS[nombre]
    expresion = paso.expresiones()[-1]
    for numero in range(1, 6):
        escena = aventura.escena_de_reserva(numero, nombre, "llave", idioma)
        revisada, errores = aventura.armar_escena(escena, nombre, "llave", idioma)
        assert errores == [] and revisada["personajes"] == escena["personajes"]
        vista = aventura.mostrar_escena(escena, expresion)
        ejercicio = aventura.crear_ejercicio(nombre, "llave", expresion, idioma)
        textos = [vista["texto"], vista["dibujo"]["descripcion"], ejercicio["enunciado"]]
        for texto in textos:
            assert not re.search(r"[{}*¿¡ñ]|\b(el|hay|cofres?|llaves?)\b", texto.lower())
            assert not parece_otro_idioma(texto, idioma)
        # Los números son los mismos que en español.
        español = aventura.mostrar_escena(escena | {"idioma": "es", "narracion": ""}, expresion)
        assert re.findall(r"-?\d+", vista["texto"]) and sorted(
            re.findall(r"-?\d+", vista["texto"])) == sorted(re.findall(r"-?\d+", español["texto"]))
        assert vista["dibujo"]["cantidades"] == español["dibujo"]["cantidades"]
        assert numeros(ejercicio["enunciado"]) == numeros(
            aventura.crear_ejercicio(nombre, "llave", expresion)["enunciado"])


@pytest.mark.parametrize(("idioma", "texto"), [
    ("en", "Once again, Aristotle smiles. The sun is over the sea."),
    ("en", "Aristotle's hat falls. His companion laughs with a fisherman."),
    ("pt", "A luz dos barcos brilha. Aristóteles está feliz com o amigo."),
    ("pt", "Não há pressa. As ondas são calmas e o céu é azul."),
])
def test_textos_normales(idioma, texto):
    assert aventura.revisar_texto(texto, 220, idioma) == []


@pytest.mark.parametrize(("idioma", "texto"), [
    ("en", "They find three keys."), ("en", "There is blood on the sand."),
    ("en", "Aristotle drinks wine."), ("en", "Los amigos están en el puerto y hay un barco."),
    ("en", "They stole a boat."), ("pt", "Eles encontram duas chaves."),
    ("pt", "Aristóteles tem uma espada."), ("pt", "O barco afogou."),
    ("pt", "The boat is at the port and it is old."),
])
def test_textos_que_no_van(idioma, texto):
    assert aventura.revisar_texto(texto, 220, idioma)


@pytest.mark.parametrize(("idioma", "texto", "error"), [
    ("en", "They walk to the forest.", "habla de otro lugar"),
    ("pt", "Eles chegam à floresta.", "habla de otro lugar"),
    ("en", "Aristotle greets Plato.", "nombra a Plato"),
])
def test_lugares_y_nombres(idioma, texto, error):
    _, errores = aventura.armar_escena(
        escena_dada(titulo="Fim" if idioma == "pt" else "The end", narracion=texto),
        "pesar_uno", "llave", idioma)
    assert errores == [error]


def test_personajes():
    for idioma, texto in (("en", "His companion greets a fisherman."),
                          ("pt", "Seu companheiro cumprimenta um pescador.")):
        escena, errores = aventura.armar_escena(
            escena_dada(titulo="A", narracion=texto) | {"titulo": "Sol"}, "pesar_uno", "llave", idioma)
        assert escena["personajes"] == ["aristoteles", "companero", "pescador"]


@pytest.fixture
def ia_en_otro_idioma(monkeypatch):
    pedidos = []

    def responder(instrucciones, mensaje, esquema):
        pedidos.append(instrucciones + mensaje)
        idioma = "en" if "You write" in instrucciones else "pt"
        letra = chr(97 + len(pedidos))
        if "narracion" not in esquema["properties"]:
            return {"objetivo": NARRACION[idioma].format("mm"), "titulo": f"Sol {letra * 4}"}
        return {"titulo": "Sol", "narracion": NARRACION[idioma].format(letra * 40),
                "momento": "dia", "decorado": ["nube"]}
    monkeypatch.setattr(ia, "pedir_json", responder)
    return pedidos


@pytest.mark.parametrize(("idioma", "chest"), [("en", "chest"), ("pt", "baú")])
def test_recorrido(cliente, bd, ia_en_otro_idioma, idioma, chest):
    luna = con_token(crear_estudiante(cliente)) | {"Accept-Language": idioma}
    nueva = cliente.post("/historias/siguiente", json={"tema": "balanza"}, headers=luna).json()
    assert nueva["idioma"] == idioma
    escribir_todo()
    assert not any("Escribe" in pedido or "cofre" in pedido for pedido in ia_en_otro_idioma)
    historia = cliente.get(f"/historias/{nueva['id']}", headers=luna).json()
    assert historia["estado"] == "lista" and historia["idioma"] == idioma
    assert all(chest in e["texto"] for e in historia["escenas"])
    ejercicio = historia["escenas"][0]["ejercicio"]
    assert chest in ejercicio["enunciado"]
    correcta = bd.execute(
        "SELECT e.respuesta FROM ejercicios e JOIN asignaciones a ON a.ejercicio_id = e.id"
        " WHERE a.id = %s", (ejercicio["id"],)).fetchone()["respuesta"]
    respuesta = cliente.post(f"/ejercicios/{ejercicio['id']}/respuesta", headers=luna,
                             json={"respuesta": correcta, "segundos": 5}).json()
    assert respuesta["correcto"] and "porque" not in respuesta["explicacion"].replace(
        "porque", "" if idioma == "pt" else "porque")
    # Con la app en otro idioma recibe otra historia, y al volver retoma la suya.
    otra = cliente.post("/historias/siguiente", json={"tema": "balanza"},
                        headers=luna | {"Accept-Language": "es"}).json()
    assert otra["id"] != nueva["id"] and otra["idioma"] == "es"
    vuelta = cliente.post("/historias/siguiente", json={"tema": "balanza"}, headers=luna).json()
    assert vuelta["id"] == nueva["id"] and vuelta["escena_actual"] == 2
