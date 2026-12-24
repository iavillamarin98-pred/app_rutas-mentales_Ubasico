"""Códigos de 6 cifras que se envían al correo, para registrarse o recuperar la cuenta."""

import secrets
from typing import Annotated, Literal

import psycopg
from fastapi import HTTPException
from pydantic import Field

from app.seguridad import cifrar_contrasena, contrasena_correcta

MINUTOS_DE_VALIDEZ = 15
FALLOS_POR_CODIGO = 5
CODIGOS_POR_DIA = 5
SEGUNDOS_ENTRE_CODIGOS = 60

Uso = Literal["confirmar", "recuperar"]
CodigoEscrito = Annotated[str, Field(max_length=10)]


def crear_codigo(conexion: psycopg.Connection, correo: str, uso: Uso) -> str | None:
    """Devuelve el código que hay que enviar, o None si ya se pidieron demasiados."""
    correo = correo.lower()
    codigo = f"{secrets.randbelow(1_000_000):06d}"
    codigo_hash = cifrar_contrasena(codigo)
    # Dos pedidos a la vez para el mismo correo pasan de uno en uno.
    conexion.execute("SELECT pg_advisory_xact_lock(hashtextextended(%s, 0))", (correo,))
    # No se guardan correos de quien no terminó de registrarse.
    conexion.execute("DELETE FROM codigos_de_correo WHERE creado_en < now() - interval '1 day'")
    recientes = conexion.execute(
        """SELECT count(*) AS hoy,
                  coalesce(max(creado_en) > now() - make_interval(secs => %s), false) AS muy_seguido
             FROM codigos_de_correo WHERE correo = %s AND uso = %s""",
        (SEGUNDOS_ENTRE_CODIGOS, correo, uso),
    ).fetchone()
    if recientes["hoy"] >= CODIGOS_POR_DIA or recientes["muy_seguido"]:
        return None
    conexion.execute(
        """INSERT INTO codigos_de_correo (correo, uso, codigo_hash, vence_en)
           VALUES (%s, %s, %s, now() + make_interval(mins => %s))""",
        (correo, uso, codigo_hash, MINUTOS_DE_VALIDEZ),
    )
    return codigo


def usar_codigo(conexion: psycopg.Connection, correo: str, uso: Uso, codigo: str) -> None:
    """Gasta el código. Si no es correcto responde 400. Si después la ruta falla, no se gasta."""
    # Solo vale el último código pedido.
    pedido = conexion.execute(
        """SELECT id, codigo_hash, vence_en > now() AND fallos < %s AS vigente
             FROM codigos_de_correo WHERE correo = %s AND uso = %s
            ORDER BY id DESC LIMIT 1 FOR UPDATE""",
        (FALLOS_POR_CODIGO, correo.lower(), uso),
    ).fetchone()
    vigente = bool(pedido and pedido["vigente"])
    if not contrasena_correcta(codigo.strip(), pedido["codigo_hash"] if vigente else None):
        if vigente:
            conexion.execute(
                "UPDATE codigos_de_correo SET fallos = fallos + 1 WHERE id = %s", (pedido["id"],)
            )
            conexion.commit()  # el error que viene después desharía el conteo
        raise HTTPException(400, "El código no es correcto o ya venció. Pide uno nuevo.")
    # Vence en vez de borrarse, para que siga contando en el límite del día.
    conexion.execute("UPDATE codigos_de_correo SET vence_en = now() WHERE id = %s", (pedido["id"],))
