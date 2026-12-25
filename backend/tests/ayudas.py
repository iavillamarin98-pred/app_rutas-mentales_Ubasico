"""Funciones que comparten las pruebas."""

from app.base_de_datos import abrir_conexion
from app.seguridad import cifrar_contrasena

CLAVE = "clave-de-prueba"
CODIGO = "123456"
_HASH_DEL_CODIGO = cifrar_contrasena(CODIGO)


def con_codigo(correo):
    """Deja el correo listo para registrarse, como si ya hubiera recibido el CODIGO."""
    with abrir_conexion() as conexion:
        conexion.execute(
            """INSERT INTO codigos_de_correo (correo, uso, codigo_hash, vence_en)
               VALUES (lower(%s), 'confirmar', %s, now() + interval '15 minutes')""",
            (correo, _HASH_DEL_CODIGO),
        )
    return {"correo": correo, "codigo": CODIGO}


def crear_estudiante(cliente, apodo="Luna"):
    datos = {"apodo": apodo, "contrasena": CLAVE} | con_codigo(f"{apodo}@gmail.com")
    return cliente.post("/cuentas/estudiantes", json=datos)


def crear_tutor(cliente, correo="tutora@gmail.com", rol="docente"):
    datos = {"contrasena": CLAVE, "rol": rol} | con_codigo(correo)
    return cliente.post("/cuentas/tutores", json=datos)


def abrir_islas(cliente, tutor, curso_id, *temas):
    for tema in temas:
        ruta = f"/cursos/{curso_id}/islas/{tema}"
        assert cliente.put(ruta, json={"desbloqueada": True}, headers=tutor).status_code == 204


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
