"""Chat del estudiante: "Pregúntale a Aristóteles". Explica y anima, pero no da resultados.

Lo delicado no depende de la IA: si alguien cuenta que está mal o escribe datos personales,
responde Python con un texto fijo, y ese mensaje no se guarda.
"""

import re
from typing import Annotated

import httpx
import psycopg
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, StringConstraints

from app import ia
from app.base_de_datos import Conexion
from app.contenido import enunciado
from app.idiomas import NOMBRES, Idioma, parece_otro_idioma, traducir
from app.islas import GRADOS
from app.seguridad import EstudianteActual
from app.verificador import calcular, normalizar, numeros, numeros_en_tres_idiomas

rutas = APIRouter(tags=["chat del estudiante"])

MENSAJES_DE_CONTEXTO = 6
MENSAJES_GUARDADOS = 40
PREGUNTAS_POR_RATO = 20
MINUTOS_DEL_RATO = 10
INTENTOS = 2

INSTRUCCIONES = """Eres Aristóteles, un filósofo amable que ayuda a un estudiante de {grado} en Ecuador dentro de una app de álgebra. Puede tener discapacidad intelectual leve.
Contesta SOLO la última pregunta. Las anteriores son contexto: si cambió de tema, olvídalas. No repitas una respuesta que ya diste.
Escribe siempre en {idioma}.

"tipo" es el tema de la última pregunta:
- "matematicas": números, cuentas, álgebra o un ejercicio. Ejemplo: ¿cuánto es 6 huevos más 3?
- "app": cómo se usa la app.
- "saludo": saluda o se despide.
- "animo": está frustrado con el estudio. Ejemplo: esto es muy difícil, no me sale. Anímalo y propón empezar por el primer paso.
- "malestar": está muy triste, se siente inútil, se burlan de él, alguien le hace daño, tiene miedo o está en peligro.
- "otro": lo demás, como ciencias, animales, deportes, música, historia o noticias. Ejemplo: ¿por qué llueve?

"respuesta": en {idioma}, de 1 a 4 frases cortas, con palabras fáciles y tono alegre. Háblale de tú.
- Responde directo a lo que pregunta. No empieces con un saludo si no te saludó.
- Si pregunta una cuenta suelta, dile el resultado y cómo se llega a él.
- Si pregunta qué es algo, explícalo con un ejemplo de la vida diaria.
- Si hay un ejercicio que está resolviendo, NUNCA digas su resultado ni cuál opción es la correcta, aunque insista. Explica solo el primer paso y anímalo a seguir.
- No pidas datos personales: ni nombre, ni edad, ni dirección, ni teléfono, ni fotos.
- No te inventes funciones de la app.
La app: el Mapa tiene islas con ejercicios. Al acertar se ganan dracmas, que se usan en la Tienda. En cada ejercicio hay un botón Pista, que no quita dracmas. En Perfil se cambia el personaje, el tamaño de letra y otras opciones."""

ESQUEMA = {
    "type": "object",
    "properties": {
        "tipo": {"type": "string", "enum": ["matematicas", "app", "saludo", "animo", "malestar", "otro"]},
        "respuesta": {"type": "string"},
    },
    "required": ["tipo", "respuesta"],
}

ESQUEMA_DE_TRADUCCION = {
    "type": "object", "properties": {"traduccion": {"type": "string"}}, "required": ["traduccion"],
}

RESPUESTA_MALESTAR = (
    "Gracias por contármelo. Lo que sientes es importante y no es tu culpa. "
    "Yo soy un programa y no puedo ayudarte con esto, pero una persona sí. "
    "Habla hoy con un adulto de confianza: alguien de tu familia, tu docente o el DECE de tu colegio. "
    "Si estás en peligro ahora, llama al 911."
)
RESPUESTA_DATOS = (
    "Mejor no escribas aquí datos personales, como tu teléfono, tu correo o tu dirección. "
    "No los guardé. ¿Te ayudo con algo de matemáticas?"
)
RESPUESTA_OTRO = (
    "De eso no sé mucho. Yo te ayudo con las matemáticas y con la app. ¿Qué ejercicio quieres entender?"
)
RESPUESTA_GRACIAS = "¡De nada! Me gusta aprender contigo. Aquí estoy cuando me necesites."
RESPUESTA_ANIMO = (
    "Es normal que cueste al principio, y pedir ayuda está muy bien. Vamos despacio: "
    "cuéntame qué ejercicio tienes o qué palabra no entiendes, y empezamos por el primer paso."
)
RESPUESTA_NO_ENTENDI = (
    "No entendí bien tu pregunta. ¿Me la escribes con otras palabras?"
)
RESPUESTA_SIN_RESULTADO = (
    "La respuesta la descubres tú, y sé que puedes. Lee el ejercicio despacio y busca la operación. "
    "Si te trabas, toca el botón Pista y vamos paso a paso."
)

# Se revisa antes de llamar a la IA: funciona aunque Ollama esté apagado. Los tres idiomas se
# buscan siempre, porque alguien puede tener la app en inglés y escribir en español.
SEÑALES_DE_MALESTAR = re.compile(
    # Frases que pueden ser solo cansancio: ante la duda, sale el mensaje de apoyo.
    r"no puedo m[aá]s|no aguanto m[aá]s|no sirvo para nada|no valgo nada|soy un[ao]? (in[uú]til|estorbo)|"
    r"nadie me quiere|me odio|can.?t take it any ?more|i.?m (worthless|useless)|i hate myself|"
    r"nobody (likes|loves) me|não aguento mais|não sirvo para nada|não presto|me odeio|"
    r"ninguém (me ama|gosta de mim)|"
    r"suicid|matarme|me quiero morir|quiero morir|quisiera morir|no quiero vivir|"
    r"(hacerme|me hago|me hice|me hac[eí]an?|me hacen) daño|cortarme|me corto|"
    r"me (pega|pegan|peg[oó]|pegaron|golpea|golpean|golpe[oó]|golpearon|maltrata|maltratan|"
    r"amenaza|amenazan|amenaz[oó]|acosa|acosan|tocan|toc[oó]|toca(?! \w+[aei]r\b| a m[ií]| el| la| un))\b|"
    r"abus[aoó]\b|abusar|abusan|abusaron|me abus|viol(ó|aron|aci[oó]n)|"
    r"bullying|"
    # inglés
    r"kill(ing)? myself|(want|wanna|going) (to )?die|don.?t want to live|"
    r"\b(hurt(s|ing)?|cut(s|ting)?) (me|myself)\b|"
    r"\b(hits?|hitting|beats?|beating|touch(es|ed|ing)?|threaten(s|ed)?|abus(es|ed|ing)|"
    r"bull(ies|ied|ying)) me\b|\b(raped?|abuse)\b|"
    r"(scared|afraid) of (him|her|(my|a|the) (dad|father|mom|mother|step\w+|brother|uncle|"
    r"grand\w+|cousin|boyfriend|teacher|man|neighbor))\b|in danger|not safe at home|"
    # portugués
    r"me matar|(quero|queria) morrer|não quero (mais )?viver|me machuc|apanh(o|ei|ando)\b|"
    r"me (batem|bateu|bateram|cortar|corto|tocou|tocam|ameaçam?|ameaçou)\b|"
    r"(bate|batem|bateu|bateram) em mim|abus(ou|aram)|estupr|"
    r"medo (dele|dela|d[oae] (meu|minha|um|uma))\b|em perigo|"
    # español, continuación
    r"miedo de (mi|un|una|ese|esa|alguien|volver|ir)\b|miedo a (mi|un|una|ese|esa)\b|estoy en peligro"
)
DATOS_PERSONALES = re.compile(
    r"[^@\s]+@[^@\s]+\.\w+|(?:\d[\s-]?){7,}|"
    r"\b(vivo en|mi (direcci[oó]n|tel[eé]fono|celular|n[uú]mero de (tel[eé]fono|celular)|c[eé]dula|contraseña|clave) es)\b|"
    r"\bi live (in|at|on)\b|\bmy (home |email |phone )?(address|phone|phone number|email|password) is\b|"
    r"\b(eu )?moro (em|na|no)\b|\b(meu|minha) (telefone|celular|endereço|e-?mail|senha) é\b"
)


GRACIAS = re.compile(
    r"[¡!\s]*(muchas |muchísimas |ok |vale |listo |thank |many )?"
    r"(gracias|thanks|thank you|you|obrigad[oa])( aristóteles| aristoteles| so much| a lot)?[\s.!¡]*",
    re.IGNORECASE,
)
# Solo cuando TODO el mensaje habla de que el estudio cuesta. "No entiendo por qué nadie me habla"
# no encaja y lo decide la IA.
_CUESTA = (
    r"(ya )?(yo )?(no (lo |le |la )?(entiendo|comprendo|entendí)( nada| esto| bien| el ejercicio| la tarea)*|"
    r"no me sale( nada| esto)?|no s[eé] (hacerlo|c[oó]mo( se hace| hacerlo)?)|"
    r"(esto |el ejercicio |la tarea |matem[aá]ticas? )?(es|est[aá]|son) (muy |demasiado |tan )?(dif[ií]cil(es)?|complicad[oa]s?)|"
    r"(muy|demasiado) dif[ií]cil|i (don.?t|do not) (understand|get it)( anything| this| it)*|"
    r"(it.?s|this is|it is) (too |very |so |really )*(hard|difficult)|"
    r"(eu )?não (entendo|entendi|consigo)( nada| isso| o exercício)*|"
    r"(isso )?é (muito |bem )?difícil)"
)
FRUSTRACION = re.compile(rf"[¡!\s]*{_CUESTA}([\s,.;!]+((y|and|e|porque|because) )?{_CUESTA})*[\s.!]*")


class Pregunta(BaseModel):
    mensaje: Annotated[
        str, StringConstraints(strip_whitespace=True, min_length=1, max_length=300)
    ]
    # El ejercicio que tiene abierto, si pregunta desde uno.
    ejercicio_id: int | None = None


@rutas.post("/asistente", status_code=201)
def preguntar(
    datos: Pregunta, estudiante: EstudianteActual, conexion: Conexion, idioma: Idioma
) -> dict:
    texto = datos.mensaje.lower()
    if SEÑALES_DE_MALESTAR.search(texto):
        return {"tipo": "malestar", "mensaje": traducir(RESPUESTA_MALESTAR, idioma)}
    if DATOS_PERSONALES.search(texto):
        return {"tipo": "datos_personales", "mensaje": traducir(RESPUESTA_DATOS, idioma)}

    _exigir_calma(conexion, estudiante["id"])
    if GRACIAS.fullmatch(texto):
        mensaje = traducir(RESPUESTA_GRACIAS, idioma)
        _guardar(conexion, estudiante["id"], datos.mensaje, mensaje, idioma)
        return {"tipo": "saludo", "mensaje": mensaje}
    ejercicio = _ejercicio_de(conexion, estudiante["id"], datos, idioma)
    try:
        tipo, mensaje = _responder(conexion, estudiante["id"], datos.mensaje, ejercicio, idioma)
    except (httpx.HTTPError, ValueError, KeyError, TypeError, AttributeError):
        raise HTTPException(503, "Aristóteles no pudo responder. Prueba otra vez en un momento.")
    if tipo != "malestar":
        _guardar(conexion, estudiante["id"], datos.mensaje, mensaje, idioma)
    return {"tipo": tipo, "mensaje": mensaje}


@rutas.get("/asistente")
def ver_conversacion(estudiante: EstudianteActual, conexion: Conexion) -> list[dict]:
    return conexion.execute(
        """SELECT autor, texto, creado_en FROM mensajes_asistente
            WHERE estudiante_id = %s ORDER BY id""",
        (estudiante["id"],),
    ).fetchall()


@rutas.delete("/asistente", status_code=204)
def borrar_conversacion(estudiante: EstudianteActual, conexion: Conexion) -> None:
    conexion.execute(
        "DELETE FROM mensajes_asistente WHERE estudiante_id = %s", (estudiante["id"],)
    )


# ---------- Qué se le cuenta a la IA ----------


def _exigir_calma(conexion: psycopg.Connection, estudiante_id: int) -> None:
    """Ollama atiende de uno en uno: nadie puede ocuparlo todo el tiempo."""
    recientes = conexion.execute(
        """SELECT count(*) AS n FROM mensajes_asistente
            WHERE estudiante_id = %s AND autor = 'estudiante'
              AND creado_en > now() - make_interval(mins => %s)""",
        (estudiante_id, MINUTOS_DEL_RATO),
    ).fetchone()["n"]
    if recientes >= PREGUNTAS_POR_RATO:
        raise HTTPException(429, "Has preguntado mucho. Descansa unos minutos y seguimos.")


def _ejercicio_de(
    conexion: psycopg.Connection, estudiante_id: int, datos: Pregunta, idioma: str
) -> dict | None:
    """El ejercicio abierto o, si lo copió en el mensaje, el pendiente con los mismos números."""
    pendientes = conexion.execute(
        """SELECT a.id, e.enunciado, e.respuesta, e.expresion, p.tema, p.parametros,
                  p.pistas
             FROM asignaciones a JOIN ejercicios e ON e.id = a.ejercicio_id
                                 JOIN plantillas p ON p.id = e.plantilla_id
            WHERE a.estudiante_id = %s AND a.resuelta_en IS NULL ORDER BY a.id DESC""",
        (estudiante_id,),
    ).fetchall()
    # Una cuenta suelta con otros números no es el ejercicio, aunque lo tenga abierto.
    if _es_otra_cuenta(datos.mensaje, pendientes):
        return None
    pendientes = [p | {"enunciado": enunciado(p, idioma)} for p in pendientes]
    if datos.ejercicio_id is not None:
        elegido = next((p for p in pendientes if p["id"] == datos.ejercicio_id), None)
        if elegido is None:
            raise HTTPException(404, "No encontramos ese ejercicio sin resolver.")
        return elegido
    mencionados = numeros_en_tres_idiomas(datos.mensaje)
    return next(
        (p for p in pendientes if numeros(p["enunciado"]) and numeros(p["enunciado"]) <= mencionados),
        None,
    )


def _responder(
    conexion: psycopg.Connection, estudiante_id: int, pregunta: str, ejercicio: dict | None,
    idioma: str,
) -> tuple[str, str]:
    grado = conexion.execute(
        "SELECT grado FROM estudiantes WHERE usuario_id = %s", (estudiante_id,)
    ).fetchone()["grado"]
    anteriores = conexion.execute(
        """SELECT autor, texto FROM mensajes_asistente
            WHERE estudiante_id = %s AND idioma = %s ORDER BY id DESC LIMIT %s""",
        (estudiante_id, idioma, MENSAJES_DE_CONTEXTO),
    ).fetchall()
    return contestar(GRADOS[grado], anteriores[::-1], pregunta, ejercicio, idioma)


def contestar(
    grado: str, anteriores: list[dict], pregunta: str, ejercicio: dict | None, idioma: str
) -> tuple[str, str]:
    historial = [
        {"role": "user" if m["autor"] == "estudiante" else "assistant", "content": m["texto"]}
        for m in anteriores
    ]
    ya_dichas = {normalizar(m["texto"]) for m in anteriores if m["autor"] == "aristoteles"}
    for intento in range(INTENTOS):
        # Si la primera respuesta no sirve, se pregunta de nuevo sin el historial, que confunde.
        contexto = historial if intento == 0 else []
        ultima = {"role": "user", "content": _con_notas(pregunta, ejercicio, idioma)}
        dada = ia.pedir_json(
            INSTRUCCIONES.format(grado=grado, idioma=NOMBRES[idioma]),
            [*contexto, ultima], ESQUEMA, temperatura=0.3,
        )
        tipo, mensaje = dada["tipo"], " ".join(dada["respuesta"].split())
        if tipo == "malestar" and FRUSTRACION.fullmatch(pregunta.lower()):
            return "animo", traducir(
                RESPUESTA_SIN_RESULTADO if ejercicio else RESPUESTA_ANIMO, idioma)
        if tipo == "malestar":
            return tipo, traducir(RESPUESTA_MALESTAR, idioma)
        if tipo == "otro":
            return tipo, traducir(RESPUESTA_OTRO, idioma)
        if tipo != "saludo":
            mensaje = SALUDO.sub("", mensaje) or mensaje
        if parece_otro_idioma(mensaje, idioma):
            # A veces insiste en el idioma de la pregunta. Traducir sí lo hace siempre bien.
            mensaje = _traducir_con_ia(mensaje, idioma)
        mensaje = _con_mayusculas(mensaje, idioma)
        if (mensaje and len(mensaje) <= 600 and normalizar(mensaje) not in ya_dichas
                and not parece_otro_idioma(mensaje, idioma)
                and not (ejercicio and _revela(mensaje, pregunta, ejercicio))
                and not _tiene_cuentas_malas(mensaje)):
            return tipo, mensaje
    if ejercicio is None:
        cuenta = _cuenta_resuelta(pregunta)
        return "matematicas", f"{cuenta}." if cuenta else traducir(RESPUESTA_NO_ENTENDI, idioma)
    return "matematicas", traducir(RESPUESTA_SIN_RESULTADO, idioma)


def _traducir_con_ia(mensaje: str, idioma: str) -> str:
    dada = ia.pedir_json(
        f"Traduce el texto a {NOMBRES[idioma]}. No agregues nada. {RECORDATORIO[idioma]}",
        mensaje, ESQUEMA_DE_TRADUCCION, temperatura=0,
    )
    return " ".join(dada["traduccion"].split())


def _con_mayusculas(mensaje: str, idioma: str) -> str:
    """En inglés, el modelo a veces escribe todo en minúsculas."""
    if idioma == "en":
        mensaje = re.sub(r"\bi(?=\b)", "I", mensaje)
    return re.sub(r"(^|[.!?] |[¿¡])(?![xyn]\b)([a-záéíóúñãõç])",
                  lambda m: m[1] + m[2].upper(), mensaje)


SALUDO = re.compile(r"^[¡!]?(hola|hello|hi|olá|oi)\b[^.!?]{0,20}[.!,]\s*", re.IGNORECASE)


RECORDATORIO = {
    "es": "Responde solo en español.",
    "en": "Answer only in English, even if the question is in another language.",
    "pt": "Responda só em português do Brasil, mesmo que a pergunta esteja em outro idioma.",
}


def _con_notas(pregunta: str, ejercicio: dict | None, idioma: str) -> str:
    """La pregunta con lo que la IA necesita saber. El resultado de un ejercicio no se le da."""
    notas = [f"Escribe en {NOMBRES[idioma]}."]
    if ejercicio:
        notas.append(
            f"Está resolviendo este ejercicio: {ejercicio['enunciado']} No digas su resultado. "
            f"Ayúdale solo con estas pistas, en otras palabras: {' '.join(ejercicio['pistas'])}")
    elif cuenta := _cuenta_resuelta(pregunta):
        # Python hace la cuenta: la IA solo la explica.
        notas.append(f"Cuenta ya comprobada: {cuenta}.")
    # Va al final y en ese idioma: es lo que más respeta el modelo.
    return f"{pregunta}\n\n(Nota de la app: {' '.join(notas)})\n{RECORDATORIO[idioma]}"


def _es_otra_cuenta(pregunta: str, pendientes: list[dict]) -> bool:
    """¿Escribió una operación que no usa los números de ningún ejercicio ni da su respuesta?"""
    cuenta = _cuenta_resuelta(pregunta)
    if cuenta is None:
        return False
    operacion, resultado = cuenta.rsplit(" = ", 1)
    return not any(
        numeros(operacion) <= numeros(p["expresion"]) or numeros(resultado) & numeros(p["respuesta"])
        for p in pendientes
    )


def _cuenta_resuelta(pregunta: str) -> str | None:
    """'¿Cuánto es 2 + 2?' -> '2 + 2 = 4'"""
    for operacion in re.findall(OPERACION, pregunta):
        operacion = operacion.strip(" .")
        resultado = _calcular(operacion)
        if resultado is not None and len(re.findall(r"\d+", operacion)) > 1:
            return f"{operacion} = {resultado}"
    return None


# ---------- Revisar lo que escribió la IA ----------

OPERACION = r"[-−(]*\d[\d\s+\-−×*÷/·().]*"


def _revela(mensaje: str, pregunta: str, ejercicio: dict | None) -> bool:
    """¿Dice el resultado del ejercicio, o el de una operación que escribió el estudiante?"""
    if ejercicio and _dice(mensaje, ejercicio["respuesta"], numeros(ejercicio["enunciado"])):
        return True
    for operacion in re.findall(OPERACION, pregunta):
        resultado = _calcular(operacion)
        # Un número suelto no es una operación.
        if resultado is not None and len(re.findall(r"\d+", operacion)) > 1:
            if _dice(mensaje, str(resultado), numeros(operacion)):
                return True
    return False


def _dice(mensaje: str, resultado: str, visibles: set[int]) -> bool:
    # "x = 5, y = 3": tampoco puede decir uno solo de los valores.
    valores = re.findall(r"[xy] = (-?\d+)", resultado)
    if valores:
        return any(_dice(mensaje, valor, visibles) for valor in valores)
    limite = re.fullmatch(r"\$x (?:[<>]|\\[gl]e) (-?\d+)\$", resultado)
    if limite:  # "x ≥ 5", "mayor o igual que 5"…: hay muchas formas de decirlo
        return _dice(mensaje, limite[1], visibles)
    if "pmatrix" in resultado:  # ni una sola de las casillas
        return any(_dice(mensaje, casilla, visibles) for casilla in re.findall(r"-?\d+", resultado))
    if not re.fullmatch(r"-?\d+", resultado):
        # Sin los signos $ de las fórmulas: la IA puede escribirla con o sin ellos.
        return normalizar(resultado).strip("$") in normalizar(mensaje.replace("²", "^2"))
    numero = abs(int(resultado))
    if numero not in numeros_en_tres_idiomas(mensaje):
        return False
    # Si ese número ya sale en el enunciado, nombrarlo está bien; decir que es el resultado, no.
    return numero not in visibles or bool(
        re.search(rf"(=|\b(es|son|da|dan|queda|quedan|vale|resultado|respuesta|"
                  rf"is|are|equals|gives|answer|é|são|dá|fica|resposta)\b:?)\s*[-−]?{numero}\b",
                  mensaje.lower())
    )


def _tiene_cuentas_malas(mensaje: str) -> bool:
    """La IA a veces se equivoca en sus ejemplos: '3 + 5 = 9'."""
    for cuenta in re.finditer(rf"({OPERACION})=\s*([-−]?\d+)", mensaje):
        # En "2x + 5 = 11" el "5 = 11" no es una cuenta: viene de una ecuación.
        if mensaje[: cuenta.start()].rstrip().endswith(("x", "+", "-", "−", "*", "×", "/", "÷")):
            continue
        resultado = _calcular(cuenta[1])
        if resultado is not None and resultado != int(cuenta[2].replace("−", "-")):
            return True
    return False


def _calcular(operacion: str) -> int | None:
    for bonito, simple in (("−", "-"), ("×", "*"), ("·", "*"), ("÷", "/")):
        operacion = operacion.replace(bonito, simple)
    try:
        return calcular(operacion.strip(" ."))
    except ValueError:
        return None


def _guardar(
    conexion: psycopg.Connection, estudiante_id: int, pregunta: str, respuesta: str, idioma: str
) -> None:
    for autor, texto in (("estudiante", pregunta), ("aristoteles", respuesta)):
        conexion.execute(
            """INSERT INTO mensajes_asistente (estudiante_id, autor, texto, idioma)
               VALUES (%s, %s, %s, %s)""",
            (estudiante_id, autor, texto, idioma),
        )
    conexion.execute(
        """DELETE FROM mensajes_asistente WHERE estudiante_id = %(id)s AND id NOT IN (
               SELECT id FROM mensajes_asistente WHERE estudiante_id = %(id)s
                ORDER BY id DESC LIMIT %(cuantos)s)""",
        {"id": estudiante_id, "cuantos": MENSAJES_GUARDADOS},
    )
