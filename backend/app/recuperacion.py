"""Rutas para recuperar la cuenta con un código enviado al correo."""

from typing import Annotated

from fastapi import APIRouter, BackgroundTasks, HTTPException
from pydantic import BaseModel, BeforeValidator, Field

from app.base_de_datos import Conexion
from app.codigos import MINUTOS_DE_VALIDEZ, CodigoEscrito, crear_codigo, usar_codigo
from app.correo import enviar
from app.cuentas import Contrasena, SesionIniciada, limpiar
from app.idiomas import Idioma, traducir
from app.seguridad import cifrar_contrasena, crear_sesion

rutas = APIRouter(tags=["recuperar la cuenta"])

CorreoEscrito = Annotated[str, BeforeValidator(limpiar), Field(max_length=254)]


class PedidoDeCodigo(BaseModel):
    correo: CorreoEscrito


class ContrasenaNueva(BaseModel):
    correo: CorreoEscrito
    codigo: CodigoEscrito
    contrasena_nueva: Contrasena


@rutas.post("/recuperacion", status_code=202)
def pedir_codigo(
    datos: PedidoDeCodigo, tareas: BackgroundTasks, conexion: Conexion, idioma: Idioma
) -> dict:
    # Se crea siempre, exista o no la cuenta, para tardar lo mismo.
    codigo = crear_codigo(conexion, datos.correo, "recuperar")
    cuenta = conexion.execute(
        "SELECT usuario, correo FROM usuarios WHERE lower(correo) = lower(%s)", (datos.correo,)
    ).fetchone()
    if cuenta and codigo:
        # Se envía después de responder: así la app no espera al servidor de correo.
        tareas.add_task(
            enviar,
            cuenta["correo"],
            traducir("Tu código para recuperar la cuenta", idioma),
            traducir(
                "Hola, {usuario}.\n\nTu código es: {codigo}\n\n"
                "Sirve durante {minutos} minutos. No lo compartas con nadie.\n"
                "Si no lo pediste, ignora este correo: tu contraseña no cambia.",
                idioma, usuario=cuenta["usuario"], codigo=codigo, minutos=MINUTOS_DE_VALIDEZ,
            ),
        )
    # La misma respuesta en todos los casos: no revela si el correo tiene cuenta.
    return {"mensaje": traducir(
        "Si ese correo tiene una cuenta, te enviamos un código. "
        "Si no llega en un minuto, revisa la carpeta de spam.", idioma
    )}


@rutas.post("/recuperacion/confirmar")
def cambiar_contrasena(datos: ContrasenaNueva, conexion: Conexion) -> SesionIniciada:
    usar_codigo(conexion, datos.correo, "recuperar", datos.codigo)
    cuenta = conexion.execute(
        """UPDATE usuarios SET contrasena_hash = %s, fallos_seguidos = 0, bloqueado_hasta = NULL
            WHERE lower(correo) = lower(%s) RETURNING id, tipo""",
        (cifrar_contrasena(datos.contrasena_nueva), datos.correo),
    ).fetchone()
    if cuenta is None:  # la cuenta cambió de correo después de pedir el código
        raise HTTPException(400, "El código no es correcto o ya venció. Pide uno nuevo.")
    # Se cierran las sesiones de quien pudiera estar dentro.
    conexion.execute("DELETE FROM sesiones WHERE usuario_id = %s", (cuenta["id"],))
    return SesionIniciada(token=crear_sesion(conexion, cuenta["id"]), tipo=cuenta["tipo"])
