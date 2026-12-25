"""Pruebas de las historias. La IA es falsa: aquí se prueba nuestro código."""

import re

import httpx
import pytest

from app import aventura, banco, escritor, ia, revisar
from ayudas import con_token, crear_estudiante, crear_tutor, resolver

TEMAS = aventura.TEMAS_CON_HISTORIA
LETRAS = "abcdefghijklmnopqrstuvwxyz"


def nunca(texto):
    return False


@pytest.fixture
def ia_falsa(monkeypatch):
    """Escribe textos correctos y siempre distintos."""
    pedidos = []

    def responder(instrucciones, mensaje, esquema):
        pedidos.append(mensaje)
        n = len(pedidos)
        palabra = "".join(LETRAS[(n * k) % 26] for k in (1, 3, 5, 7, 11)) + LETRAS[n // 26] * 9
        if "narracion" not in esquema["properties"]:
            return {"objetivo": "Aristóteles busca un tesoro.", "titulo": f"El tesoro {palabra}"}
        return {
            "titulo": "En camino", "narracion": f"Aristóteles y su compañero miran {palabra * 3}.",
            "momento": "dia",
            "decorado": ["barco", "barco", "nube"],
        }
    monkeypatch.setattr(ia, "pedir_json", responder)
    return pedidos


def escribir_todo():
    while escritor.escribir_siguiente():
        pass


def pedir(cliente, quien, tema="enteros"):
    return cliente.post("/historias/siguiente", json={"tema": tema}, headers=quien)


def historia_lista(cliente, quien, tema="enteros"):
    nueva = pedir(cliente, quien, tema).json()
    escribir_todo()
    return cliente.get(f"/historias/{nueva['id']}", headers=quien).json()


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


@pytest.mark.parametrize("texto", [
    "Aristóteles ve sangre en el suelo.", "Aristóteles tiene una espada.",
    "Un ladrón corre por la playa.", "Beben vino en el puerto.", "Aristóteles 去 al mar.",
    "Hacen una suma en el templo.", "camina " * 26 + "."])
def test_textos_que_no_van_en_la_app(texto):
    assert aventura.revisar_texto(texto, 220)


@pytest.mark.parametrize("texto", [
    "Aristóteles y su compañero llegan al puerto. El sol brilla y el mar está en calma.",
    "«¡Qué lindo!», dice Aristóteles. La gaviota vuela hacia el faro."])
def test_textos_normales(texto):
    assert aventura.revisar_texto(texto, 220) == []


def escena_dada(**cambios):
    return {"titulo": "En camino", "narracion": "Aristóteles camina.", "lugar": "playa",
            "momento": "dia", "decorado": []} | cambios


@pytest.mark.parametrize("texto", ["Llegan al bosque.", "Aristóteles mira el río."])
def test_el_texto_habla_del_lugar_que_se_dibuja(texto):
    _, errores = aventura.armar_escena(escena_dada(narracion=texto), "pesar_uno", "llave")
    assert errores == ["habla de otro lugar"]


def test_los_lugares_cambian():
    paso, visitados = aventura.PASOS["pesar_uno"], []
    for _ in range(5):
        visitados.append(aventura.elegir_lugar(paso, visitados))
    assert len(set(visitados)) == 5


def test_no_inventa_personajes():
    _, errores = aventura.armar_escena(
        escena_dada(narracion="Aristóteles saluda a Platón."), "pesar_uno", "llave")
    assert errores == ["nombra a Platón"]


@pytest.mark.parametrize("numero", range(1, 6))
@pytest.mark.parametrize("nombre", aventura.PASOS)
def test_los_textos_de_reserva_pasan_los_controles(nombre, numero):
    escena = aventura.escena_de_reserva(numero, nombre, "llave")
    revisada, errores = aventura.armar_escena(escena, nombre, "llave")
    assert errores == [] and revisada["personajes"] == escena["personajes"]


def test_una_escena_mala_se_vuelve_a_pedir(monkeypatch):
    textos = iter(["Aristóteles ve cinco peces.", "Aristóteles mira el cielo.",
                   "Aristóteles ve una flor.", "Aristóteles saluda a su compañero."])
    monkeypatch.setattr(ia, "pedir_json", lambda *a: escena_dada(narracion=next(textos)))
    escena = aventura.redactar_escena(
        2, "pesar_uno", "llave", "Viajar.", ["Aristóteles mira el cielo."], [], nunca)
    assert escena["narracion"] == "Aristóteles ve una flor."  # ni la mala ni la repetida


def test_si_nada_sirve_usa_el_texto_de_reserva(monkeypatch):
    monkeypatch.setattr(ia, "pedir_json", lambda *a: escena_dada(narracion="Ve 5."))
    escena = aventura.redactar_escena(1, "pesar_uno", "llave", "Viajar.", [], [], nunca)
    assert escena["narracion"] == aventura.NARRACIONES_DE_RESERVA[0]
    monkeypatch.setattr(ia, "pedir_json", lambda *a: {"titulo": "Sin objetivo"})
    assert aventura.redactar_inicio(["pesar_uno"], "llave", nunca)[0] == aventura.TITULO_DE_RESERVA


# ---------- Se escribe mientras el estudiante la vive ----------


def test_la_historia_crece_escena_por_escena(cliente, bd, ia_falsa):
    luna = con_token(crear_estudiante(cliente))
    respuesta = pedir(cliente, luna)
    historia = respuesta.json()
    assert respuesta.status_code == 201 and historia["estado"] == "escribiendo"
    assert historia["titulo"] is None and historia["escenas"] == []
    assert historia["escena_actual"] == 1 and historia["total_escenas"] == 5
    ruta = f"/historias/{historia['id']}"

    escritor.escribir_siguiente()  # el título
    assert cliente.get(ruta, headers=luna).json()["titulo"]
    escritor.escribir_siguiente()  # la primera escena
    historia = cliente.get(ruta, headers=luna).json()
    ejercicio = historia["escenas"][0]["ejercicio"]
    assert resolver(cliente, bd, luna, ejercicio).json()["correcto"]
    # Resolvió más rápido de lo que se escribe: la escena actual todavía no está.
    historia = cliente.get(ruta, headers=luna).json()
    assert historia["escena_actual"] == 2 and len(historia["escenas"]) == 1
    assert historia["estado"] == "escribiendo"
    assert pedir(cliente, luna).json()["id"] == historia["id"]  # no empieza otra
    escribir_todo()
    historia = cliente.get(ruta, headers=luna).json()
    assert historia["estado"] == "lista" and len(historia["escenas"]) == 5


def test_primero_quien_espera(cliente, bd, ia_falsa):
    luna, sol = con_token(crear_estudiante(cliente)), con_token(crear_estudiante(cliente, "Sol"))
    primera = pedir(cliente, luna).json()["id"]
    escritor.escribir_siguiente()
    escritor.escribir_siguiente()
    segunda = pedir(cliente, sol).json()["id"]
    escritor.escribir_siguiente()
    escritor.escribir_siguiente()
    for quien, id_ in ((luna, primera), (sol, segunda)):
        assert len(cliente.get(f"/historias/{id_}", headers=quien).json()["escenas"]) == 1


def test_si_ollama_falla_se_puede_pedir_otra(cliente, bd, monkeypatch):
    def apagada(*a):
        raise httpx.ConnectError("apagada")
    monkeypatch.setattr(ia, "pedir_json", apagada)
    luna = con_token(crear_estudiante(cliente))
    primera = pedir(cliente, luna).json()
    for _ in range(escritor.FALLOS_PERMITIDOS):
        with pytest.raises(httpx.ConnectError):
            escritor.escribir_siguiente()
    assert cliente.get(f"/historias/{primera['id']}", headers=luna).json()["estado"] == "fallida"
    assert not escritor.escribir_siguiente()
    otra = pedir(cliente, luna).json()
    assert otra["id"] != primera["id"] and otra["estado"] == "escribiendo"


def test_si_ollama_falla_a_medias_la_historia_se_termina(cliente, bd, ia_falsa, monkeypatch):
    luna = con_token(crear_estudiante(cliente))
    historia = pedir(cliente, luna).json()
    escritor.escribir_siguiente()
    escritor.escribir_siguiente()

    def apagada(*a):
        raise httpx.ConnectError("apagada")
    monkeypatch.setattr(ia, "pedir_json", apagada)
    for _ in range(escritor.FALLOS_PERMITIDOS):
        with pytest.raises(httpx.ConnectError):
            escritor.escribir_siguiente()
    escribir_todo()
    historia = cliente.get(f"/historias/{historia['id']}", headers=luna).json()
    assert historia["estado"] == "lista" and len(historia["escenas"]) == 5


# ---------- Reparto ----------


@pytest.mark.parametrize("tema", TEMAS)
def test_recorrido_completo(cliente, bd, ia_falsa, tema):
    luna = con_token(crear_estudiante(cliente))
    historia = historia_lista(cliente, luna, tema)
    ruta = f"/historias/{historia['id']}"
    for numero in range(1, 6):
        assert historia["escena_actual"] == numero
        assert [e["numero"] for e in historia["escenas"] if e["ejercicio"]] == [numero]
        ejercicio = historia["escenas"][numero - 1]["ejercicio"]
        assert "respuesta" not in ejercicio and ejercicio["tema"] == tema
        assert resolver(cliente, bd, luna, ejercicio).json()["correcto"]
        historia = cliente.get(ruta, headers=luna).json()
    assert historia["escena_actual"] is None and all(e["resuelta"] for e in historia["escenas"])
    avance = {f["tema"]: f["resueltos"] for f in cliente.get("/yo/avance", headers=luna).json()}
    assert avance[tema] == 5
    # Al llegar a la última escena ya se encargó la siguiente, y solo una.
    assert bd.execute("SELECT count(*) AS n FROM historias WHERE adelantada").fetchone()["n"] == 1
    escribir_todo()
    nueva = pedir(cliente, luna, tema).json()
    assert nueva["id"] != historia["id"] and nueva["estado"] == "lista"
    assert nueva["titulo"] != historia["titulo"]


def test_retoma_la_historia_con_sus_pistas(cliente, bd, ia_falsa):
    luna = con_token(crear_estudiante(cliente))
    primera = historia_lista(cliente, luna)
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


def test_cada_estudiante_recibe_otra_historia_y_otros_numeros(cliente, bd, ia_falsa):
    alumnos = [con_token(crear_estudiante(cliente, f"Alumno{n}")) for n in range(4)]
    historias = [historia_lista(cliente, a) for a in alumnos]
    assert len({h["titulo"] for h in historias}) == 4
    textos = [e["texto"] for h in historias for e in h["escenas"]]
    assert len(set(textos)) == 20
    repetidas = bd.execute(
        """SELECT 1 FROM ejercicios e JOIN plantillas p ON p.id = e.plantilla_id
            WHERE p.historia_id IS NOT NULL
            GROUP BY p.parametros ->> 'paso', e.expresion HAVING count(*) > 1"""
    ).fetchall()
    assert repetidas == []


def test_si_se_acaban_los_numeros_se_repiten_los_menos_usados(cliente, bd, ia_falsa, monkeypatch):
    unica = {n: p.expresiones()[0] for n, p in aventura.PASOS.items()}
    monkeypatch.setattr(aventura.Paso, "expresiones",
                        lambda self: [next(e for n, e in unica.items() if aventura.PASOS[n] is self)])
    for apodo in ("Luna", "Sol"):
        historia = historia_lista(cliente, con_token(crear_estudiante(cliente, apodo)))
        assert len(historia["escenas"]) == 5


def test_quien_puede_pedirla(cliente, bd, ia_falsa):
    luna, sol = con_token(crear_estudiante(cliente)), con_token(crear_estudiante(cliente, "Sol"))
    historia = historia_lista(cliente, luna)
    assert cliente.get(f"/historias/{historia['id']}", headers=sol).status_code == 404
    assert pedir(cliente, con_token(crear_tutor(cliente))).status_code == 403
    assert pedir(cliente, luna, "polinomios").status_code == 404


def test_piezas_repetidas_y_personajes(cliente, bd, ia_falsa):
    historia = historia_lista(cliente, con_token(crear_estudiante(cliente)))
    dibujo = historia["escenas"][0]["dibujo"]
    assert dibujo["decorado"] == ["barco", "nube"]
    assert dibujo["personajes"] == ["aristoteles", "buzo", "companero"]


# ---------- Generador y revisión ----------


def test_el_generador_escribe_la_historia_y_descansa(cliente, monkeypatch, ia_falsa):
    monkeypatch.setattr(banco.configuracion, "reserva_por_plantilla", 0)
    hilo = banco.Generador()
    assert hilo._un_paso() > 0
    pedir(cliente, con_token(crear_estudiante(cliente)))
    for _ in range(6):  # el título y las cinco escenas
        assert hilo._un_paso() == 0
    assert hilo._un_paso() > 0
    # Las escenas no cuentan como plantillas del banco.
    assert len(banco.plantillas_con_reserva()) == 27


def test_revisar_problemas_en_la_terminal(cliente, bd, monkeypatch, capsys):
    bd.execute(
        """INSERT INTO ejercicios (plantilla_id, expresion, enunciado, opciones, respuesta,
                                   explicacion, estado, modelo, nivel)
           SELECT id, '2 + (-5)', '¿Un problema?', '["-3"]', '-3', '', 'por_revisar', 'prueba', 1
             FROM plantillas WHERE nombre = 'problema'""")
    bd.commit()
    monkeypatch.setattr("builtins.input", lambda _: "s")
    revisar.main()
    assert bd.execute("SELECT estado FROM ejercicios").fetchone()["estado"] == "disponible"
    assert "¿Un problema?" in capsys.readouterr().out
