"""Pruebas del código que confirma el correo al registrarse."""

import re

from ayudas import CLAVE, crear_estudiante


def pedir(cliente, correo="sol@gmail.com"):
    respuesta = cliente.post("/cuentas/codigo", json={"correo": correo})
    assert respuesta.status_code == 202
    return respuesta.json()


def codigo_de(buzon):
    return re.search(r"\b\d{6}\b", buzon[-1][1])[0]


def registrar(cliente, codigo, apodo="Sol", correo="sol@gmail.com"):
    datos = {"apodo": apodo, "correo": correo, "contrasena": CLAVE, "codigo": codigo}
    return cliente.post("/cuentas/estudiantes", json=datos).status_code


def otro(codigo):
    return "000000" if codigo != "000000" else "111111"


def test_registro_con_codigo(cliente, buzon):
    pedir(cliente, "Sol@gmail.com")
    codigo = codigo_de(buzon)
    assert registrar(cliente, otro(codigo)) == 400
    assert registrar(cliente, codigo, correo="ajeno@gmail.com") == 400  # vale para un solo correo
    assert registrar(cliente, codigo) == 201
    assert registrar(cliente, codigo, apodo="Sol2") == 400  # y una sola vez


def test_tutor_con_codigo(cliente, buzon):
    datos = {"correo": "ana@gmail.com", "contrasena": CLAVE, "rol": "docente"}
    assert cliente.post("/cuentas/tutores", json=datos).status_code == 422
    pedir(cliente, "ana@gmail.com")
    datos["codigo"] = codigo_de(buzon)
    assert cliente.post("/cuentas/tutores", json=datos).status_code == 201


def test_apodo_ocupado_no_gasta_el_codigo(cliente, buzon):
    crear_estudiante(cliente)
    pedir(cliente)
    codigo = codigo_de(buzon)
    assert registrar(cliente, codigo, apodo="Luna") == 409
    assert registrar(cliente, codigo) == 201


def test_no_revela_si_el_correo_tiene_cuenta(cliente, bd, buzon):
    crear_estudiante(cliente)
    bd.execute("UPDATE codigos_de_correo SET creado_en = creado_en - interval '2 minutes'")
    bd.commit()
    assert pedir(cliente, "luna@gmail.com") == pedir(cliente)
    aviso = buzon[0][1]
    assert "ya tiene una cuenta" in aviso and not re.search(r"\d{6}", aviso)
    assert registrar(cliente, "000000", correo="luna@gmail.com") == 400


def test_cinco_fallos_anulan_el_codigo_y_hay_limite(cliente, buzon):
    pedir(cliente)
    pedir(cliente)
    assert len(buzon) == 1  # uno por minuto
    codigo = codigo_de(buzon)
    assert [registrar(cliente, otro(codigo)) for _ in range(5)] == [400] * 5
    assert registrar(cliente, codigo) == 400


def test_un_codigo_de_registro_no_cambia_contrasenas(cliente, buzon):
    pedir(cliente)
    codigo = codigo_de(buzon)
    registrar(cliente, codigo)
    datos = {"correo": "sol@gmail.com", "codigo": codigo, "contrasena_nueva": "otra-clave-1"}
    assert cliente.post("/recuperacion/confirmar", json=datos).status_code == 400


def test_los_correos_sin_cuenta_se_borran(cliente, bd, buzon):
    pedir(cliente)
    bd.execute("UPDATE codigos_de_correo SET creado_en = creado_en - interval '25 hours'")
    bd.commit()
    pedir(cliente, "otra@gmail.com")
    filas = bd.execute("SELECT correo FROM codigos_de_correo").fetchall()
    assert [f["correo"] for f in filas] == ["otra@gmail.com"]
