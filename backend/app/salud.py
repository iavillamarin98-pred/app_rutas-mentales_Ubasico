"""Comprueba si la base de datos y Ollama responden."""

import logging

import httpx
import psycopg

from app.config import configuracion

registro = logging.getLogger("uvicorn.error")

SEGUNDOS_DE_ESPERA = 5


def revisar_base_de_datos() -> dict:
    try:
        with psycopg.connect(
            configuracion.database_url, connect_timeout=SEGUNDOS_DE_ESPERA
        ) as conexion:
            conexion.execute("SELECT 1")
        return {"funciona": True}
    except psycopg.Error as error:
        # El detalle queda en los registros del servidor, no en la respuesta.
        registro.warning("La base de datos no responde: %s", error)
        return {"funciona": False, "detalle": "No se pudo conectar a PostgreSQL."}


def revisar_ollama() -> dict:
    modelo = configuracion.ollama_modelo
    try:
        # /api/tags devuelve la lista de modelos descargados.
        respuesta = httpx.get(
            f"{configuracion.ollama_url.rstrip('/')}/api/tags",
            timeout=SEGUNDOS_DE_ESPERA,
        )
        respuesta.raise_for_status()
        descargados = [m["name"] for m in respuesta.json()["models"]]
    except (httpx.HTTPError, httpx.InvalidURL, ValueError, KeyError) as error:
        registro.warning("Ollama no responde: %s", error)
        return {"funciona": False, "detalle": "No se pudo conectar a Ollama."}

    # Ollama agrega ":latest" cuando el nombre no lleva etiqueta (phi4 -> phi4:latest).
    nombre_completo = modelo if ":" in modelo else f"{modelo}:latest"
    return {
        "funciona": True,
        "modelo": modelo,
        "modelo_descargado": nombre_completo in descargados,
    }
