"""Punto de entrada del backend de Aristóteles y el Mundo Algebraico."""

from fastapi import FastAPI, Response

from app.salud import revisar_base_de_datos, revisar_ollama

app = FastAPI(title="Aristóteles y el Mundo Algebraico")


@app.get("/salud")
def salud(respuesta: Response) -> dict:
    base_de_datos = revisar_base_de_datos()
    ollama = revisar_ollama()

    todo_bien = base_de_datos["funciona"] and ollama["funciona"]
    if not todo_bien:
        # 503 significa "servicio no disponible".
        respuesta.status_code = 503

    return {
        "estado": "ok" if todo_bien else "con_problemas",
        "base_de_datos": base_de_datos,
        "ollama": ollama,
    }
