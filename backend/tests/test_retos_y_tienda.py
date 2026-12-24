"""Pruebas del reto de dracmas y de la tienda."""

import pytest

from ayudas import con_token, crear_estudiante, crear_tutor, resolver
from test_respuestas import llenar, pedir


@pytest.fixture
def luna(cliente, bd):
    llenar(bd, cantidad=25)
    return con_token(crear_estudiante(cliente))


def resolver_varios(cliente, bd, quien, cuantos=5):
    return [resolver(cliente, bd, quien, pedir(cliente, quien)).json() for _ in range(cuantos)]


def dar(bd, dracmas):
    bd.execute("UPDATE estudiantes SET dracmas = %s", (dracmas,))
    bd.commit()


def pendiente(cliente, quien):
    return cliente.get("/retos/pendiente", headers=quien).json()["reto"]


def responder(cliente, quien, reto, total):
    return cliente.post(f"/retos/{reto['id']}/respuesta", json={"total": total}, headers=quien)


def test_reto_cada_cinco_y_acierto(cliente, bd, luna):
    dar(bd, 95)
    resultados = resolver_varios(cliente, bd, luna)
    assert [r["reto"] for r in resultados[:4]] == [None] * 4
    reto = resultados[4]["reto"]
    # 10 + 10 + 15 + 15 + 15 = 65. El 25 % es 16,25.
    assert reto == {"id": reto["id"], "cuenta": "95 + 65", "premio": 16}
    assert pendiente(cliente, luna) == reto
    bien = responder(cliente, luna, reto, 160).json()
    assert (bien["correcto"], bien["cambio_de_dracmas"], bien["dracmas"]) == (True, 16, 176)
    assert responder(cliente, luna, reto, 160).status_code == 409
    assert pendiente(cliente, luna) is None
    assert resolver_varios(cliente, bd, luna)[4]["reto"]["cuenta"] == "176 + 75"


def test_fallar_quita_sin_bajar_de_cero(cliente, bd, luna):
    reto = resolver_varios(cliente, bd, luna)[4]["reto"]
    mal = responder(cliente, luna, reto, 1).json()
    assert (mal["correcto"], mal["cambio_de_dracmas"], mal["dracmas"]) == (False, -16, 49)
    assert "0 + 65 = 65" in mal["mensaje"]
    assert cliente.get("/yo", headers=luna).json()["racha"] == 5  # no toca la racha
    reto = resolver_varios(cliente, bd, luna)[4]["reto"]
    dar(bd, 3)
    mal = responder(cliente, luna, reto, 1).json()
    assert (mal["cambio_de_dracmas"], mal["dracmas"]) == (-3, 0)


def test_los_errores_restan_en_el_bloque_y_no_cuentan_como_resueltos(cliente, bd, luna):
    dar(bd, 100)
    ejercicio = pedir(cliente, luna)
    assert resolver(cliente, bd, luna, ejercicio, bien=False).json()["reto"] is None
    resolver(cliente, bd, luna, ejercicio)  # -5 y +5: recupera
    assert resolver_varios(cliente, bd, luna, 4)[3]["reto"]["cuenta"] == "100 + 50"


def test_bloque_sin_ganancia_no_tiene_reto(cliente, bd, luna):
    dar(bd, 0)
    resultados = []
    for _ in range(5):
        ejercicio = pedir(cliente, luna)
        resolver(cliente, bd, luna, ejercicio, bien=False)
        resultados.append(resolver(cliente, bd, luna, ejercicio).json()["reto"])
    assert resultados == [None] * 5
    assert resolver_varios(cliente, bd, luna)[4]["reto"]  # empieza un bloque nuevo


def test_reto_sin_responder_no_se_pierde(cliente, bd, luna):
    primero = resolver_varios(cliente, bd, luna)[4]["reto"]
    assert resolver_varios(cliente, bd, luna)[4]["reto"] is None
    assert pendiente(cliente, luna) == primero
    responder(cliente, luna, primero, 65)
    # El bloque siguió sumando mientras tanto: 5 + 1 ejercicios de 15.
    assert resolver_varios(cliente, bd, luna, 1)[0]["reto"]["cuenta"] == "81 + 90"


def test_reto_ajeno_y_tutores(cliente, bd, luna):
    reto = resolver_varios(cliente, bd, luna)[4]["reto"]
    sol, tutor = con_token(crear_estudiante(cliente, "Sol")), con_token(crear_tutor(cliente))
    assert responder(cliente, sol, reto, 65).status_code == 404
    assert responder(cliente, tutor, reto, 65).status_code == 403
    assert responder(cliente, luna, reto, -1).status_code == 422


# ---------- Tienda ----------


def comprar(cliente, quien, articulo):
    return cliente.post(f"/tienda/{articulo}/compra", headers=quien)


def test_comprar(cliente, bd, luna):
    dar(bd, 40)
    tienda = cliente.get("/tienda", headers=luna).json()
    assert tienda["dracmas"] == 40 and len(tienda["articulos"]) == 9
    assert tienda["articulos"][0] == {
        "id": "gafas", "nombre": "Gafas", "tipo": "accesorio", "precio": 15, "es_mio": False}
    assert comprar(cliente, luna, "gafas").json() == {"dracmas": 25}
    assert "Ya tienes" in comprar(cliente, luna, "gafas").json()["detail"]
    falta = comprar(cliente, luna, "bufanda")
    assert (falta.status_code, falta.json()["detail"]) == (409, "Te faltan 10 dracmas.")
    assert comprar(cliente, luna, "corona").status_code == 404
    tienda = cliente.get("/tienda", headers=luna).json()
    assert tienda["dracmas"] == 25
    assert [a["id"] for a in tienda["articulos"] if a["es_mio"]] == ["gafas"]


def test_gastar_durante_un_bloque_no_rompe_el_reto(cliente, bd, luna):
    resolver_varios(cliente, bd, luna, 4)  # 50
    comprar(cliente, luna, "bufanda")
    # Ganó 65, pero solo le quedan 30.
    assert resolver_varios(cliente, bd, luna, 1)[0]["reto"] == {
        "id": pendiente(cliente, luna)["id"], "cuenta": "0 + 30", "premio": 16}
