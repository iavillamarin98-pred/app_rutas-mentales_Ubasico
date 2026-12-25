"""Historias de 5 escenas: qué ocurre en cada una, qué se dibuja y qué escribe la IA.

La IA inventa el título y la narración, y elige el lugar, el momento, el decorado y el objeto.
La frase con los números, la pregunta y las cantidades del dibujo las escribe Python a partir
del ejercicio: por eso siempre coinciden.
"""

import logging
import random
import re
from collections.abc import Callable
from dataclasses import dataclass
from difflib import SequenceMatcher

from app import balanza, enteros, ia, lenguaje_algebraico, terminos_semejantes, valores
from app.formas import para_mostrar, separar
from app.idiomas import parece_otro_idioma, traducir
from app.repaso import REPASO
from app.temas_de_10 import CUADRATICAS, SISTEMAS
from app.temas_de_1bgu import FUNCIONES, INECUACIONES
from app.temas_de_2bgu import EXPONENCIALES, LOGARITMOS, MATRICES
from app.temas_por_formas import FACTORIZACION, POLINOMIOS, PRODUCTOS_NOTABLES
from app.verificador import (
    calcular, equivalentes, evaluar, resolver_ecuacion, tiene_numeros,
)

registro = logging.getLogger("uvicorn.error")

ESCENAS = 5

# ---------- Lista cerrada de piezas: la app sabe dibujar estas y ninguna más ----------

LUGARES = {
    "puerto": "el puerto", "mar": "el mar", "playa": "la playa",
    "templo": "el templo", "bosque": "el bosque", "montana": "la montaña",
}
MOMENTOS = {"dia": "de día", "atardecer": "al atardecer", "noche": "de noche"}
PERSONAJES = {
    "aristoteles": "Aristóteles", "companero": "su compañero",
    "pescador": "un pescador", "buzo": "un buzo",
}
DECORADO = {
    "barco": "un barco", "templo": "un templo", "palmera": "una palmera", "faro": "un faro",
    "arbol": "un árbol", "nube": "una nube", "gaviota": "una gaviota",
}
# El cofre no está aquí: siempre representa la x.
OBJETOS = {"moneda": "monedas", "llave": "llaves", "concha": "conchas", "manzana": "manzanas"}


# ---------- Pasos: las operaciones que puede haber en una escena ----------


@dataclass(frozen=True)
class Paso:
    tema: str
    forma: str                  # el molde de la expresión que comprueba SymPy
    casos: list[dict]           # los números permitidos
    idea: str                   # lo que se le cuenta a la IA, sin números
    hecho: str                  # lo que lee el estudiante; {ps} es el objeto en plural
    pregunta: str               # {e} es la expresión
    cantidades: Callable[[dict, str], dict]
    pistas_de: str              # plantilla base de la que toma pistas y explicación
    lugares: tuple = tuple(LUGARES)
    personaje: str | None = None

    def expresiones(self) -> list[str]:
        return [self.forma.format(**caso) for caso in self.casos]


def _casos(cumple=lambda **n: True, **rangos) -> list[dict]:
    """Todas las combinaciones de números que cumplen la condición."""
    casos = [{}]
    for letra, rango in rangos.items():
        casos = [caso | {letra: n} for caso in casos for n in rango]
    return [caso for caso in casos if cumple(**caso)]


def _grupo(pieza: str, cantidad: int, contenido: int | None = None, quitar: bool = False) -> dict:
    return {"pieza": pieza, "cantidad": cantidad, "contenido": contenido, "quitar": quitar}


def _objetos(*grupos: dict) -> dict:
    return {"tipo": "objetos", "grupos": list(grupos)}


def _balanza(izquierda: list[dict], derecha: list[dict]) -> dict:
    return {"tipo": "balanza", "izquierda": izquierda, "derecha": derecha}


def _recta(medida: str, inicio: int, cambio: int) -> dict:
    return {"tipo": "recta", "medida": medida, "inicio": inicio, "cambio": cambio}


# Desde 2, para no escribir "1 monedas". Hasta 10, para que se puedan contar en el dibujo.
POCOS, VARIOS = range(2, 7), range(2, 11)
CUANTAS = "¿Qué expresión dice cuántas {ps} hay "

PASOS = {
    # Enteros: con metros y grados sí existen los negativos.
    "buzo_sube": Paso(
        "enteros", "-{a} + {b}", _casos(lambda a, b: b < a, a=range(3, 21), b=VARIOS),
        "Un buzo está bajo el agua y sube un poco.",
        "El buzo está a -{a} metros. Sube {b} metros.", "¿A cuántos metros queda el buzo?",
        lambda n, o: _recta("metros", -n["a"], n["b"]),
        "problema", ("mar", "puerto", "playa"), "buzo"),
    "buzo_baja": Paso(
        "enteros", "-{a} + (-{b})", _casos(a=VARIOS, b=VARIOS),
        "Un buzo está bajo el agua y baja más.",
        "El buzo está a -{a} metros. Baja {b} metros.", "¿A cuántos metros queda el buzo?",
        lambda n, o: _recta("metros", -n["a"], -n["b"]),
        "problema", ("mar", "puerto", "playa"), "buzo"),
    "frio": Paso(
        "enteros", "{a} + (-{b})", _casos(a=VARIOS, b=VARIOS),
        "La temperatura baja y hace frío.",
        "La temperatura es de {a} grados. Baja {b} grados.", "¿Cuántos grados hay ahora?",
        lambda n, o: _recta("grados", n["a"], -n["b"]), "problema"),
    "calor": Paso(
        "enteros", "-{a} + {b}", _casos(a=VARIOS, b=VARIOS),
        "Hace mucho frío y la temperatura sube.",
        "La temperatura es de -{a} grados. Sube {b} grados.", "¿Cuántos grados hay ahora?",
        lambda n, o: _recta("grados", -n["a"], n["b"]), "problema"),

    # En los temas con x, un cofre cerrado es la x.
    "poner": Paso(
        "lenguaje_algebraico", "x + {b}", _casos(b=VARIOS),
        "Hay un cofre cerrado con {ps}. Aristóteles pone más {ps}.",
        "En el cofre hay x {ps}. Aristóteles pone {b} {ps} más.", CUANTAS + "ahora?",
        lambda n, o: _objetos(_grupo("cofre", 1), _grupo(o, n["b"])), "frase de un paso"),
    "sacar": Paso(
        "lenguaje_algebraico", "x - {b}", _casos(b=VARIOS),
        "Hay un cofre cerrado con {ps}. Aristóteles saca algunas {ps}.",
        "En el cofre hay x {ps}. Aristóteles saca {b} {ps}.", CUANTAS + "ahora en el cofre?",
        lambda n, o: _objetos(_grupo("cofre", 1), _grupo(o, n["b"], quitar=True)),
        "frase de un paso"),
    "cofres_iguales": Paso(
        "lenguaje_algebraico", "{a}*x", _casos(a=VARIOS),
        "Hay varios cofres iguales con {ps}.",
        "Hay {a} cofres. En cada cofre hay x {ps}.", CUANTAS + "en total?",
        lambda n, o: _objetos(_grupo("cofre", n["a"])), "frase de un paso"),
    "cofres_y_sueltas": Paso(
        "lenguaje_algebraico", "{a}*x + {b}", _casos(a=POCOS, b=VARIOS),
        "Hay varios cofres iguales con {ps}. También hay {ps} fuera.",
        "Hay {a} cofres. En cada cofre hay x {ps}. Fuera hay {b} {ps}.", CUANTAS + "en total?",
        lambda n, o: _objetos(_grupo("cofre", n["a"]), _grupo(o, n["b"])),
        "frase de dos pasos"),

    "llegan_cofres": Paso(
        "terminos_semejantes", "{a}*x + {b}*x", _casos(a=VARIOS, b=VARIOS),
        "Hay cofres iguales con {ps}. Llegan más cofres iguales.",
        "Hay {a} cofres. Llegan {b} cofres más. En cada cofre hay x {ps}.",
        "¿Cómo se simplifica {e}?",
        lambda n, o: _objetos(_grupo("cofre", n["a"]), _grupo("cofre", n["b"])), "juntar x"),
    "se_van_cofres": Paso(
        "terminos_semejantes", "{a}*x - {b}*x", _casos(lambda a, b: a > b, a=VARIOS, b=VARIOS),
        "Hay cofres iguales con {ps}. Se llevan algunos cofres.",
        "Hay {a} cofres. Se llevan {b} cofres. En cada cofre hay x {ps}.",
        "¿Cómo se simplifica {e}?",
        lambda n, o: _objetos(_grupo("cofre", n["a"]), _grupo("cofre", n["b"], quitar=True)),
        "juntar x"),
    "cofres_mezclados": Paso(
        "terminos_semejantes", "{a}*x + {c} + {b}*x", _casos(a=POCOS, c=VARIOS, b=POCOS),
        "Hay cofres iguales con {ps} y también {ps} fuera. Llegan más cofres iguales.",
        "Hay {a} cofres y {c} {ps} fuera. Llegan {b} cofres más. En cada cofre hay x {ps}.",
        "¿Cómo se simplifica {e}?",
        lambda n, o: _objetos(_grupo("cofre", n["a"]), _grupo(o, n["c"]), _grupo("cofre", n["b"])),
        "juntar x con un número"),

    "abrir_uno": Paso(
        "valores", "x + {b} ; x = {x}", _casos(b=VARIOS, x=VARIOS),
        "Aristóteles abre un cofre con {ps}. También hay {ps} fuera.",
        "En el cofre hay {x} {ps}. Fuera hay {b} {ps}.", "Si x = {x}, ¿cuánto es {e}?",
        lambda n, o: _objetos(_grupo("cofre", 1, n["x"]), _grupo(o, n["b"])), "valor en un paso"),
    "abrir_varios": Paso(
        "valores", "{a}*x ; x = {x}", _casos(a=POCOS, x=VARIOS),
        "Aristóteles abre varios cofres iguales con {ps}.",
        "Hay {a} cofres. En cada cofre hay {x} {ps}.", "Si x = {x}, ¿cuánto es {e}?",
        lambda n, o: _objetos(_grupo("cofre", n["a"], n["x"])), "valor en un paso"),
    "abrir_y_sumar": Paso(
        "valores", "{a}*x + {b} ; x = {x}", _casos(a=POCOS, b=VARIOS, x=VARIOS),
        "Aristóteles abre varios cofres iguales con {ps}. También hay {ps} fuera.",
        "Hay {a} cofres. En cada cofre hay {x} {ps}. Fuera hay {b} {ps}.",
        "Si x = {x}, ¿cuánto es {e}?",
        lambda n, o: _objetos(_grupo("cofre", n["a"], n["x"]), _grupo(o, n["b"])),
        "valor en dos pasos"),

    # El otro lado llega hasta 20 piezas. c sale de elegir primero x: así x siempre es entero.
    "pesar_uno": Paso(
        "balanza", "x + {b} = {c}", _casos(lambda b, c: 2 <= c - b <= 10, b=VARIOS, c=range(4, 21)),
        "Una balanza está en equilibrio: a un lado un cofre y {ps}, al otro solo {ps}.",
        "La balanza está en equilibrio. A un lado hay un cofre y {b} {ps}. Al otro lado hay {c} {ps}.",
        "En el cofre hay x {ps}. ¿Cuánto vale x en {e}?",
        lambda n, o: _balanza([_grupo("cofre", 1), _grupo(o, n["b"])], [_grupo(o, n["c"])]),
        "ecuación de un paso"),
    "pesar_varios": Paso(
        "balanza", "{a}*x = {c}",
        _casos(lambda a, c: c % a == 0 and c // a >= 2, a=POCOS, c=range(4, 21)),
        "Una balanza está en equilibrio: a un lado varios cofres iguales, al otro {ps}.",
        "La balanza está en equilibrio. A un lado hay {a} cofres. Al otro lado hay {c} {ps}.",
        "En cada cofre hay x {ps}. ¿Cuánto vale x en {e}?",
        lambda n, o: _balanza([_grupo("cofre", n["a"])], [_grupo(o, n["c"])]),
        "ecuación de un paso"),
    "pesar_mezcla": Paso(
        "balanza", "{a}*x + {b} = {c}",
        _casos(lambda a, b, c: (c - b) % a == 0 and (c - b) // a >= 2,
               a=POCOS, b=VARIOS, c=range(6, 21)),
        "Una balanza está en equilibrio: a un lado varios cofres iguales y {ps}, al otro solo {ps}.",
        "La balanza está en equilibrio. A un lado hay {a} cofres y {b} {ps}. Al otro lado hay {c} {ps}.",
        "En cada cofre hay x {ps}. ¿Cuánto vale x en {e}?",
        lambda n, o: _balanza([_grupo("cofre", n["a"]), _grupo(o, n["b"])], [_grupo(o, n["c"])]),
        "ecuación de dos pasos"),
}

MODULOS = {
    "enteros": enteros, "lenguaje_algebraico": lenguaje_algebraico,
    "terminos_semejantes": terminos_semejantes, "valores": valores, "balanza": balanza,
    "polinomios": POLINOMIOS, "productos_notables": PRODUCTOS_NOTABLES,
    "factorizacion": FACTORIZACION, "sistemas": SISTEMAS, "cuadraticas": CUADRATICAS,
    "funciones": FUNCIONES, "inecuaciones": INECUACIONES,
    "exponenciales": EXPONENCIALES, "logaritmos": LOGARITMOS, "matrices": MATRICES,
    "repaso": REPASO,
}


# Un tema puede tener ejercicios y todavía no tener historias.
TEMAS_CON_HISTORIA = list(dict.fromkeys(paso.tema for paso in PASOS.values()))


def pasos_para(tema: str) -> list[str]:
    """Cinco pasos: todos los del tema y alguno repetido, del más fácil al más difícil."""
    del_tema = [nombre for nombre, paso in PASOS.items() if paso.tema == tema]
    elegidos = del_tema + random.sample(del_tema, ESCENAS - len(del_tema))
    return sorted(elegidos, key=del_tema.index)


# ---------- Lo que ve el estudiante ----------


def resolver(nombre: str, expresion: str) -> str:
    """La respuesta correcta, siempre calculada o comprobada con SymPy."""
    tema = PASOS[nombre].tema
    if tema == "enteros":
        return str(calcular(expresion))
    if tema == "valores":
        formula, x = expresion.split(" ; x = ")
        return str(evaluar(formula, int(x)))
    if tema == "balanza":
        return str(resolver_ecuacion(expresion))
    if tema == "lenguaje_algebraico":
        return para_mostrar(expresion)
    junta = terminos_semejantes.simplificar(expresion)
    if not equivalentes(junta, expresion):
        raise ValueError("la simplificación de Python no coincide con SymPy")
    return para_mostrar(junta)


def crear_ejercicio(nombre: str, objeto: str, expresion: str, idioma: str = "es") -> dict:
    """Enunciado, opciones, respuesta y cierre de la explicación para unos números."""
    modulo = MODULOS[PASOS[nombre].tema]
    respuesta = resolver(nombre, expresion)
    opciones = modulo.crear_opciones(expresion, respuesta)
    if opciones.count(respuesta) != 1 or len(set(opciones)) != 4:
        raise ValueError(f"opciones inservibles para {expresion}")
    return {
        "enunciado": _rellenar(PASOS[nombre].pregunta, nombre, objeto, expresion, idioma),
        "opciones": opciones,
        "respuesta": respuesta,
        "resolucion": modulo.resolver(expresion),
    }


def _numeros_de(nombre: str, expresion: str) -> dict:
    return separar(expresion, [PASOS[nombre].forma])[1]


def _rellenar(molde: str, nombre: str, objeto: str, expresion: str, idioma: str) -> str:
    return traducir(molde, idioma).format(
        ps=traducir(OBJETOS[objeto], idioma), e=para_mostrar(expresion.split(" ; ")[0]),
        **_numeros_de(nombre, expresion),
    )


def mostrar_escena(escena: dict, expresion: str) -> dict:
    """Texto y dibujo de una escena, con los números de un estudiante."""
    nombre, objeto = escena["paso"], escena["objeto"]
    idioma = escena.get("idioma", "es")  # las primeras historias no lo guardaban
    hecho = _rellenar(PASOS[nombre].hecho, nombre, objeto, expresion, idioma)
    cantidades = PASOS[nombre].cantidades(_numeros_de(nombre, expresion), objeto)
    return {
        "titulo": escena["titulo"],
        "texto": f"{escena['narracion']} {hecho}",
        "dibujo": {
            "lugar": escena["lugar"],
            "momento": escena["momento"],
            "personajes": escena["personajes"],
            "decorado": escena["decorado"],
            "cantidades": cantidades,
            "descripcion": _describir(escena, cantidades, idioma),
        },
    }


def _lista(partes: list[str], idioma: str) -> str:
    """Traduce cada parte y las une: 'un faro, un árbol y una nube'."""
    partes = [traducir(parte, idioma) for parte in partes]
    return traducir(" y ", idioma).join(filter(None, [", ".join(partes[:-1]), partes[-1]]))


def _describir_grupos(grupos: list[dict], idioma: str) -> str:
    textos = []
    for grupo in grupos:
        n, pieza = grupo["cantidad"], grupo["pieza"]
        plural = traducir("cofres" if pieza == "cofre" else OBJETOS[pieza], idioma)
        texto = traducir("un cofre", idioma) if n == 1 else f"{n} {plural}"
        textos.append(texto + (traducir(" que se quitan", idioma) if grupo["quitar"] else ""))
    return _lista(textos, idioma)


def _describir(escena: dict, cantidades: dict, idioma: str) -> str:
    """Para el lector de pantalla. No dice el resultado, igual que el dibujo."""
    lugar = traducir(LUGARES[escena["lugar"]], idioma)
    frases = [
        f"{lugar[0].upper()}{lugar[1:]}, {traducir(MOMENTOS[escena['momento']], idioma)}.",
        traducir("Está {quienes}." if len(escena["personajes"]) == 1 else "Están {quienes}.", idioma,
                 quienes=_lista([PERSONAJES[p] for p in escena["personajes"]], idioma)),
    ]
    if escena["decorado"]:
        frases.append(traducir("Se ve {cosas}.", idioma,
                               cosas=_lista([DECORADO[d] for d in escena["decorado"]], idioma)))
    if cantidades["tipo"] == "recta":
        frases.append(traducir(
            "Una escala marca {inicio} {medida} y una flecha señala hacia {sentido}.", idioma,
            inicio=cantidades["inicio"], medida=traducir(cantidades["medida"], idioma),
            sentido=traducir("arriba" if cantidades["cambio"] > 0 else "abajo", idioma)))
    elif cantidades["tipo"] == "objetos":
        frases.append(traducir(
            "Hay {cosas}.", idioma, cosas=_describir_grupos(cantidades["grupos"], idioma)))
    else:
        frases.append(traducir(
            "Una balanza en equilibrio. A la izquierda, {izquierda}. A la derecha, {derecha}.", idioma,
            izquierda=_describir_grupos(cantidades["izquierda"], idioma),
            derecha=_describir_grupos(cantidades["derecha"], idioma)))
    return " ".join(frases)


# ---------- Lo que escribe la IA ----------

INSTRUCCIONES = """Eres un escritor de cuentos para estudiantes de 8.º EGB en Ecuador con discapacidad intelectual leve.
Escribes una aventura corta de Aristóteles, dividida en 5 escenas seguidas.
Reglas:
- Español, frases cortas y palabras fáciles. Tono alegre, sin peligros ni violencia.
- No escribas números, ni en cifras ni en palabras. No digas cantidades. No hagas preguntas ni hables de matemáticas.
- Los únicos personajes son Aristóteles, "su compañero", un pescador y un buzo.
"""


# Uno al azar en cada historia: sin esto, la IA cuenta casi siempre la misma.
MOTIVOS = [
    "preparar una fiesta para un amigo", "encontrar un mapa perdido", "llevar un regalo muy lejos",
    "ayudar a un pescador", "buscar una planta rara", "devolver algo que alguien perdió",
    "conocer una isla nueva", "arreglar un barco", "ver las estrellas desde un lugar alto",
    "encontrar un libro antiguo", "seguir unas huellas en la arena", "buscar una campana",
    "visitar a una amiga de Aristóteles", "encontrar el origen de una música", "limpiar una playa",
    "encender un faro", "juntar cosas para un museo", "seguir a una gaviota curiosa",
]


PEDIDO_INICIAL = """Esta aventura trata de {motivo}.
En ella ocurrirá esto: {ocurre}
"titulo": un título de 2 a 5 palabras.
"objetivo": en una frase, qué quiere conseguir Aristóteles. \
Por ejemplo: Aristóteles quiere llevar un regalo a su amigo del templo."""


def _idea(nombre: str, objeto: str, idioma: str) -> str:
    return traducir(PASOS[nombre].idea, idioma).format(ps=traducir(OBJETOS[objeto], idioma))


def _pedido_inicial(nombres: list[str], objeto: str, idioma: str) -> str:
    return traducir(
        PEDIDO_INICIAL, idioma, motivo=traducir(random.choice(MOTIVOS), idioma),
        ocurre=" ".join(_idea(nombre, objeto, idioma) for nombre in nombres))


# Qué pasa en cada escena, para que la historia avance y tenga un final.
AVANCE = [
    "Aristóteles y su compañero empiezan la aventura. Cuenta por qué salen.",
    "Encuentran una pista o a alguien que los ayuda.",
    "Pasa algo inesperado y simpático que los retrasa un poco.",
    "Ya están muy cerca de conseguirlo. Están emocionados.",
    "ES EL FINAL. Aristóteles ya consiguió su objetivo y lo celebra. No busca nada más.",
]


def elegir_lugar(paso: Paso, visitados: list[str]) -> str:
    """Un lugar nuevo si se puede; si no, uno distinto del anterior."""
    nuevos = [lugar for lugar in paso.lugares if lugar not in visitados]
    otros = [lugar for lugar in paso.lugares if lugar not in visitados[-1:]]
    return random.choice(nuevos or otros or list(paso.lugares))


def _elenco(paso: Paso, idioma: str) -> str:
    """Quiénes pueden salir: Aristóteles y otros dos, que es lo que cabe en el dibujo."""
    otros = [p for p in PERSONAJES if p not in ("aristoteles", paso.personaje)]
    elegidos = ([paso.personaje] if paso.personaje else []) + random.sample(otros, 2)
    return _lista(["Aristóteles", *(PERSONAJES[p] for p in elegidos[:2])], idioma)


PEDIDO_DE_ESCENA = """Objetivo de la aventura: {objetivo}
Lo que ya se contó: {antes}
Escribe la escena {numero} de {total}. {avance}
Ahora están en {lugar}. No nombres ningún otro lugar.
En esta escena solo pueden salir {elenco}.
Justo después de tu narración ocurre esto, no lo cuentes tú: {idea}
"titulo": de 2 a 4 palabras.
"narracion": una o dos frases nuevas que siguen la historia. No repitas lo ya contado.
"decorado": qué más se ve en ese lugar."""


def _pedido_de_escena(
    numero: int, nombre: str, objeto: str, objetivo: str, antes: list[str], lugar: str, idioma: str
) -> str:
    return traducir(
        PEDIDO_DE_ESCENA, idioma, objetivo=objetivo, numero=numero, total=ESCENAS,
        antes=" ".join(antes) or traducir("nada, esta es la primera escena.", idioma),
        avance=traducir(AVANCE[numero - 1], idioma), lugar=traducir(LUGARES[lugar], idioma),
        elenco=_elenco(PASOS[nombre], idioma), idea=_idea(nombre, objeto, idioma))


def _esquema(campos: dict) -> dict:
    return {"type": "object", "properties": campos, "required": list(campos)}


TEXTO = {"type": "string"}


def _esquema_de_escena() -> dict:
    return _esquema({
        "momento": {"type": "string", "enum": list(MOMENTOS)},
        "titulo": TEXTO,
        "narracion": TEXTO,
        "decorado": {
            "type": "array", "items": {"type": "string", "enum": list(DECORADO)}, "maxItems": 3,
        },
    })


# Los controles del texto, uno por idioma.
CANTIDADES_EN_PALABRAS = {
    "es": re.compile(
        r"\b(doble|triple|mitad|docena|par|pareja|ambos|ambas|primer[oa]?|segund[oa]|tercer[oa]?|x)\b"),
    "en": re.compile(r"\b(double|triple|half|dozen|pair|couple|both|third|x)\b"),
    "pt": re.compile(r"\b(dobro|triplo|metade|dúzia|par|casal|duas|ambos|ambas|segund[oa]|x)\b"),
}


LUGARES_SIN_DIBUJO = {
    "es": re.compile(
        r"\b(r[ií]os?|lagos?|cuevas?|castillos?|ciudad(es)?|pueblos?|desiertos?|casas?|selvas?|valles?)\b"),
    "en": re.compile(
        r"\b(rivers?|lakes?|caves?|castles?|city|cities|towns?|villages?|deserts?|houses?|jungles?|"
        r"valleys?)\b"),
    "pt": re.compile(
        r"\b(rios?|lagos?|cavernas?|grutas?|castelos?|cidades?|vilas?|aldeias?|desertos?|casas?|"
        r"selvas?|vales?)\b"),
}

# Nadie lee el texto antes que el estudiante: ante la duda, se escribe otra vez.
NO_APTO = {
    "es": re.compile(
        r"\b(mat(ar|a|an|ó|aron)|muert\w*|muer[eo]\w*|morir\w*|asesin\w*|sangr\w*|herid\w*|heri[rd]\w*|"
        r"golpe\w*|pele(a|an|ar|as)|lucha\w*|guerra\w*|batalla\w*|ataca\w*|ataque\w*|armas?|espadas?|"
        r"cuchill\w*|pistola\w*|bombas?|veneno\w*|tumbas?|cementerio\w*|cad[aá]ver\w*|demoni\w*|diablo\w*|"
        r"infierno\w*|monstruo\w*|terror\w*|aterr\w*|horribl\w*|ahog\w*|fondo del (mar|agua)|secuestr\w*|rob(a|an|ar|ó|aron|o)|"
        r"ladr[oó]n\w*|c[aá]rcel\w*|prisi[oó]n\w*|esclav\w*|drogas?|vino|cerveza\w*|borrach\w*|alcohol\w*|"
        r"cigarr\w*|fuma\w*|tabaco|apuesta\w*|sex\w*|desnud\w*|bes(o|os|a|an|ar)|novi[oa]s?|"
        r"tont[oa]s?|est[uú]pid\w*|idiotas?|in[uú]til\w*|loc[oa]s?|fe[oa]s?|gord[oa]s?|odi(o|a|an|ar)|"
        r"suma\w*|rest(a|as|ar)|multiplic\w*|ecuaci\w*|n[uú]meros?|matem[aá]tic\w*)\b"
    ),
    "en": re.compile(
        r"\b(kill\w*|dead\w*|die[sd]?|dying|deaths?|murder\w*|blood\w*|wound\w*|hurts?|hit|hits|punch\w*|"
        r"fight\w*|fought|wars?|battle\w*|attack\w*|weapons?|guns?|swords?|knife|knives|bombs?|poison\w*|"
        r"tombs?|graves?|cemeter\w*|corpses?|demons?|devils?|hell|monsters?|terror\w*|terrif\w*|horribl\w*|"
        r"drown\w*|bottom of the (sea|water)|kidnap\w*|steal\w*|stole\w*|thief|thieves|robs?|robbed|"
        r"jails?|prison\w*|slave\w*|drugs?|wine|beers?|drunk\w*|alcohol\w*|cigar\w*|smok(e|es|ing|ed)|"
        r"tobacco|bets?|gambl\w*|sex\w*|naked|kiss\w*|boyfriends?|girlfriends?|stupid\w*|idiots?|dumb|"
        r"useless|crazy|ugly|fat|hat(e|es|ed)|subtract\w*|multipl\w*|equations?|numbers?|math\w*)\b"
    ),
    "pt": re.compile(
        r"\b(mat(ar|am|ou|aram)|mort\w*|morr\w*|assassin\w*|sang(ue|r\w*)|ferid\w*|ferir\w*|golpe\w*|"
        r"brig(a|am|ar|as|ou)|lut(a|am|ar|as|ou)|guerra\w*|batalha\w*|atac\w*|ataque\w*|armas?|espadas?|"
        r"facas?|pistola\w*|bombas?|veneno\w*|túmulos?|cemitério\w*|cadáver\w*|demôni\w*|diabo\w*|"
        r"inferno\w*|monstro\w*|terror\w*|aterroriz\w*|horríve\w*|afog\w*|fundo d[oa] (mar|água)|"
        r"sequestr\w*|roub\w*|ladr\w*|cadeia|prisão|prisões|escrav\w*|drogas?|vinhos?|cervejas?|"
        r"bêbad\w*|álcool|alcoólic\w*|cigarr\w*|fum(a|ar|am|ou)|tabaco|aposta\w*|sex(o|y|ual\w*)|"
        r"nu|nua|beij\w*|namorad\w*|burr[oa]s?|estúpid\w*|idiotas?|inút\w*|louc[oa]s?|fei[oa]s?|"
        r"gord[oa]s?|odei\w*|odiar|somar?|subtra\w*|multiplic\w*|equaç\w*|números?|matemátic\w*)\b"
    ),
}
LETRAS = "a-záéíóúüñàâãêôõç"


def revisar_texto(texto: str, maximo: int, idioma: str = "es") -> list[str]:
    errores = []
    if not 3 <= len(texto) <= maximo:
        errores.append("texto demasiado corto o demasiado largo")
    if tiene_numeros(texto, idioma) or CANTIDADES_EN_PALABRAS[idioma].search(texto.lower()):
        errores.append("la narración dice una cantidad")
    if re.search(r"[¿?{}<>()\[\]\n]", texto):
        errores.append("la narración tiene una pregunta o signos que no debe")
    if re.search(rf"[^{LETRAS}\s.,;:!¡\"«»'’-]", texto.lower()):
        errores.append("tiene letras o signos de otro idioma")
    if parece_otro_idioma(texto, idioma):
        errores.append("está en otro idioma")
    if NO_APTO[idioma].search(texto.lower()):
        errores.append("tiene una palabra que no va en esta app")
    if any(len(frase.split()) > 25 for frase in re.split(r"[.!;]", texto)):
        errores.append("tiene una frase demasiado larga")
    return errores


# Cómo se reconoce a cada uno en el texto.
NOMBRADOS = {
    "es": {"companero": "compañero", "pescador": "pescador", "buzo": "buzo"},
    "en": {"companero": "companion", "pescador": "fisherm", "buzo": "diver"},
    "pt": {"companero": "companheiro", "pescador": "pescador", "buzo": "mergulhador"},
}


def _personajes(narracion: str, paso: Paso, idioma: str) -> list[str]:
    """Se dibuja a quien aparece en el texto. Aristóteles está siempre."""
    texto = narracion.lower()
    nombrados = [p for p, palabra in NOMBRADOS[idioma].items()
                 if palabra in texto and p != paso.personaje]
    obligatorios = ["aristoteles"] + ([paso.personaje] if paso.personaje else [])
    return (obligatorios + nombrados)[:4]


def armar_escena(
    dada: dict, nombre: str, objeto: str, idioma: str = "es"
) -> tuple[dict, list[str]]:
    """Revisa una escena escrita por la IA. Devuelve la escena y sus errores."""
    paso = PASOS[nombre]
    titulo, narracion = dada["titulo"].strip().rstrip("."), dada["narracion"].strip()
    titulo = titulo[:1].upper() + titulo[1:]
    narracion = re.sub(rf"(^|[.!] )([{LETRAS}])", lambda m: m[1] + m[2].upper(), narracion)
    aristoteles = traducir("Aristóteles", idioma)
    narracion = narracion.replace(aristoteles.lower(), aristoteles)
    if not narracion.endswith((".", "!")):
        narracion += "."
    errores = revisar_texto(titulo, 60, idioma) + revisar_texto(narracion, 220, idioma)
    # Un nombre propio en medio de la frase es alguien que la app no sabe dibujar.
    nombres = set(re.findall(rf"(?<=[{LETRAS},;:] )[A-ZÁÉÍÓÚÑÂÊÔÀ]\w+", narracion)) - {aristoteles}
    if nombres:
        errores.append(f"nombra a {', '.join(sorted(nombres))}")
    # El dibujo y el texto deben ser del mismo lugar.
    lugar = dada["lugar"]
    dichos = [otro for otro in LUGARES if re.search(
        rf"\b{traducir(LUGARES[otro], idioma).split()[1]}\b", narracion.lower())]
    if (dichos and lugar not in dichos) or LUGARES_SIN_DIBUJO[idioma].search(narracion.lower()):
        errores.append("habla de otro lugar")
    personajes = _personajes(narracion, paso, idioma)
    if len(personajes) > 3:
        errores.append("más de 3 personajes")
    if (lugar not in paso.lugares or dada["momento"] not in MOMENTOS
            or not set(dada["decorado"]) <= set(DECORADO)):
        errores.append("usa una pieza que no existe")
    # Sin repetidos, y sin un templo delante de otro templo.
    decorado = [d for d in dict.fromkeys(dada["decorado"]) if d != lugar][:3]
    return {
        "titulo": titulo, "narracion": narracion, "lugar": lugar,
        "momento": dada["momento"], "personajes": personajes, "decorado": decorado,
        "paso": nombre, "objeto": objeto, "idioma": idioma,
    }, errores


INTENTOS = 3
TITULO_DE_RESERVA = "Un viaje con Aristóteles"
OBJETIVO_DE_RESERVA = "Aristóteles quiere conocer un lugar nuevo con su compañero."


def redactar_inicio(
    nombres: list[str], objeto: str, ya_existe: Callable[[str], bool], idioma: str = "es"
) -> tuple[str, str]:
    """El título y qué busca Aristóteles. Si la IA no acierta, unos fijos."""
    for _ in range(INTENTOS):
        try:
            dada = ia.pedir_json(
                traducir(INSTRUCCIONES, idioma), _pedido_inicial(nombres, objeto, idioma),
                _esquema({"objetivo": TEXTO, "titulo": TEXTO}),
            )
            titulo, objetivo = dada["titulo"].strip().rstrip("."), dada["objetivo"].strip()
        except (ValueError, KeyError, TypeError, AttributeError):
            continue
        errores = revisar_texto(titulo, 60, idioma) + revisar_texto(objetivo, 200, idioma)
        if not errores and not ya_existe(titulo):
            return titulo, objetivo
        registro.info("Título descartado (%s): %s", titulo, "; ".join(errores) or "ya existe")
    return traducir(TITULO_DE_RESERVA, idioma), traducir(OBJETIVO_DE_RESERVA, idioma)


def redactar_escena(
    numero: int, nombre: str, objeto: str, objetivo: str, antes: list[str],
    visitados: list[str], ya_existe: Callable[[str], bool], idioma: str = "es",
) -> dict:
    """Pide una escena hasta que pase los controles. Si no lo logra, usa un texto fijo.

    Son pedidos cortos: así quien usa un chat no espera a que termine la historia completa.
    """
    lugar = elegir_lugar(PASOS[nombre], visitados)
    for _ in range(INTENTOS):
        try:
            dada = ia.pedir_json(
                traducir(INSTRUCCIONES, idioma),
                _pedido_de_escena(numero, nombre, objeto, objetivo, antes, lugar, idioma),
                _esquema_de_escena(),
            )
            escena, errores = armar_escena(dada | {"lugar": lugar}, nombre, objeto, idioma)
        except (ValueError, KeyError, TypeError, AttributeError) as error:
            registro.info("Escena descartada: %s", error)
            continue
        if any(_se_parecen(escena["narracion"], otra) for otra in antes):
            errores.append("repite una escena")
        if not errores and ya_existe(escena["narracion"]):
            errores.append("otro estudiante ya la leyó")
        if not errores:
            return escena
        registro.info("Escena descartada (%s): %s", escena["narracion"], "; ".join(errores))
    registro.warning("Escena %s con texto de reserva.", numero)
    return escena_de_reserva(numero, nombre, objeto, idioma)


def _se_parecen(uno: str, otro: str) -> bool:
    return SequenceMatcher(None, uno.lower(), otro.lower()).ratio() > 0.8


NARRACIONES_DE_RESERVA = [
    "Aristóteles y su compañero empiezan un viaje. Miran el camino con alegría.",
    "Aristóteles sigue el camino y saluda a su compañero.",
    "Aristóteles y su compañero descansan un momento. Luego siguen con calma.",
    "Aristóteles mira a lo lejos. Ya falta poco para llegar.",
    "Aristóteles y su compañero llegan al final del viaje. Están muy contentos.",
]


def escena_de_reserva(numero: int, nombre: str, objeto: str, idioma: str = "es") -> dict:
    paso = PASOS[nombre]
    narracion = traducir(NARRACIONES_DE_RESERVA[numero - 1], idioma)
    return {
        "titulo": traducir("Fin del viaje" if numero == ESCENAS else "En camino", idioma),
        "narracion": narracion,
        "lugar": random.choice(paso.lugares), "momento": "dia",
        "personajes": _personajes(narracion, paso, idioma), "decorado": ["nube"],
        "paso": nombre, "objeto": objeto, "idioma": idioma,
    }
