"""Lee la configuración que llega desde el archivo .env."""

from pydantic_settings import BaseSettings


class Configuracion(BaseSettings):
    # Cada nombre se llena con la variable de entorno del mismo nombre en mayúsculas.
    # Si falta alguna, el backend no arranca y dice cuál es.
    database_url: str
    ollama_url: str
    ollama_modelo: str
    # Cuántos ejercicios sin usar se mantienen listos por plantilla. 0 = no generar.
    reserva_por_plantilla: int = 10


configuracion = Configuracion()
