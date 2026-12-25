"""Chat del tutor por curso: pide ejercicios en lenguaje normal y aprueba la propuesta.

La IA solo interpreta el pedido: elige tipos de ejercicio de una lista y el número máximo.
Las plantillas, los ejemplos y el texto de respuesta los arma Python, así que son correctos.
"""

import random
from typing import Annotated

import httpx
import psycopg
from fastapi import APIRouter, HTTPException
from psycopg.types.json import Jsonb
from pydantic import BaseModel, StringConstraints

from app import ia
from app.banco import TEMAS, generador
from app.base_de_datos import Conexion
from app.cursos import exigir_curso_propio
from app.idiomas import Idioma
from app.islas import isla_a_la_vista, nombre_del_tema
from app.seguridad import TutorActual
from app.verificador import numeros

rutas = APIRouter(tags=["chat del tutor"])

# Los tipos que existen: el nombre de cada plantilla base y cómo se le explica a la IA.
CATALOGO = {
    "suma": "sumas de números enteros con negativos, como -5 + 3",
    "resta": "restas de números enteros con negativos, como 4 - (-9)",
    "multiplicacion": "multiplicaciones de números enteros con negativos, como 7 × (-4)",
    "division": "divisiones exactas de números enteros con negativos, como -28 ÷ 4",
    "problema": "historias o problemas de la vida diaria que se resuelven con una suma de enteros",
    "frase de un paso": "tema Lenguaje algebraico: pasar a símbolos una frase con una operación, como «un número más 5»",
    "frase de dos pasos": "tema Lenguaje algebraico: pasar a símbolos una frase con dos operaciones, como «al doble de un número se le suma 5»",
    "juntar x": "tema Términos semejantes: simplificar, como 3x + 5x",
    "juntar x con un número": "tema Términos semejantes: simplificar con un número aparte, como 3x + 4 + 2x",
    "valor en un paso": "tema Valores: calcular una expresión de una operación cuando se conoce x, como x + 7 con x = 3",
    "valor en dos pasos": "tema Valores: calcular una expresión de dos operaciones cuando se conoce x, como 2x + 5 con x = 3",
    "ecuación de un paso": "tema Balanza: ecuaciones con una incógnita y una operación, como x + 5 = 12",
    "ecuación de dos pasos": "tema Balanza: ecuaciones con una incógnita y dos operaciones, como 2x + 5 = 11",
    "ecuación con términos semejantes": "tema Balanza: ecuaciones donde primero se juntan las x, como 2x + 3x = 15",
    "sumar polinomios": "tema Polinomios: como (3x² + 2x) + (x² + 5x)",
    "restar polinomios": "tema Polinomios: como (5x² + 4x) - (2x² + x)",
    "monomio por polinomio": "tema Polinomios: multiplicar, como 3x(2x + 5)",
    "cuadrado de una suma": "tema Productos notables: como (x + 3)²",
    "cuadrado de una resta": "tema Productos notables: como (x - 3)²",
    "suma por diferencia": "tema Productos notables: como (x + 3)(x - 3)",
    "factor común": "tema Factorización: como 3x + 6",
    "diferencia de cuadrados": "tema Factorización: como x² - 9",
    "trinomio": "tema Factorización: como x² + 5x + 6",
    "sistema con suma y resta": "tema Sistemas de ecuaciones: como x + y = 8, x - y = 2",
    "sistema con una letra despejada": "tema Sistemas de ecuaciones, por sustitución: como y = 2x, x + y = 9",
    "sistema por reducción": "tema Sistemas de ecuaciones, por reducción: como 3x + y = 11, x + y = 5",
    "cuadrática sencilla": "tema Ecuaciones cuadráticas: como x² = 25",
    "cuadrática con factor común": "tema Ecuaciones cuadráticas: como x² + 5x = 0",
    "cuadrática completa": "tema Ecuaciones cuadráticas: como x² - 5x + 6 = 0",
    "valor de una función": "tema Funciones: calcular f(4) si f(x) = 2x + 3",
    "cero de una función": "tema Funciones: dónde f(x) = 0, si f(x) = 3x - 12",
    "pendiente de una recta": "tema Funciones: pendiente con dos puntos, como (1, 3) y (4, 9)",
    "inecuación de un paso": "tema Inecuaciones: como x + 3 > 8",
    "inecuación de dos pasos": "tema Inecuaciones: como 2x + 3 > 11",
    "inecuación que cambia de signo": "tema Inecuaciones: con x negativa, como -2x > 6",
    "exponencial sencilla": "tema Exponenciales: como 2^x = 8",
    "exponencial con dos pasos": "tema Exponenciales: como 2^(x + 1) = 16",
    "función exponencial": "tema Exponenciales: calcular f(3) si f(x) = 5 × 2^x",
    "valor de un logaritmo": "tema Logaritmos: como log₂(8)",
    "logaritmo con x": "tema Logaritmos: como log₂(x) = 5",
    "sumar y restar logaritmos": "tema Logaritmos: como log₂(8) + log₂(4)",
    "sumar y restar matrices": "tema Matrices: de 2 por 2",
    "número por matriz": "tema Matrices: multiplicar una matriz de 2 por 2 por un número",
    "multiplicar matrices": "tema Matrices: multiplicar dos matrices de 2 por 2",
    "determinante": "tema Matrices: determinante de una matriz de 2 por 2",
    "repaso de factorización": "tema Repaso general: factorizar, como x² + 5x + 6",
    "repaso de sistemas": "tema Repaso general: sistemas de dos ecuaciones",
    "repaso de cuadráticas": "tema Repaso general: ecuaciones como x² - 5x + 6 = 0",
    "repaso de funciones": "tema Repaso general: pendiente de una recta",
    "repaso de inecuaciones": "tema Repaso general: como 2x + 3 > 11",
    "repaso de exponenciales": "tema Repaso general: como 2^(x + 1) = 16",
    "repaso de logaritmos": "tema Repaso general: como log₂(8) + log₂(4)",
    "repaso de matrices": "tema Repaso general: determinantes",
}

MINIMO, MAXIMO = 5, 50
# Con números más grandes habría demasiadas combinaciones o cuentas muy largas.
MAXIMO_POR_TIPO = {
    "juntar x con un número": 30, "sumar polinomios": 10, "restar polinomios": 10,
    "monomio por polinomio": 12, "factor común": 12, "diferencia de cuadrados": 20, "trinomio": 15,
    "cuadrado de una suma": 20, "cuadrado de una resta": 20, "suma por diferencia": 20,
    "sistema con suma y resta": 20, "sistema con una letra despejada": 20,
    "sistema por reducción": 12, "cuadrática sencilla": 20, "cuadrática con factor común": 20,
    "cuadrática completa": 12, "valor de una función": 15, "cero de una función": 20,
    "pendiente de una recta": 12, "inecuación de un paso": 20, "inecuación de dos pasos": 12,
    "inecuación que cambia de signo": 15, "repaso de factorización": 15, "repaso de sistemas": 12,
    "repaso de cuadráticas": 12, "repaso de funciones": 12, "repaso de inecuaciones": 12,
    # En estos el máximo es el exponente, y los resultados no pasan de 1000.
    "exponencial sencilla": 9, "exponencial con dos pasos": 9, "función exponencial": 9,
    "valor de un logaritmo": 9, "logaritmo con x": 9, "sumar y restar logaritmos": 9,
    "repaso de exponenciales": 9, "repaso de logaritmos": 9,
    "multiplicar matrices": 9, "sumar y restar matrices": 20, "número por matriz": 12,
    "determinante": 12, "repaso de matrices": 12,
}
MENSAJES_DE_CONTEXTO = 6
EJEMPLOS = 3

INSTRUCCIONES = f"""Ayudas a un tutor a elegir ejercicios de álgebra para su curso, de 8.º EGB a 3.º de bachillerato.
Lee la conversación y convierte el ÚLTIMO mensaje del tutor en una lista de ejercicios.
Tipos que existen:
{chr(10).join(f'- "{nombre}": {que_es}' for nombre, que_es in CATALOGO.items())}

Reglas:
- "ejercicios": solo los tipos que el tutor pide. Cada tipo aparece una sola vez. Si pide un tema, incluye
  todos los tipos de ese tema. Lista vacía si nada encaja o si no pide ejercicios.
- "maximo": el número más grande que pide el tutor. 0 si no lo dice.
- "contexto": solo para "problema", de qué tratan las historias, en pocas palabras. Vacío si no lo dice.
- "no_disponible": la parte del pedido que ningún tipo de la lista cubre, en pocas palabras.
  Por ejemplo: fracciones, geometría, derivadas. Vacío si todo se puede."""

ESQUEMA = {
    "type": "object",
    "properties": {
        "ejercicios": {
            "type": "array",
            "maxItems": 4,
            "items": {
                "type": "object",
                "properties": {
                    "tipo": {"type": "string", "enum": list(CATALOGO)},
                    "maximo": {"type": "integer"},
                    "contexto": {"type": "string"},
                },
                "required": ["tipo", "maximo", "contexto"],
            },
        },
        "no_disponible": {"type": "string"},
    },
    "required": ["ejercicios", "no_disponible"],
}


class MensajeNuevo(BaseModel):
    mensaje: Annotated[
        str, StringConstraints(strip_whitespace=True, min_length=1, max_length=500)
    ]


class Revision(BaseModel):
    aprobado: bool


# ---------- Conversación ----------


@rutas.post("/cursos/{curso_id}/chat", status_code=201)
def escribir_en_el_chat(
    curso_id: int, datos: MensajeNuevo, tutor: TutorActual, conexion: Conexion, idioma: Idioma
) -> dict:
    exigir_curso_propio(conexion, curso_id, tutor)
    # Los últimos mensajes de ESTE curso, para entender "ahora más fáciles".
    anteriores = conexion.execute(
        """SELECT autor, texto FROM mensajes_chat
            WHERE curso_id = %s ORDER BY id DESC LIMIT %s""",
        (curso_id, MENSAJES_DE_CONTEXTO),
    ).fetchall()
    conversacion = "\n".join(f"{m['autor']}: {m['texto']}" for m in reversed(anteriores))

    try:
        conversacion = f"{conversacion}\ntutor: {datos.mensaje}".strip()
        pedido = ia.pedir_json(INSTRUCCIONES, conversacion, ESQUEMA)
        elegidos = _limpiar_pedido(pedido["ejercicios"], numeros(conversacion))
        no_disponible = pedido["no_disponible"].strip()[:100]
    except (httpx.HTTPError, ValueError, KeyError, TypeError, AttributeError):
        raise HTTPException(503, "La IA no pudo responder. Prueba otra vez en un momento.")

    propuestas = [_crear_propuesta(conexion, curso_id, *elegido, idioma) for elegido in elegidos]
    texto = _redactar(propuestas, no_disponible)
    # Los dos mensajes se guardan juntos: si la IA falla, no queda ninguno a medias.
    for autor, mensaje in (("tutor", datos.mensaje), ("aristoteles", texto)):
        conexion.execute(
            "INSERT INTO mensajes_chat (curso_id, autor, texto) VALUES (%s, %s, %s)",
            (curso_id, autor, mensaje),
        )
    return {"mensaje": texto, "propuestas": propuestas}


@rutas.get("/cursos/{curso_id}/chat")
def ver_chat(curso_id: int, tutor: TutorActual, conexion: Conexion) -> list[dict]:
    exigir_curso_propio(conexion, curso_id, tutor)
    return conexion.execute(
        "SELECT autor, texto, creado_en FROM mensajes_chat WHERE curso_id = %s ORDER BY id",
        (curso_id,),
    ).fetchall()


def _limpiar_pedido(
    ejercicios: list[dict], mencionados: set[int]
) -> list[tuple[str, int | None, str]]:
    """No confía en la IA: quita repetidos y ajusta el máximo a lo permitido."""
    elegidos = {}
    for ejercicio in ejercicios[:4]:
        tipo, maximo = ejercicio["tipo"], int(ejercicio["maximo"])
        if tipo not in CATALOGO:
            continue
        if maximo not in mencionados:
            maximo = 0  # la IA a veces inventa un número que nadie pidió
        if maximo > 0:
            maximo = min(max(maximo, MINIMO), MAXIMO_POR_TIPO.get(tipo, MAXIMO))
        contexto = " ".join(ejercicio["contexto"].split())[:80] if tipo == "problema" else ""
        elegidos[tipo] = (tipo, maximo if maximo > 0 else None, contexto)
    return list(elegidos.values())


def _crear_propuesta(
    conexion: psycopg.Connection, curso_id: int, tipo: str, maximo: int | None, contexto: str,
    idioma: str,
) -> dict:
    """Copia la plantilla base de ese tipo para el curso, con los cambios del tutor."""
    cambios = {"maximo": maximo} if maximo else {}
    plantilla = conexion.execute(
        """INSERT INTO plantillas (curso_id, tema, nombre, parametros, instrucciones, pistas,
                                   explicacion, requiere_revision, provisional, estado)
           SELECT %s, tema, nombre, parametros || %s, instrucciones || %s, pistas,
                  explicacion, requiere_revision, false, 'propuesta'
             FROM plantillas WHERE curso_id IS NULL AND nombre = %s
        RETURNING id, tema, nombre, parametros""",
        (
            curso_id,
            Jsonb(cambios),
            f" La historia trata de: {contexto}." if contexto else "",
            tipo,
        ),
    ).fetchone()
    return _describir(plantilla, idioma)


def _describir(plantilla: dict, idioma: str) -> dict:
    tema, parametros = TEMAS[plantilla["tema"]], plantilla["parametros"]
    posibles = tema.expresiones_posibles(parametros)
    return {
        "id": plantilla["id"],
        "tema": plantilla["tema"],
        "nombre_del_tema": nombre_del_tema(plantilla["tema"], idioma),
        "tipo": plantilla["nombre"],
        "maximo": parametros["maximo"],
        # Como nadie del curso repite, esto dice para cuánto alcanza.
        "ejercicios_posibles": len(posibles),
        "ejemplos": [tema.resolver(e) for e in random.sample(posibles, EJEMPLOS)],
    }


def _redactar(propuestas: list[dict], no_disponible: str) -> str:
    partes = []
    if propuestas:
        lista = "; ".join(f"{p['tipo']}, con números hasta {p['maximo']}" for p in propuestas)
        partes.append(f"Preparé esto: {lista}. Mira los ejemplos y aprueba lo que te sirva.")
    if no_disponible:
        partes.append(f"Todavía no puedo crear: {no_disponible}.")
    if not propuestas:
        partes.append(
            "Puedo crear operaciones con enteros, historias, frases en lenguaje algebraico, "
            "términos semejantes, valores de x, ecuaciones con una incógnita, polinomios, "
            "productos notables, factorización, sistemas, ecuaciones cuadráticas, "
            "funciones, inecuaciones, exponenciales, logaritmos y matrices. ¿Qué necesitas?"
        )
    return " ".join(partes)


# ---------- Plantillas del curso ----------


@rutas.get("/cursos/{curso_id}/plantillas")
def ver_plantillas(
    curso_id: int, tutor: TutorActual, conexion: Conexion, idioma: Idioma
) -> list[dict]:
    """Las activas y las que esperan aprobación."""
    exigir_curso_propio(conexion, curso_id, tutor)
    filas = conexion.execute(
        """SELECT id, tema, nombre, parametros, estado FROM plantillas
            WHERE curso_id = %s AND estado <> 'retirada' ORDER BY id""",
        (curso_id,),
    ).fetchall()
    return [_describir(fila, idioma) | {"estado": fila["estado"]} for fila in filas]


@rutas.post("/cursos/{curso_id}/plantillas/{plantilla_id}/aprobacion")
def aprobar_plantilla(
    curso_id: int, plantilla_id: int, tutor: TutorActual, conexion: Conexion
) -> dict:
    """Desde ahora, los estudiantes del curso reciben ejercicios de esta plantilla en su tema.

    Aprobar no abre islas: "isla_a_la_vista" dice si ya pueden practicar ese tema.
    """
    _cambiar_estado(conexion, curso_id, plantilla_id, tutor, "propuesta", "activa")
    conexion.commit()  # para que el generador ya la encuentre activa
    generador.pedir_mas([plantilla_id])
    tema = conexion.execute(
        "SELECT tema FROM plantillas WHERE id = %s", (plantilla_id,)
    ).fetchone()["tema"]
    return {"isla_a_la_vista": isla_a_la_vista(conexion, curso_id, tema)}


@rutas.delete("/cursos/{curso_id}/plantillas/{plantilla_id}", status_code=204)
def retirar_plantilla(
    curso_id: int, plantilla_id: int, tutor: TutorActual, conexion: Conexion
) -> None:
    """Rechaza una propuesta o deja de usar una activa. Lo ya respondido se conserva."""
    _cambiar_estado(conexion, curso_id, plantilla_id, tutor, None, "retirada")


def _cambiar_estado(
    conexion: psycopg.Connection,
    curso_id: int,
    plantilla_id: int,
    tutor: dict,
    desde: str | None,
    hasta: str,
) -> None:
    exigir_curso_propio(conexion, curso_id, tutor)
    cambiadas = conexion.execute(
        """UPDATE plantillas SET estado = %(hasta)s
            WHERE id = %(id)s AND curso_id = %(curso)s
              AND estado <> 'retirada' AND estado = coalesce(%(desde)s, estado)""",
        {"hasta": hasta, "id": plantilla_id, "curso": curso_id, "desde": desde},
    ).rowcount
    if cambiadas == 0:
        raise HTTPException(404, "No encontramos esa propuesta en este curso.")


# ---------- Historias por revisar ----------


@rutas.get("/cursos/{curso_id}/por-revisar")
def ver_por_revisar(curso_id: int, tutor: TutorActual, conexion: Conexion) -> list[dict]:
    """SymPy ya comprobó el cálculo. Falta que una persona lea si la historia tiene sentido."""
    exigir_curso_propio(conexion, curso_id, tutor)
    return conexion.execute(
        """SELECT e.id, e.enunciado, e.expresion, e.respuesta, e.opciones
             FROM ejercicios e JOIN plantillas p ON p.id = e.plantilla_id
            WHERE p.curso_id = %s AND p.estado = 'activa' AND e.estado = 'por_revisar'
            ORDER BY e.id""",
        (curso_id,),
    ).fetchall()


@rutas.post("/cursos/{curso_id}/ejercicios/{ejercicio_id}/revision", status_code=204)
def revisar_ejercicio(
    curso_id: int, ejercicio_id: int, datos: Revision, tutor: TutorActual, conexion: Conexion
) -> None:
    exigir_curso_propio(conexion, curso_id, tutor)
    cambiados = conexion.execute(
        """UPDATE ejercicios e SET estado = %s
             FROM plantillas p
            WHERE p.id = e.plantilla_id AND p.curso_id = %s
              AND e.id = %s AND e.estado = 'por_revisar'""",
        ("disponible" if datos.aprobado else "descartado", curso_id, ejercicio_id),
    ).rowcount
    if cambiados == 0:
        raise HTTPException(404, "No encontramos ese ejercicio por revisar.")
