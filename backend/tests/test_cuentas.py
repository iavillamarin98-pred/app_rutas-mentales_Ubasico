"""Pruebas de registro, inicio y cierre de sesión."""

import pytest

from app.base_de_datos import aplicar_migraciones

CLAVE = "clave-de-prueba"


def crear_estudiante(cliente, apodo="Luna"):
    return cliente.post("/cuentas/estudiantes", json={"apodo": apodo, "contrasena": CLAVE})


def crear_tutor(cliente, correo="tutora@example.com", rol="docente"):
    return cliente.post(
        "/cuentas/tutores", json={"correo": correo, "contrasena": CLAVE, "rol": rol}
    )


def entrar(cliente, usuario, contrasena=CLAVE):
    return cliente.post("/sesiones", json={"usuario": usuario, "contrasena": contrasena})


def con_token(respuesta):
    return {"Authorization": f"Bearer {respuesta.json()['token']}"}


def test_estudiante_se_registra_y_ve_su_cuenta(cliente):
    registro = crear_estudiante(cliente)
    assert registro.status_code == 201
    yo = cliente.get("/yo", headers=con_token(registro))
    assert yo.json() == {
        "usuario": "Luna", "tipo": "estudiante", "companero": None,
        "avatar": {}, "dracmas": 0, "racha": 0, "configuracion": {},
    }


def test_tutor_se_registra_y_ve_su_cuenta(cliente):
    registro = crear_tutor(cliente, rol="familiar")
    assert registro.status_code == 201
    yo = cliente.get("/yo", headers=con_token(registro))
    assert yo.json() == {"usuario": "tutora@example.com", "tipo": "tutor", "rol": "familiar"}


def test_no_se_repite_el_usuario_ni_con_otras_mayusculas(cliente):
    crear_estudiante(cliente, "Ñandú")
    assert crear_estudiante(cliente, "ñANDÚ").status_code == 409


def test_iniciar_sesion_ignora_mayusculas_y_espacios(cliente):
    crear_estudiante(cliente)
    respuesta = entrar(cliente, " LUNA ")
    assert respuesta.status_code == 201
    assert cliente.get("/yo", headers=con_token(respuesta)).status_code == 200


def test_clave_mala_y_usuario_inexistente_responden_igual(cliente):
    crear_estudiante(cliente)
    clave_mala = entrar(cliente, "Luna", "otra-clave-mala")
    no_existe = entrar(cliente, "Nadie")
    assert clave_mala.status_code == no_existe.status_code == 401
    assert clave_mala.json() == no_existe.json()


def test_cerrar_sesion_invalida_solo_ese_token(cliente):
    primera = con_token(crear_estudiante(cliente))
    segunda = con_token(entrar(cliente, "Luna"))
    assert cliente.delete("/sesiones/actual", headers=primera).status_code == 204
    assert cliente.get("/yo", headers=primera).status_code == 401
    assert cliente.get("/yo", headers=segunda).status_code == 200


def test_sesion_vencida_no_sirve(cliente, bd):
    token = con_token(crear_estudiante(cliente))
    bd.execute("UPDATE sesiones SET vence_en = now() - interval '1 second'")
    bd.commit()
    assert cliente.get("/yo", headers=token).status_code == 401


def test_sin_token_o_con_uno_inventado_no_entra(cliente):
    assert cliente.get("/yo").status_code == 401
    assert cliente.get("/yo", headers={"Authorization": "Bearer inventado"}).status_code == 401


def test_no_se_guarda_la_contrasena_ni_el_token(cliente, bd):
    token = crear_estudiante(cliente).json()["token"]
    guardada = bd.execute("SELECT contrasena_hash FROM usuarios").fetchone()
    assert guardada["contrasena_hash"].startswith("$argon2")
    assert bd.execute("SELECT token_hash FROM sesiones").fetchone()["token_hash"] != token


@pytest.mark.parametrize("apodo", ["ab", "a" * 21, "nina@example.com", "dos palabras"])
def test_apodos_no_permitidos(cliente, apodo):
    assert crear_estudiante(cliente, apodo).status_code == 422


def test_datos_de_tutor_no_permitidos(cliente):
    assert crear_tutor(cliente, correo="sin-arroba").status_code == 422
    assert crear_tutor(cliente, rol="director").status_code == 422


def test_contrasena_corta_no_permitida(cliente):
    datos = {"apodo": "Luna", "contrasena": "1234567"}
    assert cliente.post("/cuentas/estudiantes", json=datos).status_code == 422


def test_las_migraciones_no_se_repiten(cliente, bd):
    aplicar_migraciones()
    filas = bd.execute("SELECT archivo FROM migraciones").fetchall()
    assert [f["archivo"] for f in filas] == ["001_cuentas.sql"]
