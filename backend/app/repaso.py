"""Repaso de 3.º de bachillerato: ejercicios de los temas anteriores, con la misma forma.

No tiene moldes propios. Cada expresión se le pasa al tema que la reconoce.
"""

from app.temas_de_10 import CUADRATICAS, SISTEMAS
from app.temas_de_1bgu import FUNCIONES, INECUACIONES
from app.temas_de_2bgu import EXPONENCIALES, LOGARITMOS, MATRICES
from app.temas_por_formas import FACTORIZACION, TemaPorFormas

# Dos temas de esta lista no pueden compartir un molde: hay una prueba que lo revisa.
TEMAS_DEL_REPASO = {
    "factorizacion": FACTORIZACION, "sistemas": SISTEMAS, "cuadraticas": CUADRATICAS,
    "funciones": FUNCIONES, "inecuaciones": INECUACIONES, "exponenciales": EXPONENCIALES,
    "logaritmos": LOGARITMOS, "matrices": MATRICES,
}


def tema_de(expresion: str) -> str:
    for nombre, tema in TEMAS_DEL_REPASO.items():
        try:
            tema.buscar(expresion)
            return nombre
        except ValueError:
            continue
    raise ValueError(f"ningún tema del repaso reconoce {expresion}")


class Repaso:
    RESPUESTA_DE_LA_IA = None
    REGLA_DE_RESPUESTA = TemaPorFormas.REGLA_DE_RESPUESTA

    @property
    def tipos(self) -> dict:
        return {tipo: formas for t in TEMAS_DEL_REPASO.values() for tipo, formas in t.tipos.items()}

    def _segun_tipo(self, parametros: dict) -> TemaPorFormas:
        return next(t for t in TEMAS_DEL_REPASO.values() if parametros["tipo"] in t.tipos)

    def _segun_expresion(self, expresion: str) -> TemaPorFormas:
        return TEMAS_DEL_REPASO[tema_de(expresion)]

    def expresiones_posibles(self, parametros: dict) -> list[str]:
        return self._segun_tipo(parametros).expresiones_posibles(parametros)

    def elegir(self, libres: list[str]) -> str:
        return self._segun_expresion(libres[0]).elegir(libres)

    def nivel(self, expresion: str, parametros: dict) -> int:
        return self._segun_tipo(parametros).nivel(expresion, parametros)

    def mensaje(self, expresion: str, parametros: dict) -> str:
        return self._segun_tipo(parametros).mensaje(expresion, parametros)

    def verificar(self, propuesta: dict, expresion: str, parametros: dict):
        return self._segun_tipo(parametros).verificar(propuesta, expresion, parametros)

    def solucion(self, expresion: str) -> str:
        return self._segun_expresion(expresion).solucion(expresion)

    def crear_opciones(self, expresion: str, respuesta: str) -> list[str]:
        return self._segun_expresion(expresion).crear_opciones(expresion, respuesta)

    def resolver(self, expresion: str) -> str:
        return self._segun_expresion(expresion).resolver(expresion)


REPASO = Repaso()
