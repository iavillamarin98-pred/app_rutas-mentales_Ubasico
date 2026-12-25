"""El texto de un ejercicio en el idioma del estudiante.

En español se usa el que escribió la IA. En inglés y portugués, la pregunta es fija y la
expresión es la misma que comprobó SymPy: así no se traduce nada que pueda salir mal.
"""

from app import enteros
from app.aventura import MODULOS
from app.formas import para_mostrar
from app.idiomas import traducir
from app.lenguaje_algebraico import frase

PREGUNTAS = {
    "enteros": ("What is {e}?", "Quanto é {e}?"),
    "lenguaje_algebraico": (
        "Which expression means “{e}”?", "Qual expressão corresponde a “{e}”?"),
    "terminos_semejantes": ("How do you simplify {e}?", "Como se simplifica {e}?"),
    "valores": ("If x = {x}, what is {e}?", "Se x = {x}, quanto é {e}?"),
    "balanza": ("What is the value of x in {e}?", "Qual é o valor de x em {e}?"),
    "polinomios": ("How do you simplify {e}?", "Como se simplifica {e}?"),
    "productos_notables": ("How do you expand {e}?", "Como se desenvolve {e}?"),
    "sistemas": ("What are the values of x and y if {e}?", "Quanto valem x e y se {e}?"),
    "cuadraticas": ("Which values of x satisfy {e}?", "Que valores de x cumprem {e}?"),
    "factorizacion": ("How do you factor {e}?", "Como se fatora {e}?"),
}


def _expresion_visible(tema: str, expresion: str, idioma: str) -> str:
    if tema == "enteros":
        return enteros.para_mostrar(expresion)
    if tema == "lenguaje_algebraico":
        return frase(expresion, idioma)
    if tema in ("terminos_semejantes", "valores", "balanza"):
        return para_mostrar(expresion.split(" ; ")[0])
    return MODULOS[tema].ver_expresion(expresion)


def enunciado(ejercicio: dict, idioma: str) -> str:
    """Necesita tema, parametros, expresion y enunciado."""
    # Las historias todavía están solo en español.
    if idioma == "es" or solo_en_español(ejercicio["parametros"]):
        return ejercicio["enunciado"]
    tema, expresion = ejercicio["tema"], ejercicio["expresion"]
    return PREGUNTAS[tema][("en", "pt").index(idioma)].format(
        e=_expresion_visible(tema, expresion, idioma), x=expresion.partition(" ; x = ")[2]
    )


def solo_en_español(parametros: dict) -> bool:
    """Los problemas con historia y las escenas de Aventura, que tienen un "paso"."""
    return parametros.get("formato") == "historia" or "paso" in parametros


def explicacion(ejercicio: dict, idioma: str) -> str:
    """Necesita además la explicación de la plantilla, en "explicacion_base"."""
    base, completa = ejercicio["explicacion_base"], ejercicio["explicacion"]
    if idioma == "es" or "paso" in ejercicio["parametros"] or not completa.startswith(base):
        return completa
    cierre = completa[len(base):].strip()
    if ejercicio["tema"] == "lenguaje_algebraico":
        texto = frase(ejercicio["expresion"], idioma)
        se_escribe = {"en": "is written", "pt": "se escreve"}[idioma]
        cierre = f"“{texto[0].upper()}{texto[1:]}” {se_escribe} {para_mostrar(ejercicio['expresion'])}"
    elif ejercicio["tema"] == "valores":
        cierre = cierre.replace(" con x = ", {"en": " with x = ", "pt": " com x = "}[idioma])
    elif idioma == "en":
        cierre = cierre.replace(", porque ", ", because ")
    return f"{traducir(base, idioma)} {cierre}"
