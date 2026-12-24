"""Rutas para recuperar la cuenta con un código enviado al correo."""

import secrets
from typing import Annotated

from fastapi import APIRouter, BackgroundTasks, HTTPException
from pydantic import BaseModel, BeforeValidator, Field

from app.base_de_datos import Conexion
from app.correo import enviar
from app.cuentas import Contrasena, SesionIniciada, limpiar
from app.seguridad import cifrar_contrasena, contrasena_correcta, crear_sesion

rutas = APIRouter(tags=["recuperar la cuenta"])

MINUTOS_DE_VALIDEZ = 15
FALLOS_POR_CODIGO = 5
CODIGOS_POR_DIA = 5
SEGUNDOS_ENTRE_CODIGOS = 60

CorreoEscrito = Annotated[str, BeforeValidator(limpiar), Field(max_length=254)]


class PedidoDeCodigo(BaseModel):
    correo: CorreoEscrito


class ContrasenaNueva(BaseModel):
    correo: CorreoEscrito
    codigo: Annotated[str, BeforeValidator(limpiar), Field(max_length=10)]
    contrasena_nueva: Contrasena


@rutas.post("/recuperacion", status_code=202)
def pedir_codigo(datos: PedidoDeCodigo, tareas: BackgroundTasks, conexion: Conexion) -> dict:
    codigo = f"{secrets.randbelow(1_000_000):06d}"
    # Se calcula siempre, exista o no la cuenta, para tardar lo mismo.
    codigo_hash = cifrar_contrasena(codigo)
    cuenta = conexion.execute(
        "SELECT id, usuario, correo FROM usuarios WHERE lower(correo) = lower(%s) FOR UPDATE",
        (datos.correo,),
    ).fetchone()
    if cuenta:
        recientes = conexion.execute(
            """SELECT count(*) AS hoy,
                      coalesce(max(creado_en) > now() - make_interval(secs => %s), false) AS muy_seguido
                 FROM codigos_recuperacion
                WHERE usuario_id = %s AND creado_en > now() - interval '1 day'""",
            (SEGUNDOS_ENTRE_CODIGOS, cuenta["id"]),
        ).fetchone()
        if recientes["hoy"] < CODIGOS_POR_DIA and not recientes["muy_seguido"]:
            conexion.execute(
                """INSERT INTO codigos_recuperacion (usuario_id, codigo_hash, vence_en)
                   VALUES (%s, %s, now() + make_interval(mins => %s))""",
                (cuenta["id"], codigo_hash, MINUTOS_DE_VALIDEZ),
            )
            # Se envía después de responder: así la app no espera al servidor de correo.
            tareas.add_task(
                enviar,
                cuenta["correo"],
                "Tu código para recuperar la cuenta",
                f"Hola, {cuenta['usuario']}.\n\n"
                f"Tu código es: {codigo}\n\n"
                f"Sirve durante {MINUTOS_DE_VALIDEZ} minutos. No lo compartas con nadie.\n"
                "Si no lo pediste, ignora este correo: tu contraseña no cambia.",
            )
    # La misma respuesta en todos los casos: no revela si el correo tiene cuenta.
    return {
        "mensaje": "Si ese correo tiene una cuenta, te enviamos un código. "
        "Si no llega en un minuto, revisa la carpeta de spam."
    }


@rutas.post("/recuperacion/confirmar")
def cambiar_contrasena(datos: ContrasenaNueva, conexion: Conexion) -> SesionIniciada:
    # Solo vale el último código pedido.
    pedido = conexion.execute(
        """SELECT u.id, u.tipo, c.id AS codigo_id, c.codigo_hash,
                  c.vence_en > now() AND c.fallos < %s AS vigente
             FROM usuarios u JOIN codigos_recuperacion c ON c.usuario_id = u.id
            WHERE lower(u.correo) = lower(%s)
            ORDER BY c.id DESC LIMIT 1 FOR UPDATE""",
        (FALLOS_POR_CODIGO, datos.correo),
    ).fetchone()
    vigente = bool(pedido and pedido["vigente"])
    if not contrasena_correcta(datos.codigo, pedido["codigo_hash"] if vigente else None):
        if vigente:
            conexion.execute(
                "UPDATE codigos_recuperacion SET fallos = fallos + 1 WHERE id = %s",
                (pedido["codigo_id"],),
            )
            conexion.commit()  # el error que viene después desharía el conteo
        raise HTTPException(400, "El código no es correcto o ya venció. Pide uno nuevo.")

    conexion.execute(
        """UPDATE usuarios SET contrasena_hash = %s, fallos_seguidos = 0, bloqueado_hasta = NULL
            WHERE id = %s""",
        (cifrar_contrasena(datos.contrasena_nueva), pedido["id"]),
    )
    # El código se usa una vez, y se cierran las sesiones de quien pudiera estar dentro.
    # Los códigos vencen en vez de borrarse, para que sigan contando en el límite del día.
    conexion.execute(
        "UPDATE codigos_recuperacion SET vence_en = now() WHERE usuario_id = %s", (pedido["id"],)
    )
    conexion.execute("DELETE FROM sesiones WHERE usuario_id = %s", (pedido["id"],))
    return SesionIniciada(token=crear_sesion(conexion, pedido["id"]), tipo=pedido["tipo"])
