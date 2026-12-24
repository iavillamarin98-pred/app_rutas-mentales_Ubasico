"""Rutas de cuentas: registrarse, iniciar sesión, cerrar sesión y ver la cuenta."""

import unicodedata
from typing import Annotated, Literal

import psycopg
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, BeforeValidator, Field

from app.base_de_datos import Conexion
from app.seguridad import (
    UsuarioActual,
    cerrar_sesion,
    cifrar_contrasena,
    contrasena_correcta,
    crear_sesion,
)

rutas = APIRouter(tags=["cuentas"])


def _limpiar(texto: object) -> object:
    # Quita espacios sobrantes y unifica las tildes: "é" se puede escribir de dos formas.
    return unicodedata.normalize("NFC", texto.strip()) if isinstance(texto, str) else texto


# ---------- Qué datos acepta cada ruta ----------
# Si algo no cumple estas reglas, FastAPI responde 422 sin llegar a nuestro código.

# Letras, números y guion bajo. Sin "@": así no guardamos correos de estudiantes.
Apodo = Annotated[
    str, BeforeValidator(_limpiar), Field(min_length=3, max_length=20, pattern=r"^\w+$")
]
Correo = Annotated[
    str,
    BeforeValidator(_limpiar),
    Field(max_length=254, pattern=r"^[^@\s]+@[^@\s]+\.[^@\s]+$"),
]
Contrasena = Annotated[str, Field(min_length=8, max_length=128)]


class EstudianteNuevo(BaseModel):
    apodo: Apodo
    contrasena: Contrasena


class TutorNuevo(BaseModel):
    correo: Correo
    contrasena: Contrasena
    rol: Literal["docente", "familiar", "especialista"]


class DatosDeIngreso(BaseModel):
    usuario: Annotated[str, BeforeValidator(_limpiar), Field(max_length=254)]
    contrasena: Annotated[str, Field(max_length=128)]


class SesionIniciada(BaseModel):
    token: str
    tipo: Literal["estudiante", "tutor"]


# ---------- Rutas ----------


def _crear_usuario(
    conexion: psycopg.Connection, usuario: str, contrasena: str, tipo: str
) -> int:
    try:
        fila = conexion.execute(
            """INSERT INTO usuarios (usuario, contrasena_hash, tipo)
               VALUES (%s, %s, %s) RETURNING id""",
            (usuario, cifrar_contrasena(contrasena), tipo),
        ).fetchone()
    except psycopg.errors.UniqueViolation:
        raise HTTPException(409, "Ese nombre de usuario ya existe. Prueba con otro.")
    return fila["id"]


@rutas.post("/cuentas/estudiantes", status_code=201)
def registrar_estudiante(datos: EstudianteNuevo, conexion: Conexion) -> SesionIniciada:
    usuario_id = _crear_usuario(conexion, datos.apodo, datos.contrasena, "estudiante")
    conexion.execute("INSERT INTO estudiantes (usuario_id) VALUES (%s)", (usuario_id,))
    return SesionIniciada(token=crear_sesion(conexion, usuario_id), tipo="estudiante")


@rutas.post("/cuentas/tutores", status_code=201)
def registrar_tutor(datos: TutorNuevo, conexion: Conexion) -> SesionIniciada:
    usuario_id = _crear_usuario(conexion, datos.correo, datos.contrasena, "tutor")
    conexion.execute(
        "INSERT INTO tutores (usuario_id, rol) VALUES (%s, %s)", (usuario_id, datos.rol)
    )
    return SesionIniciada(token=crear_sesion(conexion, usuario_id), tipo="tutor")


@rutas.post("/sesiones", status_code=201)
def iniciar_sesion(datos: DatosDeIngreso, conexion: Conexion) -> SesionIniciada:
    cuenta = conexion.execute(
        """SELECT id, contrasena_hash, tipo FROM usuarios
            WHERE lower(usuario) = lower(%s)""",
        (datos.usuario,),
    ).fetchone()
    hash_guardado = cuenta["contrasena_hash"] if cuenta else None
    if not contrasena_correcta(datos.contrasena, hash_guardado):
        # El mismo mensaje en los dos casos: no revela si la cuenta existe.
        raise HTTPException(401, "El usuario o la contraseña no coinciden.")
    return SesionIniciada(token=crear_sesion(conexion, cuenta["id"]), tipo=cuenta["tipo"])


@rutas.delete("/sesiones/actual", status_code=204)
def salir(usuario: UsuarioActual, conexion: Conexion) -> None:
    cerrar_sesion(conexion, usuario["token"])


@rutas.get("/yo")
def ver_mi_cuenta(usuario: UsuarioActual, conexion: Conexion) -> dict:
    if usuario["tipo"] == "estudiante":
        consulta = """SELECT companero, avatar, dracmas, racha, configuracion
                        FROM estudiantes WHERE usuario_id = %s"""
    else:
        consulta = "SELECT rol FROM tutores WHERE usuario_id = %s"
    detalle = conexion.execute(consulta, (usuario["id"],)).fetchone()
    return {"usuario": usuario["usuario"], "tipo": usuario["tipo"], **detalle}
