"""Funciones que comparten las pruebas."""

CLAVE = "clave-de-prueba"


def crear_estudiante(cliente, apodo="Luna"):
    return cliente.post("/cuentas/estudiantes", json={"apodo": apodo, "contrasena": CLAVE})


def crear_tutor(cliente, correo="tutora@example.com", rol="docente"):
    return cliente.post(
        "/cuentas/tutores", json={"correo": correo, "contrasena": CLAVE, "rol": rol}
    )


def con_token(respuesta):
    return {"Authorization": f"Bearer {respuesta.json()['token']}"}
