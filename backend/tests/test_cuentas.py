"""Pruebas de registro, inicio y cierre de sesión."""

import pytest

from app.base_de_datos import CARPETA_MIGRACIONES, aplicar_migraciones
from ayudas import CLAVE, con_token, crear_estudiante, crear_tutor

def entrar(cliente, usuario, contrasena=CLAVE):
    return cliente.post("/sesiones", json={"usuario": usuario, "contrasena": contrasena})


def test_estudiante_se_registra_y_ve_su_cuenta(cliente):
    registro = crear_estudiante(cliente)
    assert registro.status_code == 201
    yo = cliente.get("/yo", headers=con_token(registro))
    assert yo.json() == {
        "usuario": "Luna", "correo": "Luna@gmail.com", "tipo": "estudiante", "companero": None,
        "grado": "8egb", "avatar": {}, "dracmas": 0, "racha": 0, "configuracion": {},
    }


def test_tutor_se_registra_y_ve_su_cuenta(cliente):
    registro = crear_tutor(cliente, rol="familiar")
    assert registro.status_code == 201
    yo = cliente.get("/yo", headers=con_token(registro))
    assert yo.json() == {
        "usuario": "tutora@gmail.com", "correo": "tutora@gmail.com",
        "tipo": "tutor", "rol": "familiar",
    }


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
    datos = {"apodo": "Luna", "correo": "luna@gmail.com", "codigo": "123456",
             "contrasena": "1234567"}
    assert cliente.post("/cuentas/estudiantes", json=datos).status_code == 422


def test_las_migraciones_no_se_repiten(cliente, bd):
    aplicar_migraciones()
    filas = bd.execute("SELECT archivo FROM migraciones").fetchall()
    archivos = {ruta.name for ruta in CARPETA_MIGRACIONES.glob("*.sql")}
    assert len(filas) == len(archivos)
    assert {f["archivo"] for f in filas} == archivos


def fallar(cliente, veces):
    return [entrar(cliente, "Luna", "clave-equivocada").status_code for _ in range(veces)]


def test_tras_cinco_fallos_hay_que_esperar(cliente, bd):
    crear_estudiante(cliente)
    crear_estudiante(cliente, "Sol")
    esperas = []
    for _ in range(4):
        assert fallar(cliente, 6) == [401] * 5 + [429]
        bloqueada = entrar(cliente, "Luna")  # ni con la contraseña buena
        assert bloqueada.status_code == 429
        esperas.append(round(int(bloqueada.headers["Retry-After"]) / 60))
        assert entrar(cliente, "Sol").status_code == 201  # a los demás no les afecta
        bd.execute("UPDATE usuarios SET bloqueado_hasta = now() WHERE usuario = 'Luna'")
        bd.commit()
    assert esperas == [1, 5, 15, 15]
    assert entrar(cliente, "Luna").status_code == 201


def test_entrar_bien_borra_los_fallos(cliente):
    crear_estudiante(cliente)
    for _ in range(2):
        assert fallar(cliente, 4) == [401] * 4
        assert entrar(cliente, "Luna").status_code == 201
