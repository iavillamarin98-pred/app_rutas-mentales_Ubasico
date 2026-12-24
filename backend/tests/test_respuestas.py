"""Pruebas de respuestas, dracmas, pistas y tabla de posiciones."""

from concurrent.futures import ThreadPoolExecutor

import pytest
from psycopg.types.json import Jsonb

from ayudas import con_token, crear_estudiante, crear_tutor, resolver


@pytest.fixture
def luna(cliente):
    return con_token(crear_estudiante(cliente))


def llenar(bd, plantilla="suma", cantidad=6):
    """Ejercicios fijos: aquí no hace falta la IA. La respuesta siempre es 1."""
    for n in range(cantidad):
        bd.execute(
            """INSERT INTO ejercicios (plantilla_id, expresion, enunciado, opciones,
                                       respuesta, explicacion, modelo, estado, nivel)
               SELECT id, %s, %s, %s, '1', 'Porque es 1.', 'prueba', 'disponible', 2
                 FROM plantillas WHERE nombre = %s""",
            (f"e{n}", f"Ejercicio {n}", Jsonb(["1", "2", "3", "4"]), plantilla),
        )
    bd.commit()


def pedir(cliente, alumno, curso_id=None):
    datos = {"tema": "enteros", "curso_id": curso_id}
    respuesta = cliente.post("/ejercicios/siguiente", json=datos, headers=alumno)
    assert respuesta.status_code == 201
    return respuesta.json()


def entrar_al_reto(cliente, alumno):
    curso = cliente.get("/cursos-abiertos", headers=alumno).json()["cursos"][0]["id"]
    ruta = f"/cursos-abiertos/{curso}/inscripcion"
    cliente.post(ruta, json={"acepto_permiso": True}, headers=alumno)
    return curso


def test_aciertos_y_racha(cliente, bd, luna):
    llenar(bd)
    cambios = []
    for _ in range(4):
        resultado = resolver(cliente, bd, luna, pedir(cliente, luna)).json()
        cambios.append(resultado["cambio_de_dracmas"])
    assert cambios == [10, 10, 15, 15]
    yo = cliente.get("/yo", headers=luna).json()
    assert (yo["dracmas"], yo["racha"]) == (50, 4)


def test_error_resta_y_corregir_lo_devuelve(cliente, bd, luna):
    llenar(bd)
    for _ in range(2):
        resolver(cliente, bd, luna, pedir(cliente, luna))
    ejercicio = pedir(cliente, luna)
    mal = resolver(cliente, bd, luna, ejercicio, bien=False).json()
    assert (mal["correcto"], mal["dracmas"], mal["racha"]) == (False, 15, 0)
    assert mal["explicacion"] is None  # no revela el resultado
    assert resolver(cliente, bd, luna, ejercicio, bien=False).json()["dracmas"] == 10
    corregido = resolver(cliente, bd, luna, ejercicio).json()
    assert (corregido["cambio_de_dracmas"], corregido["dracmas"]) == (10, 20)
    assert corregido["explicacion"] and corregido["racha"] == 0


def test_nunca_baja_de_cero_ni_devuelve_de_mas(cliente, bd, luna):
    llenar(bd)
    ejercicio = pedir(cliente, luna)
    mal = resolver(cliente, bd, luna, ejercicio, bien=False).json()
    assert (mal["cambio_de_dracmas"], mal["dracmas"]) == (0, 0)
    assert resolver(cliente, bd, luna, ejercicio).json()["dracmas"] == 0


def test_tocar_varias_veces_paga_una(cliente, bd, luna):
    llenar(bd)
    ejercicio = pedir(cliente, luna)
    ruta = f"/ejercicios/{ejercicio['id']}/respuesta"
    with ThreadPoolExecutor(5) as grupo:
        codigos = list(grupo.map(
            lambda _: cliente.post(ruta, json={"respuesta": "1"}, headers=luna).status_code,
            range(5),
        ))
    assert sorted(codigos) == [200, 409, 409, 409, 409]
    assert cliente.get("/yo", headers=luna).json()["dracmas"] == 10


def test_sigue_con_el_ejercicio_pendiente(cliente, bd, luna):
    llenar(bd)
    primero = pedir(cliente, luna)
    assert pedir(cliente, luna) == primero
    resolver(cliente, bd, luna, primero)
    assert pedir(cliente, luna)["id"] != primero["id"]


def test_pistas_graduales_y_registro_del_intento(cliente, bd, luna):
    llenar(bd)
    ejercicio = pedir(cliente, luna)
    ruta = f"/ejercicios/{ejercicio['id']}/pista"
    pistas = [cliente.post(ruta, headers=luna).json() for _ in range(3)]
    assert [(p["numero"], p["quedan"]) for p in pistas] == [(1, 2), (2, 1), (3, 0)]
    assert len({p["pista"] for p in pistas}) == 3
    assert cliente.post(ruta, headers=luna).status_code == 409
    resolver(cliente, bd, luna, ejercicio)
    intento = bd.execute("SELECT * FROM intentos").fetchone()
    assert (intento["correcto"], intento["pistas_usadas"], intento["segundos"]) == (True, 3, 12)


def test_no_se_responde_lo_ajeno_ni_algo_que_no_es_opcion(cliente, bd, luna):
    llenar(bd)
    ejercicio = pedir(cliente, luna)
    sol = con_token(crear_estudiante(cliente, "Sol"))
    ruta = f"/ejercicios/{ejercicio['id']}"
    assert cliente.post(f"{ruta}/respuesta", json={"respuesta": "1"}, headers=sol).status_code == 404
    assert cliente.post(f"{ruta}/pista", headers=sol).status_code == 404
    assert cliente.post(f"{ruta}/respuesta", json={"respuesta": "99"}, headers=luna).status_code == 422
    assert bd.execute("SELECT count(*) AS n FROM intentos").fetchone()["n"] == 0


def test_tabla_de_posiciones(cliente, bd, luna):
    llenar(bd, "suma (reto)", 8)
    sol, mar, rio = (con_token(crear_estudiante(cliente, a)) for a in ("Sol", "Mar", "Rio"))
    for alumno in (luna, sol, mar, rio):
        curso = entrar_al_reto(cliente, alumno)
    for alumno, aciertos in ((luna, 2), (sol, 1), (mar, 1)):
        for _ in range(aciertos):
            resolver(cliente, bd, alumno, pedir(cliente, alumno, curso))
    # Corregir después de un error no suma en la tabla.
    ejercicio = pedir(cliente, rio, curso)
    resolver(cliente, bd, rio, ejercicio, bien=False)
    resolver(cliente, bd, rio, ejercicio)

    ruta = f"/cursos-abiertos/{curso}/posiciones"
    vista = cliente.get(ruta, headers=sol).json()
    assert [(f["puesto"], f["apodo"], f["respondidos_bien"]) for f in vista["tabla"]] == [
        (1, "Luna", 2), (2, "Mar", 1), (2, "Sol", 1),
    ]
    assert vista["yo"]["apodo"] == "Sol"
    assert set(vista["tabla"][0]) == {"puesto", "apodo", "respondidos_bien", "soy_yo"}
    assert cliente.get(ruta, headers=rio).json()["yo"] is None

    # Quien sale del curso desaparece y deja de ver la tabla.
    cliente.delete(f"/inscripciones/{curso}", headers=luna)
    assert cliente.get(ruta, headers=luna).status_code == 404
    assert "Luna" not in [f["apodo"] for f in cliente.get(ruta, headers=sol).json()["tabla"]]


def test_un_curso_privado_no_tiene_tabla(cliente, luna):
    tutor = con_token(crear_tutor(cliente))
    curso = cliente.post("/cursos", json={"nombre": "8.º A"}, headers=tutor).json()
    datos = {"codigo": curso["codigo"], "acepto_permiso": True}
    cliente.post("/inscripciones", json=datos, headers=luna)
    ruta = f"/cursos-abiertos/{curso['id']}/posiciones"
    assert cliente.get(ruta, headers=luna).status_code == 404
