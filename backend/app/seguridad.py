"""Contraseñas, sesiones y permisos."""

import hashlib
import secrets
from datetime import UTC, datetime, timedelta
from typing import Annotated

import psycopg
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pwdlib import PasswordHash

from app.base_de_datos import Conexion

DURACION_SESION = timedelta(days=30)

_argon2 = PasswordHash.recommended()
# Se usa cuando el usuario no existe, para tardar lo mismo que cuando sí existe.
# Así nadie averigua qué cuentas hay midiendo el tiempo de respuesta.
_HASH_DE_RELLENO = _argon2.hash(secrets.token_urlsafe())


def cifrar_contrasena(contrasena: str) -> str:
    return _argon2.hash(contrasena)


def contrasena_correcta(contrasena: str, hash_guardado: str | None) -> bool:
    coincide = _argon2.verify(contrasena, hash_guardado or _HASH_DE_RELLENO)
    return coincide and hash_guardado is not None


def _huella(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def crear_sesion(conexion: psycopg.Connection, usuario_id: int) -> str:
    """Guarda la huella de un token nuevo y devuelve el token para la app."""
    # De paso, borra las sesiones vencidas de este usuario.
    conexion.execute(
        "DELETE FROM sesiones WHERE usuario_id = %s AND vence_en <= now()",
        (usuario_id,),
    )
    token = secrets.token_urlsafe(32)
    conexion.execute(
        "INSERT INTO sesiones (token_hash, usuario_id, vence_en) VALUES (%s, %s, %s)",
        (_huella(token), usuario_id, datetime.now(UTC) + DURACION_SESION),
    )
    return token


def cerrar_sesion(conexion: psycopg.Connection, token: str) -> None:
    conexion.execute("DELETE FROM sesiones WHERE token_hash = %s", (_huella(token),))


# Lee la cabecera "Authorization: Bearer <token>" y agrega el botón Authorize a /docs.
_lector_de_token = HTTPBearer(auto_error=False)
Credenciales = Annotated[
    HTTPAuthorizationCredentials | None, Depends(_lector_de_token)
]


def _usuario_actual(credenciales: Credenciales, conexion: Conexion) -> dict:
    usuario = None
    if credenciales:
        usuario = conexion.execute(
            """SELECT u.id, u.usuario, u.correo, u.tipo
                 FROM sesiones s JOIN usuarios u ON u.id = s.usuario_id
                WHERE s.token_hash = %s AND s.vence_en > now()""",
            (_huella(credenciales.credentials),),
        ).fetchone()
    if usuario is None:
        raise HTTPException(
            401, "Inicia sesión para continuar.", headers={"WWW-Authenticate": "Bearer"}
        )
    return usuario | {"token": credenciales.credentials}


# Las rutas que piden un parámetro de este tipo solo funcionan con sesión iniciada.
UsuarioActual = Annotated[dict, Depends(_usuario_actual, scope="function")]


def _solo_tutor(usuario: UsuarioActual) -> dict:
    if usuario["tipo"] != "tutor":
        raise HTTPException(403, "Esta opción es solo para tutores.")
    return usuario


def _solo_estudiante(usuario: UsuarioActual) -> dict:
    if usuario["tipo"] != "estudiante":
        raise HTTPException(403, "Esta opción es solo para estudiantes.")
    return usuario


TutorActual = Annotated[dict, Depends(_solo_tutor, scope="function")]
EstudianteActual = Annotated[dict, Depends(_solo_estudiante, scope="function")]
