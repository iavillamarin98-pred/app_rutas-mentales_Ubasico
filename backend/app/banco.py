"""Banco de ejercicios: los prepara por adelantado, en segundo plano y de uno en uno.

Al ir de uno en uno, este archivo es también la cola de pedidos a la IA:
aunque entren 30 estudiantes a la vez, Ollama solo recibe un pedido.
"""

import logging
import threading
import time

import httpx
import psycopg
from psycopg.types.json import Jsonb

from app import aventura, escritor, ia
from app.base_de_datos import abrir_conexion
from app.config import configuracion
from app.islas import nombre_del_grado

registro = logging.getLogger("uvicorn.error")

# Para agregar un tema: sus moldes en temas_por_formas.py, una línea en MODULOS de
# aventura.py, otra en islas.py y una migración con sus plantillas.
TEMAS = aventura.MODULOS

SEGUNDOS_TRAS_UN_ERROR = 30
SEGUNDOS_SI_SE_AGOTA = 3600
SEGUNDOS_SIN_TRABAJO = 60


INSTRUCCIONES = """Eres Aristóteles, un profesor amable de matemáticas de {grado} en Ecuador.
Redactas ejercicios para estudiantes con discapacidad intelectual leve.
Reglas:
- Escribe en español, con frases cortas y palabras fáciles.
- "enunciado": la pregunta completa para el estudiante, entre signos ¿ y ?. Usa cifras, no palabras, para los números.
- Usa solo los números que te damos.
- Si hay dinero, usa dólares.
- """


def generar_uno(plantilla: dict, nivel: int | None = None) -> str:
    """Intenta agregar un ejercicio, de un nivel concreto si se pide. Devuelve 'guardado', 'rechazado' o 'agotada'."""
    tema = TEMAS[plantilla["tema"]]
    parametros = plantilla["parametros"]

    with abrir_conexion() as conexion:
        filas = conexion.execute(
            "SELECT expresion FROM ejercicios WHERE plantilla_id = %s", (plantilla["id"],)
        ).fetchall()
    usadas = {fila["expresion"] for fila in filas}
    libres = [
        e for e in tema.expresiones_posibles(parametros)
        if e not in usadas and nivel in (None, tema.nivel(e, parametros))
    ]
    if not libres:
        return "agotada"
    expresion = tema.elegir(libres)

    # La conexión ya está cerrada: no la ocupamos mientras la IA piensa.
    campos = {"enunciado": {"type": "string"}}
    if tema.RESPUESTA_DE_LA_IA:
        campos["respuesta"] = tema.RESPUESTA_DE_LA_IA
    esquema = {"type": "object", "properties": campos, "required": list(campos)}
    try:
        propuesta = ia.pedir_json(
            INSTRUCCIONES.format(grado=nombre_del_grado(plantilla["tema"])) + tema.REGLA_DE_RESPUESTA,
            f"{plantilla['instrucciones']}\n{tema.mensaje(expresion, parametros)}",
            esquema,
        )
        respuesta, errores = tema.verificar(propuesta, expresion, parametros)
    except (ValueError, KeyError, TypeError, AttributeError) as error:
        errores = [f"respuesta inservible: {error}"]
    if errores:
        registro.info("Ejercicio descartado (%s): %s", expresion, "; ".join(errores))
        return "rechazado"

    with abrir_conexion() as conexion:
        conexion.execute(
            """INSERT INTO ejercicios (plantilla_id, expresion, enunciado, opciones,
                                       respuesta, explicacion, modelo, estado, nivel)
               VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)
               ON CONFLICT (plantilla_id, expresion) DO NOTHING""",
            (
                plantilla["id"],
                expresion,
                propuesta["enunciado"].strip(),
                Jsonb(tema.crear_opciones(expresion, respuesta)),
                respuesta,
                f"{plantilla['explicacion']} {tema.resolver(expresion)}",
                configuracion.ollama_modelo,
                "por_revisar" if plantilla["requiere_revision"] else "disponible",
                tema.nivel(expresion, parametros),
            ),
        )
    return "guardado"


def plantillas_con_reserva() -> list[dict]:
    """Plantillas activas y cuántos ejercicios que nadie ha visto le quedan a cada una."""
    with abrir_conexion() as conexion:
        return conexion.execute(
            """
            SELECT p.*,
                   (SELECT count(*) FROM ejercicios e
                     WHERE e.plantilla_id = p.id AND e.estado <> 'descartado'
                       AND NOT EXISTS (SELECT 1 FROM asignaciones a WHERE a.ejercicio_id = e.id)
                   ) AS reserva
              FROM plantillas p
             WHERE p.estado = 'activa' AND p.historia_id IS NULL
             ORDER BY reserva, p.id
            """
        ).fetchall()


class Generador(threading.Thread):
    """Hilo que mantiene el banco lleno mientras el backend está encendido."""

    def __init__(self) -> None:
        super().__init__(name="generador", daemon=True)
        self._despertar = threading.Event()
        self._terminar = False
        # Parejas (plantilla, nivel). Nivel None = cualquiera.
        self._urgentes: set[tuple[int, int | None]] = set()
        # Hasta cuándo descansa cada plantilla, por su id.
        self._en_pausa: dict[int, float] = {}

    def pedir_mas(self, plantilla_ids: list[int], nivel: int | None = None) -> None:
        """Lo llama la ruta de ejercicios cuando a alguien no le queda ninguno."""
        self._urgentes.update((plantilla_id, nivel) for plantilla_id in plantilla_ids)
        self._despertar.set()

    def despertar(self) -> None:
        self._despertar.set()

    def detener(self) -> None:
        self._terminar = True
        self._despertar.set()

    def run(self) -> None:
        while not self._terminar:
            self._despertar.clear()
            try:
                espera = self._un_paso()
            except (httpx.HTTPError, psycopg.Error) as error:
                registro.warning("El generador no pudo trabajar: %s", error)
                espera = SEGUNDOS_TRAS_UN_ERROR
            except Exception:  # un fallo nuestro no debe apagar el hilo para siempre
                registro.exception("Error inesperado en el generador")
                espera = SEGUNDOS_TRAS_UN_ERROR
            if espera:
                self._despertar.wait(espera)

    def _un_paso(self) -> int:
        """Escribe una escena o un ejercicio. Devuelve cuántos segundos descansar."""
        # Las historias van primero: hay un estudiante esperando.
        if escritor.escribir_siguiente():
            return 0
        ahora = time.monotonic()
        listas = [
            p for p in plantillas_con_reserva()
            if p["tema"] in TEMAS and self._en_pausa.get(p["id"], 0) <= ahora
        ]
        urgentes = self._urgentes.copy()  # otra petición puede agregar mientras tanto
        faltan = [
            (p, nivel) for p in listas for (id_pedido, nivel) in urgentes if id_pedido == p["id"]
        ] or [
            (p, None) for p in listas if p["reserva"] < configuracion.reserva_por_plantilla
        ]
        if not faltan:
            return SEGUNDOS_TRAS_UN_ERROR if self._en_pausa else SEGUNDOS_SIN_TRABAJO

        plantilla, nivel = faltan[0]
        resultado = generar_uno(plantilla, nivel)
        self._urgentes.discard((plantilla["id"], nivel))
        if resultado == "agotada" and nivel is None:
            registro.warning("La plantilla %s ya usó todos sus números.", plantilla["nombre"])
            self._en_pausa[plantilla["id"]] = ahora + SEGUNDOS_SI_SE_AGOTA
        elif resultado == "rechazado":
            self._en_pausa[plantilla["id"]] = time.monotonic() + SEGUNDOS_TRAS_UN_ERROR
        else:
            self._en_pausa.pop(plantilla["id"], None)
        return 0


generador = Generador()
