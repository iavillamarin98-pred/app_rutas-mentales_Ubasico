"""Funciones que comparten las pruebas."""

CLAVE = "clave-de-prueba"


def crear_estudiante(cliente, apodo="Luna"):
    datos = {"apodo": apodo, "correo": f"{apodo}@gmail.com", "contrasena": CLAVE}
    return cliente.post("/cuentas/estudiantes", json=datos)


def crear_tutor(cliente, correo="tutora@gmail.com", rol="docente"):
    return cliente.post(
        "/cuentas/tutores", json={"correo": correo, "contrasena": CLAVE, "rol": rol}
    )


def resolver(cliente, bd, alumno, ejercicio, bien=True):
    """Responde un ejercicio. La respuesta correcta se mira en la base de datos."""
    correcta = bd.execute(
        """SELECT e.respuesta FROM asignaciones a JOIN ejercicios e ON e.id = a.ejercicio_id
            WHERE a.id = %s""",
        (ejercicio["id"],),
    ).fetchone()["respuesta"]
    bd.commit()
    elegida = correcta if bien else next(o for o in ejercicio["opciones"] if o != correcta)
    return cliente.post(
        f"/ejercicios/{ejercicio['id']}/respuesta",
        json={"respuesta": elegida, "segundos": 12}, headers=alumno,
    )


def con_token(respuesta):
    return {"Authorization": f"Bearer {respuesta.json()['token']}"}
