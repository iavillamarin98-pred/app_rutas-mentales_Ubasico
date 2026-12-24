"""Historias de 5 escenas: qué ocurre en cada una, qué se dibuja y qué escribe la IA.

La IA inventa el título y la narración, y elige el lugar, el momento, el decorado y el objeto.
La frase con los números, la pregunta y las cantidades del dibujo las escribe Python a partir
del ejercicio: por eso siempre coinciden.
"""

import random
import re
from collections.abc import Callable
from dataclasses import dataclass

from psycopg.types.json import Jsonb

from app import balanza, enteros, ia, lenguaje_algebraico, terminos_semejantes, valores
from app.base_de_datos import abrir_conexion
from app.config import configuracion
from app.formas import para_mostrar, separar
from app.temas_por_formas import FACTORIZACION, POLINOMIOS, PRODUCTOS_NOTABLES
from app.verificador import (
    calcular, equivalentes, evaluar, numeros, resolver_ecuacion,
)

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
    "factorizacion": FACTORIZACION,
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


def crear_ejercicio(nombre: str, objeto: str, expresion: str) -> dict:
    """Enunciado, opciones, respuesta y cierre de la explicación para unos números."""
    modulo = MODULOS[PASOS[nombre].tema]
    respuesta = resolver(nombre, expresion)
    opciones = modulo.crear_opciones(expresion, respuesta)
    if opciones.count(respuesta) != 1 or len(set(opciones)) != 4:
        raise ValueError(f"opciones inservibles para {expresion}")
    return {
        "enunciado": _rellenar(PASOS[nombre].pregunta, nombre, objeto, expresion),
        "opciones": opciones,
        "respuesta": respuesta,
        "resolucion": modulo.resolver(expresion),
    }


def _numeros_de(nombre: str, expresion: str) -> dict:
    return separar(expresion, [PASOS[nombre].forma])[1]


def _rellenar(molde: str, nombre: str, objeto: str, expresion: str) -> str:
    return molde.format(
        ps=OBJETOS[objeto], e=para_mostrar(expresion.split(" ; ")[0]),
        **_numeros_de(nombre, expresion),
    )


def mostrar_escena(escena: dict, expresion: str) -> dict:
    """Texto y dibujo de una escena, con los números de un estudiante."""
    nombre, objeto = escena["paso"], escena["objeto"]
    hecho = _rellenar(PASOS[nombre].hecho, nombre, objeto, expresion)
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
            "descripcion": _describir(escena, cantidades),
        },
    }


def _lista(partes: list[str]) -> str:
    return " y ".join(filter(None, [", ".join(partes[:-1]), partes[-1]]))


def _describir_grupo(grupo: dict) -> str:
    n, pieza = grupo["cantidad"], grupo["pieza"]
    texto = "un cofre" if n == 1 else f"{n} {'cofres' if pieza == 'cofre' else OBJETOS[pieza]}"
    return texto + (" que se quitan" if grupo["quitar"] else "")


def _describir(escena: dict, cantidades: dict) -> str:
    """Para el lector de pantalla. No dice el resultado, igual que el dibujo."""
    quienes = _lista([PERSONAJES[p] for p in escena["personajes"]])
    frases = [
        f"{LUGARES[escena['lugar']].capitalize()}, {MOMENTOS[escena['momento']]}.",
        f"{'Está' if len(escena['personajes']) == 1 else 'Están'} {quienes}.",
    ]
    if escena["decorado"]:
        frases.append(f"Se ve {_lista([DECORADO[d] for d in escena['decorado']])}.")
    if cantidades["tipo"] == "recta":
        sentido = "arriba" if cantidades["cambio"] > 0 else "abajo"
        frases.append(
            f"Una escala marca {cantidades['inicio']} {cantidades['medida']} "
            f"y una flecha señala hacia {sentido}."
        )
    elif cantidades["tipo"] == "objetos":
        frases.append(f"Hay {_lista([_describir_grupo(g) for g in cantidades['grupos']])}.")
    else:
        izquierda, derecha = (
            _lista([_describir_grupo(g) for g in cantidades[lado]])
            for lado in ("izquierda", "derecha")
        )
        frases.append(f"Una balanza en equilibrio. A la izquierda, {izquierda}. A la derecha, {derecha}.")
    return " ".join(frases)


# ---------- Lo que escribe la IA ----------

INSTRUCCIONES = """Eres un escritor de cuentos para estudiantes de 8.º EGB en Ecuador con discapacidad intelectual leve.
Escribes una aventura corta de Aristóteles, dividida en 5 escenas seguidas.
Reglas:
- Español, frases cortas y palabras fáciles. Tono alegre, sin peligros ni violencia.
- No escribas números, ni en cifras ni en palabras. No digas cantidades. No hagas preguntas ni hables de matemáticas.
- Los únicos personajes son Aristóteles, "su compañero", un pescador y un buzo.
"""


def _pedido_inicial(nombres: list[str], objeto: str) -> str:
    ocurre = " ".join(PASOS[nombre].idea.format(ps=OBJETOS[objeto]) for nombre in nombres)
    return (
        f"En la aventura ocurrirá esto: {ocurre}\n"
        '"titulo": un título de 2 a 5 palabras.\n'
        '"objetivo": en una frase, qué quiere conseguir Aristóteles. '
        "Por ejemplo: Aristóteles quiere llevar un regalo a su amigo del templo."
    )


def _pedido_de_escena(numero: int, paso: Paso, objeto: str, objetivo: str, antes: list[str]) -> str:
    final = " Es la última escena: Aristóteles consigue su objetivo." if numero == ESCENAS else ""
    return (
        f"Objetivo de la aventura: {objetivo}\n"
        f"Lo que ya se contó: {' '.join(antes) or 'nada, esta es la primera escena.'}\n"
        f"Escribe la escena {numero} de {ESCENAS}.{final}\n"
        f"Justo después de tu narración ocurre esto, no lo cuentes tú: {paso.idea.format(ps=OBJETOS[objeto])}\n"
        '"lugar": dónde están ahora. Aristóteles viaja: cambia de lugar cuando tenga sentido.\n'
        '"titulo": de 2 a 4 palabras.\n'
        '"narracion": una o dos frases nuevas que dicen a dónde llega Aristóteles o qué busca, '
        "y preparan lo que ocurre. No repitas lo ya contado.\n"
        '"decorado": qué más se ve en ese lugar.'
    )


def _esquema(campos: dict) -> dict:
    return {"type": "object", "properties": campos, "required": list(campos)}


TEXTO = {"type": "string"}


def _esquema_de_escena(paso: Paso) -> dict:
    return _esquema({
        "lugar": {"type": "string", "enum": list(paso.lugares)},
        "momento": {"type": "string", "enum": list(MOMENTOS)},
        "titulo": TEXTO,
        "narracion": TEXTO,
        "decorado": {
            "type": "array", "items": {"type": "string", "enum": list(DECORADO)}, "maxItems": 3,
        },
    })


CANTIDADES_EN_PALABRAS = re.compile(
    r"\b(doble|triple|mitad|docena|par|pareja|ambos|ambas|primer[oa]?|segund[oa]|tercer[oa]?|x)\b"
)


def revisar_texto(texto: str, maximo: int) -> list[str]:
    errores = []
    if not 3 <= len(texto) <= maximo:
        errores.append("texto demasiado corto o demasiado largo")
    if numeros(texto) or CANTIDADES_EN_PALABRAS.search(texto.lower()):
        errores.append("la narración dice una cantidad")
    if re.search(r"[¿?{}<>()\[\]\n]", texto):
        errores.append("la narración tiene una pregunta o signos que no debe")
    return errores


def _personajes(narracion: str, paso: Paso) -> list[str]:
    """Se dibuja a quien aparece en el texto. Aristóteles está siempre."""
    texto = narracion.lower()
    nombrados = [p for p, palabra in
                 (("companero", "compañero"), ("pescador", "pescador"), ("buzo", "buzo"))
                 if palabra in texto and p != paso.personaje]
    obligatorios = ["aristoteles"] + ([paso.personaje] if paso.personaje else [])
    return (obligatorios + nombrados)[:4]


def armar_escena(dada: dict, nombre: str, objeto: str) -> tuple[dict, list[str]]:
    """Revisa una escena escrita por la IA. Devuelve la escena y sus errores."""
    paso = PASOS[nombre]
    titulo, narracion = dada["titulo"].strip().rstrip("."), dada["narracion"].strip()
    if not narracion.endswith((".", "!")):
        narracion += "."
    errores = revisar_texto(titulo, 60) + revisar_texto(narracion, 220)
    personajes = _personajes(narracion, paso)
    if len(personajes) > 3:
        errores.append("más de 3 personajes")
    if (dada["lugar"] not in paso.lugares or dada["momento"] not in MOMENTOS
            or not set(dada["decorado"]) <= set(DECORADO)):
        errores.append("usa una pieza que no existe")
    # Sin repetidos, y sin un templo delante de otro templo.
    decorado = [d for d in dict.fromkeys(dada["decorado"]) if d != dada["lugar"]][:3]
    return {
        "titulo": titulo, "narracion": narracion, "lugar": dada["lugar"],
        "momento": dada["momento"], "personajes": personajes, "decorado": decorado,
        "paso": nombre, "objeto": objeto,
    }, errores


INTENTOS_POR_ESCENA = 3


def _escribir_escena(numero: int, nombre: str, objeto: str, objetivo: str, antes: list[str]) -> dict:
    for _ in range(INTENTOS_POR_ESCENA):
        dada = ia.pedir_json(
            INSTRUCCIONES,
            _pedido_de_escena(numero, PASOS[nombre], objeto, objetivo, antes),
            _esquema_de_escena(PASOS[nombre]),
        )
        escena, errores = armar_escena(dada, nombre, objeto)
        if escena["narracion"] in antes:
            errores.append("repite una escena")
        if not errores:
            return escena
    raise ValueError(f"escena {numero}: {'; '.join(errores)}")


def redactar(tema: str) -> tuple[str, list[dict]]:
    """Pide el título y luego cada escena por separado, contándole a la IA lo anterior.

    Son pedidos cortos: así quien usa un chat no espera a que termine la historia completa.
    """
    nombres = pasos_para(tema)
    objeto = random.choice(list(OBJETOS))
    inicio = ia.pedir_json(
        INSTRUCCIONES, _pedido_inicial(nombres, objeto),
        _esquema({"objetivo": TEXTO, "titulo": TEXTO}),
    )
    titulo = inicio["titulo"].strip().rstrip(".")
    errores = revisar_texto(titulo, 60)
    if errores:
        raise ValueError(f"título: {'; '.join(errores)}")
    escenas: list[dict] = []
    for numero, nombre in enumerate(nombres, start=1):
        antes = [e["narracion"] for e in escenas]
        escenas.append(_escribir_escena(numero, nombre, objeto, inicio["objetivo"], antes))
    return titulo, escenas


def escribir_historia(tema: str) -> list[str]:
    """Pide una historia a la IA y la guarda por revisar. Devuelve los errores, si hubo."""
    try:
        titulo, escenas = redactar(tema)
    except (ValueError, KeyError, TypeError, AttributeError) as error:
        return [str(error)]

    with abrir_conexion() as conexion:
        historia = conexion.execute(
            "INSERT INTO historias (tema, titulo, modelo) VALUES (%s, %s, %s) RETURNING id",
            (tema, titulo, configuracion.ollama_modelo),
        ).fetchone()
        for n, escena in enumerate(escenas, start=1):
            # Las pistas y la explicación son las de la plantilla base que practica lo mismo.
            conexion.execute(
                """INSERT INTO plantillas (tema, nombre, parametros, instrucciones, pistas,
                                           explicacion, requiere_revision, provisional,
                                           historia_id, escena)
                   SELECT tema, %s, %s, '', pistas, explicacion, true, true, %s, %s
                     FROM plantillas WHERE curso_id IS NULL AND historia_id IS NULL AND nombre = %s""",
                (f"historia {historia['id']}, escena {n}", Jsonb(escena), historia["id"], n,
                 PASOS[escena["paso"]].pistas_de),
            )
    return []
