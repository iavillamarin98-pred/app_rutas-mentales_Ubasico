"""Punto de entrada del backend de Aristóteles y el Mundo Algebraico."""

from contextlib import asynccontextmanager

from fastapi import FastAPI, HTTPException, Request, Response
from fastapi.exception_handlers import http_exception_handler

from app import asistente, chat, cuentas, cursos, ejercicios, historias, perfil, recuperacion, reportes
from app import islas_del_curso, juegos, respuestas, retos, tienda
from app.banco import generador
from app.base_de_datos import aplicar_migraciones
from app.config import configuracion
from app.idiomas import elegir_idioma, traducir
from app.salud import revisar_base_de_datos, revisar_ollama


@asynccontextmanager
async def al_arrancar(app: FastAPI):
    # Lo que va antes del "yield" se ejecuta una vez, antes de atender a nadie.
    aplicar_migraciones()
    if configuracion.reserva_por_plantilla > 0:
        generador.start()
    yield
    # Lo que va después se ejecuta al apagar.
    generador.detener()


app = FastAPI(title="Aristóteles y el Mundo Algebraico", lifespan=al_arrancar)


@app.exception_handler(HTTPException)
async def error_en_su_idioma(peticion: Request, error: HTTPException) -> Response:
    """Las rutas escriben sus errores en español; aquí se traducen todos."""
    if isinstance(error.detail, str):
        idioma = elegir_idioma(peticion.headers.get("accept-language"))
        error.detail = traducir(error.detail, idioma)
    return await http_exception_handler(peticion, error)


app.include_router(cuentas.rutas)
app.include_router(recuperacion.rutas)
app.include_router(perfil.rutas)
app.include_router(cursos.rutas)
app.include_router(islas_del_curso.rutas)
app.include_router(ejercicios.rutas)
app.include_router(historias.rutas)
app.include_router(respuestas.rutas)
app.include_router(retos.rutas)
app.include_router(juegos.rutas)
app.include_router(tienda.rutas)
app.include_router(reportes.rutas)
app.include_router(chat.rutas)
app.include_router(asistente.rutas)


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
