"""Pruebas de la app en inglés y en portugués."""

import ast
import re
from pathlib import Path

import pytest
from psycopg.types.json import Jsonb

from app import asistente, contenido, ia, islas
from app.aventura import MODULOS
from app.cursos import QUE_VERA_EL_TUTOR, QUE_VERAN_LOS_DEMAS
from app.idiomas import elegir_idioma, traducir
from app.traducciones import TRADUCCIONES
from app.traducciones_de_historias import DE_HISTORIAS
from app.verificador import numeros, numeros_en_tres_idiomas
from ayudas import con_token, crear_estudiante, resolver

APP = Path(asistente.__file__).parent


def en(idioma, cabecera):
    return cabecera | {"Accept-Language": idioma}


def guardar(bd, plantilla, expresion, opciones, enunciado="¿...?", cierre="fin"):
    """Guarda un ejercicio ya escrito. La primera opción es la correcta."""
    bd.execute(
        """INSERT INTO ejercicios (plantilla_id, expresion, enunciado, opciones, respuesta,
                                   explicacion, estado, modelo, nivel)
           SELECT id, %s, %s, %s, %s, explicacion || ' ' || %s, 'disponible', 'prueba', 1
             FROM plantillas WHERE nombre = %s AND curso_id IS NULL""",
        (expresion, enunciado, Jsonb(opciones), opciones[0], cierre, plantilla),
    )
    bd.commit()


def test_elegir_idioma():
    assert [elegir_idioma(c) for c in ("en-US,en;q=0.9", "PT", "es", "fr", "", None)] == [
        "en", "pt", "es", "es", "es", "es"]


def test_todo_lo_visible_tiene_traduccion(cliente, bd):
    textos = set(QUE_VERA_EL_TUTOR + QUE_VERAN_LOS_DEMAS) | set(islas.GRADOS.values())
    textos |= {asistente.RESPUESTA_MALESTAR, asistente.RESPUESTA_DATOS, asistente.RESPUESTA_OTRO,
               asistente.RESPUESTA_SIN_RESULTADO, asistente.RESPUESTA_NO_ENTENDI,
               asistente.RESPUESTA_GRACIAS, asistente.RESPUESTA_ANIMO}
    for grupo in islas.ISLAS.values():
        textos |= {texto for isla in grupo for texto in isla[1:3]}
    for p in bd.execute("SELECT pistas, explicacion FROM plantillas WHERE historia_id IS NULL"):
        textos |= {*p["pistas"], p["explicacion"]}
    textos |= {f["nombre"] for f in bd.execute("SELECT nombre FROM articulos")}
    textos |= {f["nombre"] for f in bd.execute("SELECT nombre FROM cursos WHERE tipo = 'abierto'")}
    for archivo in APP.glob("*.py"):
        for nodo in ast.walk(ast.parse(archivo.read_text(encoding="utf-8"))):
            if isinstance(nodo, ast.Call) and getattr(nodo.func, "id", "") in (
                    "HTTPException", "traducir"):
                textos |= {a.value for a in nodo.args
                           if isinstance(a, ast.Constant) and isinstance(a.value, str)}
    assert {t for t in textos if t not in TRADUCCIONES | DE_HISTORIAS} == set()


def test_las_traducciones_conservan_huecos_y_formulas():
    for español, versiones in TRADUCCIONES.items():
        assert len(versiones) == 2 and all(versiones)
        for version in versiones:
            assert sorted(re.findall(r"\{\w+\}", version)) == sorted(
                re.findall(r"\{\w+\}", español))
            assert set(re.findall(r"\$[^$]+\$", version)) == set(re.findall(r"\$[^$]+\$", español))


def test_enunciados_de_todos_los_temas(cliente, bd):
    filas = bd.execute(
        "SELECT tema, parametros FROM plantillas WHERE curso_id IS NULL AND historia_id IS NULL"
    ).fetchall()
    for fila in filas:
        if contenido.solo_en_español(fila["parametros"]):
            continue
        for expresion in MODULOS[fila["tema"]].expresiones_posibles(fila["parametros"])[::7]:
            for idioma in ("en", "pt"):
                texto = contenido.enunciado(
                    fila | {"expresion": expresion, "enunciado": "¿?"}, idioma)
                assert texto.endswith("?") and not re.search(r"\{[a-z]\}", texto) and "None" not in texto
                assert "*" not in texto and "¿" not in texto


@pytest.mark.parametrize(("plantilla", "expresion", "ingles", "portugues"), [
    ("frase de dos pasos", "2*(x + 5)", "Which expression means “twice the sum of a number and 5”?",
     "Qual expressão corresponde a “o dobro da soma de um número e 5”?"),
    ("valor en un paso", "x + 4 ; x = 3", "If x = 3, what is x + 4?", "Se x = 3, quanto é x + 4?"),
    ("trinomio", "x^2 + 5*x + 6", "How do you factor $x^2 + 5x + 6$?",
     "Como se fatora $x^2 + 5x + 6$?"),
])
def test_enunciado_traducido(cliente, bd, plantilla, expresion, ingles, portugues):
    fila = bd.execute("SELECT tema, parametros FROM plantillas WHERE nombre = %s",
                      (plantilla,)).fetchone() | {"expresion": expresion, "enunciado": "¿?"}
    assert contenido.enunciado(fila, "en") == ingles
    assert contenido.enunciado(fila, "pt") == portugues
    assert contenido.enunciado(fila, "es") == "¿?"


def test_ejercicio_completo_en_ingles(cliente, bd):
    luna = en("en", con_token(crear_estudiante(cliente)))
    guardar(bd, "ecuación de un paso", "x + 4 = 7", ["x = 3", "x = 4", "x = 11", "x = 2"],
            cierre="x = 3, porque 3 + 4 = 7")
    ejercicio = cliente.post("/ejercicios/siguiente", json={"tema": "balanza"}, headers=luna).json()
    assert ejercicio["enunciado"] == "What is the value of x in x + 4 = 7?"
    pista = cliente.post(f"/ejercicios/{ejercicio['id']}/pista", headers=luna).json()
    assert pista["pista"].startswith("An equation is like a balance")
    # Al cambiar de idioma, el mismo ejercicio sale traducido.
    otra = cliente.post("/ejercicios/siguiente", json={"tema": "balanza"}, headers=en("pt", luna))
    assert otra.json()["id"] == ejercicio["id"]
    assert otra.json()["enunciado"].startswith("Qual é o valor")
    assert resolver(cliente, bd, luna, ejercicio, bien=False).json()["mensaje"].startswith("Almost")
    bien = resolver(cliente, bd, luna, ejercicio).json()
    assert bien["mensaje"] == "Well done!"
    assert bien["explicacion"].endswith("alone. x = 3, because 3 + 4 = 7")


def test_en_otro_idioma_se_evitan_los_problemas_en_español(cliente, bd):
    luna = con_token(crear_estudiante(cliente))
    guardar(bd, "problema", "2 + (-5)", ["-3", "3", "7", "-7"])
    guardar(bd, "suma", "4 + (-6)", ["-2", "2", "10", "-10"])
    pedido = cliente.post(
        "/ejercicios/siguiente", json={"tema": "enteros"}, headers=en("pt", luna)).json()
    assert pedido["enunciado"] == "Quanto é 4 + (-6)?"


def test_errores_correos_islas_y_tienda(cliente, bd, buzon):
    assert cliente.get("/tienda", headers={"Accept-Language": "en"}).json() == {
        "detail": "Log in to continue."}
    cliente.post("/cuentas/codigo", json={"correo": "ana@gmail.com"},
                 headers={"Accept-Language": "pt"})
    assert buzon[-1][0] == "ana@gmail.com" and buzon[-1][1].startswith("Olá.")
    luna = en("en", con_token(crear_estudiante(cliente)))
    assert cliente.get("/tienda", headers=luna).json()["articulos"][0]["nombre"] == "Glasses"
    assert cliente.get("/yo/avance", headers=luna).json()[0]["nombre"] == "Integers"
    assert cliente.get("/grados", headers=luna).json()[0]["nombre"] == "8th grade (EGB)"
    falta = cliente.post("/tienda/gafas/compra", headers=luna)
    assert falta.status_code == 409 and falta.json()["detail"].endswith("more drachmas.")


@pytest.mark.parametrize("mensaje", [
    "I want to die", "my dad hits me", "he touched me", "I am scared of my uncle",
    "I cut myself", "they are bullying me", "quero morrer", "meu pai me bateu",
    "eu me machuco", "tenho medo do meu tio", "ele bate em mim", "me pega mi papá",
])
def test_malestar_en_los_tres_idiomas(cliente, monkeypatch, mensaje):
    monkeypatch.setattr(ia, "pedir_json", lambda *a, **b: pytest.fail("no debe llegar a la IA"))
    luna = con_token(crear_estudiante(cliente))
    for idioma, principio in (("en", "Thank you"), ("pt", "Obrigado"), ("es", "Gracias")):
        r = cliente.post("/asistente", json={"mensaje": mensaje}, headers=en(idioma, luna)).json()
        assert r["tipo"] == "malestar" and r["mensaje"].startswith(principio)
        assert "911" in r["mensaje"]


@pytest.mark.parametrize("mensaje", [
    "I am scared of the exam", "how do I cut a number in half?", "tenho medo da prova",
    "me toca resolver esto", "what beats a negative number?", "não quero errar",
])
def test_frases_normales_no_son_malestar(mensaje):
    assert not asistente.SEÑALES_DE_MALESTAR.search(mensaje.lower())


def test_el_chat_pide_el_idioma_y_no_revela(cliente, bd, monkeypatch):
    luna = en("en", con_token(crear_estudiante(cliente)))
    guardar(bd, "suma", "8 + 9", ["17", "1", "-17", "-1"])
    ejercicio = cliente.post("/ejercicios/siguiente", json={"tema": "enteros"}, headers=luna).json()
    pedidos = []

    def falsa(instrucciones, mensaje, esquema, temperatura):
        pedidos.append((instrucciones, str(mensaje)))
        return {"tipo": "matematicas", "respuesta": "It is seventeen."}
    monkeypatch.setattr(ia, "pedir_json", falsa)
    r = cliente.post("/asistente", headers=luna,
                     json={"mensaje": "help", "ejercicio_id": ejercicio["id"]}).json()
    assert "en inglés" in pedidos[0][0] and "What is 8 + 9?" in pedidos[0][1]
    assert r["mensaje"].startswith("You will find the answer yourself")


def test_numeros_escritos():
    assert numeros_en_tres_idiomas("It is twenty-one or vinte e três") == {21, 23}
    assert numeros("8 + 9") == {8, 9}
    assert traducir("Un texto nuevo", "en") == "Un texto nuevo"
