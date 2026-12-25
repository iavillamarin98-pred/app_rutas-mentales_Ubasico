"""Pruebas de reportes y adaptaciones."""

import pytest

from app import banco, enteros, ia
from ayudas import con_token, crear_estudiante, crear_tutor, resolver
from test_banco import crear_curso_con, ia_buena, pedir, plantilla

ADAPTADO = {"dificultad": "facil", "max_pistas": 1, "sin_tiempo": True}


@pytest.fixture
def aula(cliente, bd, monkeypatch):
    """Un curso con Luna y Sol, y 6 sumas en el banco: 3 fáciles y 3 difíciles."""
    monkeypatch.setattr(ia, "pedir_json", ia_buena)
    for nivel in (1, 2) * 3:
        assert banco.generar_uno(plantilla(bd, "suma"), nivel) == "guardado"
    curso, (luna, sol) = crear_curso_con(cliente, "Luna", "Sol")
    tutor = con_token(
        cliente.post("/sesiones", json={"usuario": "tutora@gmail.com", "contrasena": "clave-de-prueba"})
    )
    lista = cliente.get(f"/cursos/{curso}/estudiantes", headers=tutor).json()
    ids = {e["apodo"]: e["id"] for e in lista}
    return {"curso": curso, "luna": luna, "sol": sol, "tutor": tutor, "ids": ids}


def adaptar(cliente, aula, datos, apodo="Luna", quien=None):
    ruta = f"/cursos/{aula['curso']}/estudiantes/{aula['ids'][apodo]}/adaptaciones"
    return cliente.put(ruta, json=datos, headers=quien or aula["tutor"])


def test_reporte_del_curso(cliente, bd, aula):
    luna, curso = aula["luna"], aula["curso"]
    resolver(cliente, bd, luna, pedir(cliente, luna, curso).json())
    ejercicio = pedir(cliente, luna, curso).json()
    cliente.post(f"/ejercicios/{ejercicio['id']}/pista", headers=luna)
    resolver(cliente, bd, luna, ejercicio, bien=False)
    resolver(cliente, bd, luna, ejercicio)
    # Lo que practica por su cuenta no lo ve el tutor.
    resolver(cliente, bd, luna, pedir(cliente, luna).json())

    totales = {"resueltos": 2, "al_primer_intento": 1, "intentos": 3, "errores": 1,
               "pistas_usadas": 1, "segundos": 36}
    reporte = cliente.get(f"/cursos/{curso}/reporte", headers=aula["tutor"]).json()
    assert reporte[0] == {"id": aula["ids"]["Luna"], "apodo": "Luna", **totales}
    assert reporte[1] == {"id": aula["ids"]["Sol"], "apodo": "Sol", **dict.fromkeys(totales, 0)}

    ruta = f"/cursos/{curso}/estudiantes/{aula['ids']['Luna']}/reporte"
    assert cliente.get(ruta, headers=aula["tutor"]).json() == {
        "apodo": "Luna",
        "adaptaciones": {"dificultad": "normal", "max_pistas": None, "sin_tiempo": False},
        "por_tema": [{"tema": "enteros", "nombre_del_tema": "Enteros", **totales}],
        "por_tipo": [
            {"tema": "enteros", "nombre_del_tema": "Enteros", "tipo": "suma", **totales}
        ],
    }
    en_ingles = cliente.get(ruta, headers=aula["tutor"] | {"Accept-Language": "en"}).json()
    assert en_ingles["por_tema"][0]["nombre_del_tema"] == "Integers"


def test_solo_el_tutor_del_curso_ve_reportes_y_adapta(cliente, aula):
    otro = con_token(crear_tutor(cliente, correo="otro@gmail.com"))
    base = f"/cursos/{aula['curso']}"
    individual = f"{base}/estudiantes/{aula['ids']['Luna']}/reporte"
    for quien, codigo in ((otro, 404), (aula["luna"], 403)):
        assert cliente.get(f"{base}/reporte", headers=quien).status_code == codigo
        assert cliente.get(individual, headers=quien).status_code == codigo
        assert adaptar(cliente, aula, ADAPTADO, quien=quien).status_code == codigo


def test_quien_sale_del_curso_desaparece_del_reporte(cliente, aula):
    cliente.delete(f"/inscripciones/{aula['curso']}", headers=aula["luna"])
    reporte = cliente.get(f"/cursos/{aula['curso']}/reporte", headers=aula["tutor"]).json()
    assert [f["apodo"] for f in reporte] == ["Sol"]
    ruta = f"/cursos/{aula['curso']}/estudiantes/{aula['ids']['Luna']}/reporte"
    assert cliente.get(ruta, headers=aula["tutor"]).status_code == 404
    assert adaptar(cliente, aula, ADAPTADO).status_code == 404


def test_adaptaciones_se_aplican_solo_a_ese_estudiante(cliente, bd, aula):
    assert adaptar(cliente, aula, ADAPTADO).json() == ADAPTADO
    luna, sol, curso = aula["luna"], aula["sol"], aula["curso"]

    ejercicio = pedir(cliente, luna, curso).json()
    assert (ejercicio["pistas_en_total"], ejercicio["sin_tiempo"]) == (1, True)
    ruta = f"/ejercicios/{ejercicio['id']}/pista"
    assert cliente.post(ruta, headers=luna).json()["quedan"] == 0
    assert cliente.post(ruta, headers=luna).status_code == 409
    resolver(cliente, bd, luna, ejercicio)  # la app envía 12 segundos...
    assert bd.execute("SELECT segundos FROM intentos").fetchone()["segundos"] is None  # ...y se ignoran
    bd.commit()

    otro = pedir(cliente, sol, curso).json()
    assert (otro["pistas_en_total"], otro["sin_tiempo"]) == (3, False)


@pytest.mark.parametrize(("dificultad", "nivel"), [("facil", 1), ("dificil", 2)])
def test_la_dificultad_elige_el_nivel(cliente, bd, aula, monkeypatch, dificultad, nivel):
    pedidos = []
    monkeypatch.setattr(banco.generador, "pedir_mas", lambda ids, n: pedidos.append(n))
    adaptar(cliente, aula, ADAPTADO | {"dificultad": dificultad})
    for _ in range(3):
        resolver(cliente, bd, aula["luna"], pedir(cliente, aula["luna"], aula["curso"]).json())
    niveles = bd.execute(
        "SELECT e.nivel FROM asignaciones a JOIN ejercicios e ON e.id = a.ejercicio_id"
    ).fetchall()
    bd.commit()
    assert [f["nivel"] for f in niveles] == [nivel] * 3
    # Quedan 3 del otro nivel, pero no se le dan: se pide a la IA uno del suyo.
    assert pedir(cliente, aula["luna"], aula["curso"]).status_code == 503
    assert pedidos == [nivel]


@pytest.mark.parametrize("cambio", [{"dificultad": "imposible"}, {"max_pistas": -1}])
def test_adaptaciones_no_permitidas(cliente, aula, cambio):
    assert adaptar(cliente, aula, ADAPTADO | cambio).status_code == 422


def test_nivel():
    suma, division = {"operacion": "+", "maximo": 10}, {"operacion": "/", "maximo": 10}
    assert enteros.nivel("-5 + 3", suma) == 1
    assert enteros.nivel("2 + (-6)", suma) == 2
    assert enteros.nivel("-25 / 5", division) == 1
    assert enteros.nivel("-12 / 2", division) == 2


def test_pedido_urgente_genera_del_nivel_pedido(cliente, bd, monkeypatch):
    monkeypatch.setattr(ia, "pedir_json", ia_buena)
    hilo = banco.Generador()
    suma = plantilla(bd, "suma")["id"]
    for nivel in (1, 2):
        hilo.pedir_mas([suma], nivel)
        hilo._un_paso()
    filas = bd.execute("SELECT nivel FROM ejercicios ORDER BY id").fetchall()
    assert [f["nivel"] for f in filas] == [1, 2]
