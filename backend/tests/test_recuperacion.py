"""Pruebas del correo y de la recuperación de la cuenta."""

import re
import smtplib

import pytest

from app import correo, recuperacion
from ayudas import CLAVE, con_token, crear_estudiante, crear_tutor

NUEVA = "clave-nueva-123"


@pytest.fixture
def buzon(monkeypatch):
    """Guarda los correos en vez de enviarlos."""
    enviados = []
    monkeypatch.setattr(
        recuperacion, "enviar", lambda destino, asunto, texto: enviados.append((destino, texto))
    )
    return enviados


def pedir(cliente, direccion="luna@gmail.com"):
    respuesta = cliente.post("/recuperacion", json={"correo": direccion})
    assert respuesta.status_code == 202
    return respuesta.json()


def codigo_de(buzon):
    return re.search(r"\b\d{6}\b", buzon[-1][1])[0]


def confirmar(cliente, codigo, direccion="luna@gmail.com"):
    datos = {"correo": direccion, "codigo": codigo, "contrasena_nueva": NUEVA}
    return cliente.post("/recuperacion/confirmar", json=datos)


def entrar(cliente, usuario, contrasena):
    datos = {"usuario": usuario, "contrasena": contrasena}
    return cliente.post("/sesiones", json=datos).status_code


def permitir_otro_codigo(bd):
    bd.execute("UPDATE codigos_recuperacion SET creado_en = creado_en - interval '2 minutes'")
    bd.commit()


def test_recorrido_completo(cliente, buzon):
    vieja = con_token(crear_estudiante(cliente))
    pedir(cliente, "LUNA@gmail.com")
    assert buzon[0][0] == "Luna@gmail.com" and "Hola, Luna" in buzon[0][1]
    codigo = codigo_de(buzon)
    respuesta = confirmar(cliente, codigo)
    assert respuesta.status_code == 200
    assert cliente.get("/yo", headers=con_token(respuesta)).status_code == 200
    assert cliente.get("/yo", headers=vieja).status_code == 401  # se cerró la sesión anterior
    assert entrar(cliente, "Luna", CLAVE) == 401
    assert entrar(cliente, "luna@gmail.com", NUEVA) == 201  # también se entra con el correo
    assert confirmar(cliente, codigo).status_code == 400  # el código sirve una sola vez


def test_no_revela_si_el_correo_existe(cliente, buzon):
    crear_estudiante(cliente)
    assert pedir(cliente) == pedir(cliente, "nadie@gmail.com")
    assert len(buzon) == 1
    malo = "000000" if codigo_de(buzon) != "000000" else "111111"
    con_cuenta, sin_cuenta = confirmar(cliente, malo), confirmar(cliente, malo, "nadie@gmail.com")
    assert con_cuenta.status_code == sin_cuenta.status_code == 400
    assert con_cuenta.json() == sin_cuenta.json()


def test_el_codigo_se_anula_tras_cinco_fallos(cliente, buzon):
    crear_estudiante(cliente)
    pedir(cliente)
    bueno = codigo_de(buzon)
    malo = "000000" if bueno != "000000" else "111111"
    assert [confirmar(cliente, malo).status_code for _ in range(5)] == [400] * 5
    assert confirmar(cliente, bueno).status_code == 400


def test_el_codigo_vence_y_solo_vale_el_ultimo(cliente, bd, buzon):
    crear_estudiante(cliente)
    pedir(cliente)
    primero = codigo_de(buzon)
    permitir_otro_codigo(bd)
    pedir(cliente)
    segundo = codigo_de(buzon)
    if primero != segundo:
        assert confirmar(cliente, primero).status_code == 400
    bd.execute("UPDATE codigos_recuperacion SET vence_en = now()")
    bd.commit()
    assert confirmar(cliente, segundo).status_code == 400


def test_limite_de_correos(cliente, bd, buzon):
    crear_estudiante(cliente)
    pedir(cliente)
    pedir(cliente)
    assert len(buzon) == 1  # uno por minuto
    for _ in range(6):
        permitir_otro_codigo(bd)
        pedir(cliente)
    assert len(buzon) == recuperacion.CODIGOS_POR_DIA


def test_recuperar_quita_el_bloqueo_por_fallos(cliente, buzon):
    crear_estudiante(cliente)
    for _ in range(5):
        entrar(cliente, "Luna", "clave-equivocada")
    assert entrar(cliente, "Luna", CLAVE) == 429
    pedir(cliente)
    confirmar(cliente, codigo_de(buzon))
    assert entrar(cliente, "Luna", NUEVA) == 201


def test_el_codigo_no_se_guarda_tal_cual(cliente, bd, buzon):
    crear_estudiante(cliente)
    pedir(cliente)
    guardado = bd.execute("SELECT codigo_hash FROM codigos_recuperacion").fetchone()["codigo_hash"]
    assert guardado.startswith("$argon2") and codigo_de(buzon) not in guardado[:20]


def test_registro_pide_gmail_y_no_lo_repite(cliente, monkeypatch):
    datos = {"apodo": "Luna", "contrasena": CLAVE}
    assert cliente.post("/cuentas/estudiantes", json=datos).status_code == 422
    otro_dominio = datos | {"correo": "luna@otro.com"}
    assert cliente.post("/cuentas/estudiantes", json=otro_dominio).status_code == 422
    assert crear_tutor(cliente, correo="ana@otro.com").status_code == 422
    crear_estudiante(cliente)
    repetido = datos | {"apodo": "Sol", "correo": "LUNA@gmail.com"}
    assert cliente.post("/cuentas/estudiantes", json=repetido).status_code == 409
    # Con la lista vacía en el .env vale cualquier dominio.
    monkeypatch.setattr("app.cuentas.configuracion.dominios_de_correo", "")
    assert crear_tutor(cliente, correo="ana@otro.com").status_code == 201


def test_cuenta_antigua_sin_correo_lo_agrega(cliente, bd, buzon):
    luna = con_token(crear_estudiante(cliente))
    bd.execute("UPDATE usuarios SET correo = NULL")
    bd.commit()
    assert cliente.get("/yo", headers=luna).json()["correo"] is None
    datos = {"correo": "nuevo@gmail.com", "contrasena": "no-es-la-clave"}
    assert cliente.put("/yo/correo", json=datos, headers=luna).status_code == 403
    datos["contrasena"] = CLAVE
    assert cliente.put("/yo/correo", json=datos, headers=luna).status_code == 204
    pedir(cliente, "nuevo@gmail.com")
    assert len(buzon) == 1


def test_el_correo_del_estudiante_es_privado(cliente):
    luna, tutor = con_token(crear_estudiante(cliente)), con_token(crear_tutor(cliente))
    curso = cliente.post("/cursos", json={"nombre": "8.º A"}, headers=tutor).json()
    datos = {"codigo": curso["codigo"], "acepto_permiso": True}
    cliente.post("/inscripciones", json=datos, headers=luna)
    base = f"/cursos/{curso['id']}"
    lista = cliente.get(f"{base}/estudiantes", headers=tutor)
    vistas = [lista, cliente.get(f"{base}/reporte", headers=tutor),
              cliente.get(f"{base}/estudiantes/{lista.json()[0]['id']}/reporte", headers=tutor)]
    assert all(v.status_code == 200 and "Luna" in v.text for v in vistas)
    assert not any("gmail" in v.text for v in vistas)


# ---------- Envío ----------


def test_sin_cuenta_remitente_se_muestra_en_los_registros(caplog, monkeypatch):
    monkeypatch.setattr(correo.registro, "propagate", True)
    correo.enviar("luna@gmail.com", "Asunto", "Tu código es: 123456")
    assert "CORREO DE PRUEBA" in caplog.text and "123456" in caplog.text


def test_con_cuenta_remitente_se_envia_cifrado(caplog, monkeypatch):
    pasos = []

    class ServidorFalso:
        def __init__(self, *_, **__): pass
        def __enter__(self): return self
        def __exit__(self, *_): pass
        def starttls(self, context): pasos.append("cifrar")
        def login(self, usuario, clave): pasos.append((usuario, clave))
        def send_message(self, mensaje): pasos.append((mensaje["To"], mensaje.get_content().strip()))

    monkeypatch.setattr(smtplib, "SMTP", ServidorFalso)
    monkeypatch.setattr(correo.configuracion, "smtp_usuario", "app@gmail.com")
    monkeypatch.setattr(correo.configuracion, "smtp_clave", "abcd efgh")
    monkeypatch.setattr(correo.registro, "propagate", True)
    caplog.set_level("INFO")
    correo.enviar("luna@gmail.com", "Asunto", "Tu código es: 123456")
    assert pasos == ["cifrar", ("app@gmail.com", "abcdefgh"), ("luna@gmail.com", "Tu código es: 123456")]

    def rechazar(*_):
        raise smtplib.SMTPAuthenticationError(535, b"mala clave")

    monkeypatch.setattr(ServidorFalso, "login", rechazar)
    correo.enviar("luna@gmail.com", "Asunto", "Tu código es: 654321")  # no se cae
    assert caplog.text.count("Correo enviado") == 1 and "luna@" not in caplog.text
    assert "No se pudo enviar" in caplog.text
    assert "123456" not in caplog.text and "654321" not in caplog.text
