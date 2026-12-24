"""Rutas de cuentas: registrarse, iniciar sesión, cerrar sesión y ver la cuenta."""

import unicodedata
from typing import Annotated, Literal

import psycopg
from fastapi import APIRouter, BackgroundTasks, HTTPException
from pydantic import AfterValidator, BaseModel, BeforeValidator, Field

from app.base_de_datos import Conexion
from app.codigos import MINUTOS_DE_VALIDEZ, CodigoEscrito, crear_codigo, usar_codigo
from app.config import configuracion
from app.correo import enviar
from app.idiomas import Idioma, traducir
from app.islas import Grado
from app.seguridad import (
    UsuarioActual,
    cerrar_sesion,
    cifrar_contrasena,
    contrasena_correcta,
    crear_sesion,
)

rutas = APIRouter(tags=["cuentas"])

# Cada 5 contraseñas malas seguidas hay que esperar: 1 minuto, luego 5 y después 15.
FALLOS_PERMITIDOS = 5
MINUTOS_DE_ESPERA = [1, 5, 15]


def limpiar(texto: object) -> object:
    # Quita espacios sobrantes y unifica las tildes: "é" se puede escribir de dos formas.
    return unicodedata.normalize("NFC", texto.strip()) if isinstance(texto, str) else texto


def _dominio_permitido(correo: str) -> str:
    dominios = [d.strip().lower() for d in configuracion.dominios_de_correo.split(",") if d.strip()]
    if dominios and correo.rsplit("@", 1)[1].lower() not in dominios:
        raise ValueError(f"El correo debe ser de: {', '.join(dominios)}")
    return correo


# ---------- Qué datos acepta cada ruta ----------
# Si algo no cumple estas reglas, FastAPI responde 422 sin llegar a nuestro código.

# Letras, números y guion bajo. Sin "@": es lo que ven los demás, no puede ser un correo.
Apodo = Annotated[
    str, BeforeValidator(limpiar), Field(min_length=3, max_length=20, pattern=r"^\w+$")
]
Correo = Annotated[
    str,
    BeforeValidator(limpiar),
    Field(max_length=254, pattern=r"^[^@\s]+@[^@\s]+\.[^@\s]+$"),
    AfterValidator(_dominio_permitido),
]
Contrasena = Annotated[str, Field(min_length=8, max_length=128)]


class CorreoPorConfirmar(BaseModel):
    correo: Correo


class EstudianteNuevo(BaseModel):
    apodo: Apodo
    # Solo para recuperar la cuenta. No lo ven ni el tutor ni los compañeros.
    correo: Correo
    contrasena: Contrasena
    codigo: CodigoEscrito  # el que llegó al correo (POST /cuentas/codigo)
    grado: Grado = "8egb"


class TutorNuevo(BaseModel):
    correo: Correo
    contrasena: Contrasena
    codigo: CodigoEscrito
    rol: Literal["docente", "familiar", "especialista"]


class CambioDeCorreo(BaseModel):
    correo: Correo
    contrasena: Annotated[str, Field(max_length=128)]
    codigo: CodigoEscrito  # enviado al correo nuevo


class DatosDeIngreso(BaseModel):
    # El apodo o el correo.
    usuario: Annotated[str, BeforeValidator(limpiar), Field(max_length=254)]
    contrasena: Annotated[str, Field(max_length=128)]


class SesionIniciada(BaseModel):
    token: str
    tipo: Literal["estudiante", "tutor"]


# ---------- Rutas ----------


@rutas.post("/cuentas/codigo", status_code=202)
def confirmar_correo(
    datos: CorreoPorConfirmar, tareas: BackgroundTasks, conexion: Conexion, idioma: Idioma
) -> dict:
    """Envía un código al correo. Se escribe al registrarse o al cambiar de correo."""
    codigo = crear_codigo(conexion, datos.correo, "confirmar")
    cuenta = conexion.execute(
        "SELECT usuario FROM usuarios WHERE lower(correo) = lower(%s)", (datos.correo,)
    ).fetchone()
    if codigo and cuenta:
        # Se le cuenta solo al dueño del correo, no a quien está frente a la app.
        tareas.add_task(
            enviar,
            datos.correo,
            traducir("Ya tienes una cuenta en Aristóteles", idioma),
            traducir(
                "Hola, {usuario}.\n\nEste correo ya tiene una cuenta. Entra con él o, si olvidaste "
                "la contraseña, usa la opción de recuperar la cuenta.\n"
                "Si no fuiste tú, ignora este correo.",
                idioma, usuario=cuenta["usuario"],
            ),
        )
    elif codigo:
        tareas.add_task(
            enviar,
            datos.correo,
            traducir("Tu código para confirmar el correo", idioma),
            traducir(
                "Hola.\n\nTu código es: {codigo}\n\n"
                "Sirve durante {minutos} minutos. No lo compartas con nadie.\n"
                "Si no lo pediste, ignora este correo.",
                idioma, codigo=codigo, minutos=MINUTOS_DE_VALIDEZ,
            ),
        )
    return {"mensaje": traducir(
        "Te enviamos un correo. Si no llega en un minuto, revisa la carpeta de spam.", idioma
    )}


def _crear_usuario(
    conexion: psycopg.Connection, datos: EstudianteNuevo | TutorNuevo, usuario: str, tipo: str
) -> int:
    # Primero el código: así solo el dueño del correo sabe si ya tiene cuenta. Si el apodo
    # está ocupado (409) el código no se gasta y se puede probar con otro.
    usar_codigo(conexion, datos.correo, "confirmar", datos.codigo)
    try:
        fila = conexion.execute(
            """INSERT INTO usuarios (usuario, correo, contrasena_hash, tipo)
               VALUES (%s, %s, %s, %s) RETURNING id""",
            (usuario, datos.correo, cifrar_contrasena(datos.contrasena), tipo),
        ).fetchone()
    except psycopg.errors.UniqueViolation:
        raise HTTPException(409, "Ese apodo o ese correo ya está registrado.")
    return fila["id"]


@rutas.post("/cuentas/estudiantes", status_code=201)
def registrar_estudiante(datos: EstudianteNuevo, conexion: Conexion) -> SesionIniciada:
    usuario_id = _crear_usuario(conexion, datos, datos.apodo, "estudiante")
    conexion.execute(
        "INSERT INTO estudiantes (usuario_id, grado) VALUES (%s, %s)", (usuario_id, datos.grado)
    )
    return SesionIniciada(token=crear_sesion(conexion, usuario_id), tipo="estudiante")


@rutas.post("/cuentas/tutores", status_code=201)
def registrar_tutor(datos: TutorNuevo, conexion: Conexion) -> SesionIniciada:
    usuario_id = _crear_usuario(conexion, datos, datos.correo, "tutor")
    conexion.execute(
        "INSERT INTO tutores (usuario_id, rol) VALUES (%s, %s)", (usuario_id, datos.rol)
    )
    return SesionIniciada(token=crear_sesion(conexion, usuario_id), tipo="tutor")


@rutas.post("/sesiones", status_code=201)
def iniciar_sesion(datos: DatosDeIngreso, conexion: Conexion) -> SesionIniciada:
    # FOR UPDATE: muchos intentos a la vez se cuentan de uno en uno.
    cuenta = conexion.execute(
        """SELECT id, contrasena_hash, tipo, fallos_seguidos,
                  ceil(extract(epoch FROM bloqueado_hasta - now()))::int AS segundos
             FROM usuarios
            WHERE lower(usuario) = lower(%(u)s) OR lower(correo) = lower(%(u)s)
              FOR UPDATE""",
        {"u": datos.usuario},
    ).fetchone()
    if cuenta and cuenta["segundos"] and cuenta["segundos"] > 0:
        raise HTTPException(
            429,
            "Demasiados intentos. Espera un momento y vuelve a probar.",
            headers={"Retry-After": str(cuenta["segundos"])},
        )
    hash_guardado = cuenta["contrasena_hash"] if cuenta else None
    if not contrasena_correcta(datos.contrasena, hash_guardado):
        if cuenta:
            _anotar_fallo(conexion, cuenta["id"], cuenta["fallos_seguidos"] + 1)
        # El mismo mensaje en los dos casos: no revela si la cuenta existe.
        raise HTTPException(401, "El usuario o la contraseña no coinciden.")
    conexion.execute(
        "UPDATE usuarios SET fallos_seguidos = 0, bloqueado_hasta = NULL WHERE id = %s",
        (cuenta["id"],),
    )
    return SesionIniciada(token=crear_sesion(conexion, cuenta["id"]), tipo=cuenta["tipo"])


def _anotar_fallo(conexion: psycopg.Connection, usuario_id: int, fallos: int) -> None:
    minutos = 0
    if fallos % FALLOS_PERMITIDOS == 0:
        vez = fallos // FALLOS_PERMITIDOS
        minutos = MINUTOS_DE_ESPERA[min(vez, len(MINUTOS_DE_ESPERA)) - 1]
    conexion.execute(
        """UPDATE usuarios SET fallos_seguidos = %s,
                  bloqueado_hasta = now() + make_interval(mins => %s) WHERE id = %s""",
        (fallos, minutos, usuario_id),
    )
    # Se guarda ya: el error 401 que viene después desharía los cambios.
    conexion.commit()


@rutas.delete("/sesiones/actual", status_code=204)
def salir(usuario: UsuarioActual, conexion: Conexion) -> None:
    cerrar_sesion(conexion, usuario["token"])


@rutas.get("/yo")
def ver_mi_cuenta(usuario: UsuarioActual, conexion: Conexion) -> dict:
    if usuario["tipo"] == "estudiante":
        consulta = """SELECT grado, companero, avatar, dracmas, racha, configuracion
                        FROM estudiantes WHERE usuario_id = %s"""
    else:
        consulta = "SELECT rol FROM tutores WHERE usuario_id = %s"
    detalle = conexion.execute(consulta, (usuario["id"],)).fetchone()
    return {
        "usuario": usuario["usuario"],
        # null = cuenta antigua sin correo: la app debe pedirlo (PUT /yo/correo).
        "correo": usuario["correo"],
        "tipo": usuario["tipo"],
        **detalle,
    }


@rutas.put("/yo/correo", status_code=204)
def cambiar_mi_correo(datos: CambioDeCorreo, usuario: UsuarioActual, conexion: Conexion) -> None:
    """Pide la contraseña: quien encuentre el celular abierto no puede quedarse la cuenta."""
    cuenta = conexion.execute(
        "SELECT contrasena_hash FROM usuarios WHERE id = %s", (usuario["id"],)
    ).fetchone()
    if not contrasena_correcta(datos.contrasena, cuenta["contrasena_hash"]):
        raise HTTPException(403, "La contraseña no es correcta.")
    usar_codigo(conexion, datos.correo, "confirmar", datos.codigo)
    try:
        # El tutor entra con su correo, así que cambia también su usuario.
        conexion.execute(
            """UPDATE usuarios SET correo = %(correo)s,
                      usuario = CASE WHEN tipo = 'tutor' THEN %(correo)s ELSE usuario END
                WHERE id = %(id)s""",
            {"correo": datos.correo, "id": usuario["id"]},
        )
    except psycopg.errors.UniqueViolation:
        raise HTTPException(409, "Ese correo ya está registrado.")
