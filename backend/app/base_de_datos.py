"""Conexión con PostgreSQL y creación de las tablas."""

import logging
from collections.abc import Iterator
from pathlib import Path
from typing import Annotated

import psycopg
from fastapi import Depends
from psycopg.rows import dict_row

from app.config import configuracion

registro = logging.getLogger("uvicorn.error")

CARPETA_MIGRACIONES = Path(__file__).parent / "migraciones"


def abrir_conexion() -> psycopg.Connection:
    # dict_row: cada fila llega como diccionario, por ejemplo fila["usuario"].
    return psycopg.connect(
        configuracion.database_url, connect_timeout=5, row_factory=dict_row
    )


def _conexion_por_peticion() -> Iterator[psycopg.Connection]:
    # Al salir del "with" se guardan los cambios. Si hubo un error, se deshacen todos.
    with abrir_conexion() as conexion:
        yield conexion


# Las rutas que necesitan la base de datos piden un parámetro de tipo Conexion.
# scope="function" guarda los cambios ANTES de responder: si guardar falla,
# la app recibe un error y no un falso "todo bien".
Conexion = Annotated[
    psycopg.Connection, Depends(_conexion_por_peticion, scope="function")
]


def aplicar_migraciones() -> None:
    """Ejecuta, en orden, los archivos .sql que todavía no se han aplicado."""
    with abrir_conexion() as conexion:
        conexion.execute(
            """CREATE TABLE IF NOT EXISTS migraciones (
                   archivo TEXT PRIMARY KEY,
                   aplicada_en TIMESTAMPTZ NOT NULL DEFAULT now()
               )"""
        )
        filas = conexion.execute("SELECT archivo FROM migraciones").fetchall()
        aplicadas = {fila["archivo"] for fila in filas}

        for ruta in sorted(CARPETA_MIGRACIONES.glob("*.sql")):
            if ruta.name in aplicadas:
                continue
            conexion.execute(ruta.read_text(encoding="utf-8"))
            conexion.execute(
                "INSERT INTO migraciones (archivo) VALUES (%s)", (ruta.name,)
            )
            registro.info("Migración aplicada: %s", ruta.name)
