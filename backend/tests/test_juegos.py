"""Juegos: Memoria, Rompecabezas y Laberinto."""

import pytest

from app import juegos
from app.banco import TEMAS
from app.verificador import calcular
from ayudas import con_token, crear_estudiante


@pytest.fixture
def luna(cliente):
    return con_token(crear_estudiante(cliente))


def jugar(cliente, quien, tema="enteros", juego="memoria"):
    return cliente.post(f"/juegos/{juego}", json={"tema": tema}, headers=quien)


@pytest.mark.parametrize("tema", TEMAS)
def test_parejas_de_cada_tema(cliente, bd, luna, tema):
    if tema not in juegos.TEMAS_CON_JUEGOS:
        assert jugar(cliente, luna, tema).status_code == 404 and juegos.juegos_de(tema) == []
        return
    vistas = []
    for _ in range(6):
        partida = jugar(cliente, luna, tema).json()
        assert len(partida["parejas"]) == 4
        assert len({p["respuesta"] for p in partida["parejas"]}) == 4
        for pareja in partida["parejas"]:
            pregunta = pareja["pregunta"]
            assert pregunta[0] == pregunta[-1] == "$" and pregunta.count("$") == 2
            assert len(pregunta) <= juegos.LARGO_MAXIMO and "*" not in "".join(pareja.values())
            vistas.append(pregunta)
    assert len(set(vistas)) == len(vistas)  # nada se repite entre partidas


def test_el_resultado_es_el_de_la_operacion(cliente, bd, luna):
    for pareja in jugar(cliente, luna).json()["parejas"]:
        operacion = pareja["pregunta"].strip("$").replace("×", "*").replace("÷", "/")
        assert calcular(operacion) == int(pareja["respuesta"])


def test_premio_una_vez_y_con_limite(cliente, bd, luna):
    premios = []
    for _ in range(4):
        partida = jugar(cliente, luna).json()["id"]
        fin = cliente.post(f"/juegos/memoria/{partida}/terminado", headers=luna)
        premios.append(fin.json()["cambio_de_dracmas"])
        assert fin.json()["dracmas"] == sum(premios)
        assert cliente.post(f"/juegos/memoria/{partida}/terminado", headers=luna).status_code == 409
    assert premios == [10, 10, 10, 0]
    # Al día siguiente vuelve a ganar.
    bd.execute("UPDATE partidas SET terminada_en = terminada_en - interval '1 day'")
    bd.commit()
    partida = jugar(cliente, luna).json()["id"]
    assert cliente.post(
        f"/juegos/memoria/{partida}/terminado", headers=luna).json()["cambio_de_dracmas"] == 10
    assert cliente.get("/yo/avance", headers=luna).json()[0]["resueltos"] == 0


def test_no_se_termina_la_de_otro(cliente, bd, luna):
    partida = jugar(cliente, luna).json()["id"]
    sol = con_token(crear_estudiante(cliente, "Sol"))
    assert cliente.post(f"/juegos/memoria/{partida}/terminado", headers=sol).status_code == 404


def guardar(bd, expresion):
    bd.execute(
        """INSERT INTO ejercicios (plantilla_id, expresion, enunciado, opciones, respuesta,
                                   explicacion, estado, modelo, nivel)
           SELECT id, %s, '¿Cuánto es?', '["1", "2", "3", "4"]', '1', '', 'disponible', 'prueba', 1
             FROM plantillas WHERE nombre = 'suma' AND curso_id IS NULL""", (expresion,))
    bd.commit()


def test_el_juego_no_da_la_respuesta_de_un_ejercicio(cliente, bd, luna, monkeypatch):
    todas = ["-1 + 5", "-2 + 5", "-3 + 5", "-4 + 5", "-5 + 6 + 7"]
    monkeypatch.setattr(TEMAS["enteros"], "expresiones_posibles", lambda parametros: todas)
    guardar(bd, "-1 + 5")
    cliente.post("/ejercicios/siguiente", json={"tema": "enteros"}, headers=luna)
    jugar(cliente, luna)
    partida = bd.execute("SELECT expresiones FROM partidas").fetchone()
    assert "-1 + 5" not in partida["expresiones"]


def test_lo_jugado_queda_para_el_final(cliente, bd, luna):
    jugar(cliente, luna)
    jugada = bd.execute("SELECT expresiones FROM partidas").fetchone()["expresiones"][0]
    guardar(bd, jugada)
    guardar(bd, "-999 + 1000")
    entregadas = []
    for _ in range(2):
        nuevo = cliente.post("/ejercicios/siguiente", json={"tema": "enteros"}, headers=luna).json()
        entregadas.append(bd.execute(
            "SELECT e.expresion FROM ejercicios e JOIN asignaciones a ON a.ejercicio_id = e.id"
            " WHERE a.id = %s", (nuevo["id"],)).fetchone()["expresion"])
        bd.execute("UPDATE asignaciones SET resuelta_en = now()")
        bd.commit()
    assert entregadas == ["-999 + 1000", jugada]


@pytest.mark.parametrize("tema", TEMAS)
def test_laberinto(cliente, bd, luna, tema):
    respuesta = jugar(cliente, luna, tema, "laberinto")
    if tema not in juegos.TEMAS_CON_JUEGOS:
        assert respuesta.status_code == 404
        return
    for _ in range(8):
        partida = jugar(cliente, luna, tema, "laberinto").json()
        expresiones = bd.execute(
            "SELECT expresiones FROM partidas WHERE id = %s", (partida["id"],)
        ).fetchone()["expresiones"]
        assert len(partida["cruces"]) == len(expresiones) == 3
        for cruce, expresion in zip(partida["cruces"], expresiones):
            pregunta, correcta = juegos.TEMAS_CON_JUEGOS[tema](expresion)
            assert cruce["pregunta"] == pregunta
            assert len(set(cruce["caminos"])) == 3
            assert cruce["caminos"][cruce["correcto"]] == correcta
            assert all(len(camino) <= juegos.LARGO_MAXIMO for camino in cruce["caminos"])


def test_el_limite_es_de_todos_los_juegos(cliente, luna):
    premios = []
    for juego in ("memoria", "rompecabezas", "laberinto", "rompecabezas"):
        partida = jugar(cliente, luna, juego=juego).json()["id"]
        otro = "laberinto" if juego == "memoria" else "memoria"
        assert cliente.post(f"/juegos/{otro}/{partida}/terminado", headers=luna).status_code == 404
        fin = cliente.post(f"/juegos/{juego}/{partida}/terminado", headers=luna).json()
        premios.append(fin["cambio_de_dracmas"])
    assert premios == [10, 10, 10, 0]


def test_juego_desconocido(cliente, luna):
    assert jugar(cliente, luna, juego="ajedrez").status_code == 422
