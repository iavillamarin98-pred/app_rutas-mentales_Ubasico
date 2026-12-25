"""Español, inglés y portugués. El código se escribe en español y aquí se traduce.

La app indica el idioma en cada petición con la cabecera Accept-Language: es, en o pt.
"""

import re
from typing import Annotated

from fastapi import Depends, Header

from app.traducciones import TRADUCCIONES
from app.traducciones_de_historias import DE_HISTORIAS

IDIOMAS = ("es", "en", "pt")
NOMBRES = {"es": "español", "en": "inglés", "pt": "portugués de Brasil, tratándolo de você"}


def elegir_idioma(cabecera: str | None) -> str:
    """'en-US,en;q=0.9' -> 'en'. Lo que no conocemos queda en español."""
    primero = (cabecera or "").strip()[:2].lower()
    return primero if primero in IDIOMAS else "es"


def _idioma(accept_language: Annotated[str | None, Header()] = None) -> str:
    return elegir_idioma(accept_language)


Idioma = Annotated[str, Depends(_idioma)]


# Palabras que solo existen en uno de los tres.
_PROPIAS = {
    "es": "el los las una es que y con por eso son está también número qué cómo hay del tienes "
          "puedes dos tres cuatro vamos hola",
    "en": "the is are an and of that you with number it this what how to in can let we hello",
    "pt": "é uma um os não você com são está também número que e do da dois três quatro ou como "
          "vamos olá em isso mais",
}
_PROPIAS = {idioma: set(palabras.split()) for idioma, palabras in _PROPIAS.items()}


def parece_otro_idioma(texto: str, idioma: str) -> bool:
    """Compara cuántas palabras propias de cada idioma tiene. En caso de empate, se acepta."""
    palabras = re.findall(r"[a-záéíóúñãõâêôç]+", texto.lower())
    puntos = {i: sum(p in propias for p in palabras) for i, propias in _PROPIAS.items()}
    return max(puntos.values()) > puntos[idioma] + 1


def traducir(texto: str, idioma: str, **datos) -> str:
    """Traduce y luego rellena los {huecos}. Si falta la traducción, queda en español."""
    traducciones = TRADUCCIONES.get(texto) or DE_HISTORIAS.get(texto)
    if idioma != "es" and traducciones:
        texto = traducciones[IDIOMAS.index(idioma) - 1]
    return texto.format(**datos) if datos else texto
