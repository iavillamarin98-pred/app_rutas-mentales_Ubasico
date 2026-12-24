"""Pruebas de las historias. La IA es falsa: aquí se prueba nuestro código."""

import re

import pytest

from app import aventura, banco, ia, revisar
from ayudas import con_token, crear_estudiante, crear_tutor, resolver

TEMAS = aventura.TEMAS_CON_HISTORIA


def ia_buena(instrucciones, mensaje, esquema):
    if "lugar" not in esquema["properties"]:
        return {"objetivo": "Aristóteles busca un tesoro.", "titulo": "El tesoro del puerto"}
    numero = int(re.search(r"escena (\d) de", mensaje)[1])
    return {
        "titulo": "En camino", "narracion": f"Aristóteles y su compañero siguen {'así' * numero}.",
        "lugar": esquema["properties"]["lugar"]["enum"][0], "momento": "dia",
        "decorado": ["barco", "barco", "nube"],
    }


@pytest.fixture
def ia_falsa(monkeypatch):
    monkeypatch.setattr(ia, "pedir_json", ia_buena)


def escribir(bd, tema="enteros", aprobada=True):
    assert aventura.escribir_historia(tema) == []
    if aprobada:
        bd.execute("UPDATE historias SET estado = 'disponible'")
        bd.commit()


def pedir(cliente, quien, tema="enteros"):
    return cliente.post("/historias/siguiente", json={"tema": tema}, headers=quien)


# ---------- Contenido ----------


@pytest.mark.parametrize("nombre", aventura.PASOS)
def test_todos_los_numeros_de_cada_paso_sirven(nombre):
    paso = aventura.PASOS[nombre]
    escena = {"titulo": "T", "narracion": "Van juntos.", "lugar": "mar", "momento": "dia",
              "personajes": ["aristoteles"], "decorado": [], "paso": nombre, "objeto": "concha"}
    expresiones = paso.expresiones()
    assert len(expresiones) == len(set(expresiones)) >= 9
    for expresion in expresiones:
        ejercicio = aventura.crear_ejercicio(nombre, "concha", expresion)
        assert ejercicio["respuesta"] in ejercicio["opciones"]
        vista = aventura.mostrar_escena(escena, expresion)
        todo = vista["texto"] + ejercicio["enunciado"] + vista["dibujo"]["descripcion"]
        assert not re.search(r"[{}*]", todo)
        cantidades = vista["dibujo"]["cantidades"]
        if cantidades["tipo"] == "recta":
            final = cantidades["inicio"] + cantidades["cambio"]
            assert str(final) == ejercicio["respuesta"]
            assert -20 <= cantidades["inicio"] <= 20 and -20 <= final <= 20
            continue
        lados = [cantidades["grupos"]] if cantidades["tipo"] == "objetos" else [
            cantidades["izquierda"], cantidades["derecha"]]
        # Contar el dibujo con el valor de x da lo mismo que la expresión.
        x = int(ejercicio["respuesta"]) if paso.tema == "balanza" else (
            next((g["contenido"] for g in lados[0] if g["contenido"]), 7))
        pesos = [sum((x if g["pieza"] == "cofre" else 1) * g["cantidad"] * (-1 if g["quitar"] else 1)
                     for g in lado) for lado in lados]
        if paso.tema == "balanza":
            assert pesos[0] == pesos[1]
        elif paso.tema == "valores":
            assert str(pesos[0]) == ejercicio["respuesta"]
        else:
            assert pesos[0] == aventura.evaluar(expresion, x)
        assert all(1 <= g["cantidad"] <= (20 if i else 10) for i, l in enumerate(lados) for g in l)


@pytest.mark.parametrize("tema", TEMAS)
def test_cinco_pasos_por_tema(tema):
    pasos = aventura.pasos_para(tema)
    assert len(pasos) == 5 and {aventura.PASOS[p].tema for p in pasos} == {tema}


@pytest.mark.parametrize("texto", [
    "Hay 3 llaves.", "Encuentra tres llaves.", "Lleva el doble de llaves.", "¿Qué pasa?", "Usa {b}."])
def test_la_narracion_no_dice_cantidades(texto):
    assert aventura.revisar_texto(texto, 200)


def test_una_escena_mala_se_vuelve_a_pedir(cliente, bd, monkeypatch):
    pedidos = []

    def con_error(*datos):
        pedidos.append(datos)
        propuesta = ia_buena(*datos)
        if len(pedidos) == 2:
            propuesta["narracion"] = "Aristóteles ve cinco peces."
        return propuesta

    monkeypatch.setattr(ia, "pedir_json", con_error)
    assert aventura.escribir_historia("valores") == [] and len(pedidos) == 7


def test_una_historia_mala_no_se_guarda(cliente, bd, monkeypatch):
    monkeypatch.setattr(ia, "pedir_json", lambda *datos: ia_buena(*datos) | {"narracion": "Ve 5."})
    assert "escena 1" in aventura.escribir_historia("valores")[0]
    monkeypatch.setattr(ia, "pedir_json", lambda *datos: {"titulo": "Solo título"})
    assert aventura.escribir_historia("valores")
    assert bd.execute("SELECT count(*) AS n FROM historias").fetchone()["n"] == 0


# ---------- Reparto ----------


def test_solo_llegan_las_aprobadas(cliente, bd, ia_falsa):
    luna = con_token(crear_estudiante(cliente))
    escribir(bd, aprobada=False)
    assert pedir(cliente, luna).status_code == 404
    bd.execute("UPDATE historias SET estado = 'descartada'")
    bd.commit()
    assert pedir(cliente, luna).status_code == 404
    assert pedir(cliente, con_token(crear_tutor(cliente))).status_code == 403


@pytest.mark.parametrize("tema", TEMAS)
def test_recorrido_completo(cliente, bd, ia_falsa, tema):
    luna = con_token(crear_estudiante(cliente))
    escribir(bd, tema)
    historia = pedir(cliente, luna, tema).json()
    ruta = f"/historias/{historia['id']}"
    for numero in range(1, 6):
        assert historia["escena_actual"] == numero
        assert [e["numero"] for e in historia["escenas"] if e["ejercicio"]] == [numero]
        ejercicio = historia["escenas"][numero - 1]["ejercicio"]
        assert "respuesta" not in ejercicio and ejercicio["tema"] == tema
        assert resolver(cliente, bd, luna, ejercicio).json()["correcto"]
        historia = cliente.get(ruta, headers=luna).json()
    assert historia["escena_actual"] is None and all(e["resuelta"] for e in historia["escenas"])
    assert pedir(cliente, luna, tema).status_code == 404  # no repite la misma historia
    avance = {f["tema"]: f["resueltos"] for f in cliente.get("/yo/avance", headers=luna).json()}
    assert avance[tema] == 5


def test_retoma_la_historia_con_sus_pistas(cliente, bd, ia_falsa):
    luna = con_token(crear_estudiante(cliente))
    escribir(bd)
    primera = pedir(cliente, luna).json()
    ejercicio = primera["escenas"][0]["ejercicio"]
    assert ejercicio["pistas_vistas"] == []
    pista = cliente.post(f"/ejercicios/{ejercicio['id']}/pista", headers=luna).json()["pista"]
    segunda = pedir(cliente, luna).json()
    assert segunda["id"] == primera["id"]
    assert segunda["escenas"][0]["ejercicio"] == ejercicio | {
        "pistas_usadas": 1, "pistas_vistas": [pista]}
    # Los ejercicios de la historia no se mezclan con la práctica normal.
    practica = cliente.post("/ejercicios/siguiente", json={"tema": "enteros"}, headers=luna)
    assert practica.status_code == 503


def test_cada_estudiante_recibe_otros_numeros(cliente, bd, ia_falsa, monkeypatch):
    escribir(bd)
    alumnos = [con_token(crear_estudiante(cliente, f"Alumno{n}")) for n in range(6)]
    textos = [tuple(e["texto"] for e in pedir(cliente, a).json()["escenas"]) for a in alumnos]
    for escena in zip(*textos):
        assert len(set(escena)) == 6
    # Si se acaban las combinaciones, se reutiliza una en vez de fallar.
    monkeypatch.setattr(aventura.Paso, "expresiones", lambda self: [])
    assert pedir(cliente, con_token(crear_estudiante(cliente, "Septimo"))).status_code == 201


def test_historia_ajena(cliente, bd, ia_falsa):
    luna, sol = con_token(crear_estudiante(cliente)), con_token(crear_estudiante(cliente, "Sol"))
    escribir(bd)
    historia = pedir(cliente, luna).json()
    assert cliente.get(f"/historias/{historia['id']}", headers=sol).status_code == 404


def test_piezas_repetidas_y_personajes(cliente, bd, ia_falsa):
    luna = con_token(crear_estudiante(cliente))
    escribir(bd)
    dibujos = [e["dibujo"] for e in pedir(cliente, luna).json()["escenas"]]
    assert dibujos[0]["decorado"] == ["barco", "nube"]
    assert dibujos[0]["personajes"] == ["aristoteles", "buzo", "companero"]


# ---------- Generador y revisión ----------


def test_el_generador_escribe_historias_y_descansa(cliente, monkeypatch, ia_falsa):
    monkeypatch.setattr(banco.configuracion, "reserva_por_plantilla", 0)
    hilo = banco.Generador()
    for _ in range(10):
        assert hilo._un_paso() == 0
    assert hilo._un_paso() > 0
    # Las escenas no cuentan como plantillas del banco.
    assert len(banco.plantillas_con_reserva()) == 17


def test_revisar_en_la_terminal(cliente, bd, ia_falsa, monkeypatch, capsys):
    escribir(bd, aprobada=False)
    escribir(bd, "balanza", aprobada=False)
    respuestas = iter(["s", "n"])
    monkeypatch.setattr("builtins.input", lambda _: next(respuestas))
    revisar.main()
    estados = bd.execute("SELECT estado FROM historias ORDER BY id").fetchall()
    assert [f["estado"] for f in estados] == ["disponible", "descartada"]
    assert "El tesoro del puerto" in capsys.readouterr().out
