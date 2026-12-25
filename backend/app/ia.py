"""El único archivo que habla con Ollama para generar texto."""

import json
import threading

import httpx

from app.config import configuracion


# Ollama atiende un pedido a la vez: el chat y el generador hacen fila aquí.
_turno = threading.Lock()


def pedir_json(
    instrucciones: str, mensaje: str | list[dict], esquema: dict, temperatura: float = 0.8
) -> dict:
    """Devuelve la respuesta de la IA con la forma de "esquema".

    "mensaje" es un texto o una conversación: [{"role": "user", "content": "..."}, ...].
    Lanza httpx.HTTPError si Ollama falla y ValueError si la respuesta no es JSON.
    """
    conversacion = [{"role": "user", "content": mensaje}] if isinstance(mensaje, str) else mensaje
    with _turno:
        respuesta = httpx.post(
            f"{configuracion.ollama_url.rstrip('/')}/api/chat",
            json={
                "model": configuracion.ollama_modelo,
                "stream": False,
                "think": False,
                "format": esquema,
                "options": {"temperature": temperatura, "num_ctx": 2048, "num_predict": 400},
                "messages": [{"role": "system", "content": instrucciones}, *conversacion],
            },
            # Sin gráfica puede tardar bastante, sobre todo al cargar el modelo.
            timeout=300,
        )
    respuesta.raise_for_status()
    return json.loads(respuesta.json()["message"]["content"])
