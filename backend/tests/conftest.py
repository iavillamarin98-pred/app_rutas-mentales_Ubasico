"""Prepara una base de datos aparte para las pruebas. pytest lee este archivo solo."""

import os

import psycopg
import pytest
from psycopg import sql
from psycopg.conninfo import conninfo_to_dict, make_conninfo

# Con otro nombre se pueden ejecutar varios grupos de pruebas a la vez.
BASE_DE_PRUEBAS = os.environ.get("BASE_DE_PRUEBAS", "aristoteles_pruebas")

# Esto va antes de importar "app": el backend lee DATABASE_URL al importarse.
_original = os.environ["DATABASE_URL"]
if conninfo_to_dict(_original).get("dbname") == BASE_DE_PRUEBAS:
    raise RuntimeError("DATABASE_URL ya apunta a la base de pruebas; revisa el .env")
os.environ["DATABASE_URL"] = make_conninfo(_original, dbname=BASE_DE_PRUEBAS)
# Las pruebas no llaman a la IA real: el generador no arranca.
os.environ["RESERVA_POR_PLANTILLA"] = "0"
# Tampoco envían correos de verdad, aunque el .env tenga la cuenta.
os.environ["SMTP_USUARIO"] = os.environ["SMTP_CLAVE"] = ""
os.environ["DOMINIOS_DE_CORREO"] = "gmail.com"

from fastapi.testclient import TestClient  # noqa: E402

from app import cuentas, recuperacion  # noqa: E402
from app.base_de_datos import abrir_conexion  # noqa: E402
from app.main import app  # noqa: E402


@pytest.fixture(scope="session")
def servidor():
    """Crea la base vacía una vez y arranca el backend, que crea las tablas."""
    nombre = sql.Identifier(BASE_DE_PRUEBAS)
    with psycopg.connect(_original, autocommit=True) as conexion:
        conexion.execute(sql.SQL("DROP DATABASE IF EXISTS {} WITH (FORCE)").format(nombre))
        conexion.execute(sql.SQL("CREATE DATABASE {}").format(nombre))
    with TestClient(app) as cliente:
        yield cliente


@pytest.fixture
def cliente(servidor):
    """Cada prueba empieza sin cuentas ni ejercicios."""
    with abrir_conexion() as conexion:
        # Se conservan las plantillas base y los cursos abiertos, que vienen de las migraciones.
        conexion.execute("DELETE FROM asignaciones")
        conexion.execute("DELETE FROM ejercicios")
        conexion.execute(
            """DELETE FROM plantillas
                WHERE curso_id IN (SELECT id FROM cursos WHERE tipo = 'privado')
                   OR historia_id IS NOT NULL"""
        )
        conexion.execute("DELETE FROM aventuras")
        conexion.execute("DELETE FROM historias")
        conexion.execute("DELETE FROM usuarios")
        conexion.execute("DELETE FROM codigos_de_correo")
    return servidor


@pytest.fixture
def bd(cliente):
    with abrir_conexion() as conexion:
        yield conexion


@pytest.fixture
def buzon(monkeypatch):
    """Guarda los correos en vez de enviarlos."""
    enviados = []
    for modulo in (cuentas, recuperacion):
        monkeypatch.setattr(
            modulo, "enviar", lambda destino, asunto, texto: enviados.append((destino, texto))
        )
    return enviados
