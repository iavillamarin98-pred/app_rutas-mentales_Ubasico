"""Español, inglés y portugués. El código se escribe en español y aquí se traduce.

La app indica el idioma en cada petición con la cabecera Accept-Language: es, en o pt.
"""

from typing import Annotated

from fastapi import Depends, Header

from app.traducciones import TRADUCCIONES

IDIOMAS = ("es", "en", "pt")
NOMBRES = {"es": "español", "en": "inglés", "pt": "portugués de Brasil"}


def elegir_idioma(cabecera: str | None) -> str:
    """'en-US,en;q=0.9' -> 'en'. Lo que no conocemos queda en español."""
    primero = (cabecera or "").strip()[:2].lower()
    return primero if primero in IDIOMAS else "es"


def _idioma(accept_language: Annotated[str | None, Header()] = None) -> str:
    return elegir_idioma(accept_language)


Idioma = Annotated[str, Depends(_idioma)]


def traducir(texto: str, idioma: str, **datos) -> str:
    """Traduce y luego rellena los {huecos}. Si falta la traducción, queda en español."""
    if idioma != "es" and texto in TRADUCCIONES:
        texto = TRADUCCIONES[texto][IDIOMAS.index(idioma) - 1]
    return texto.format(**datos) if datos else texto
