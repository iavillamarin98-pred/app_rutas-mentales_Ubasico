"""Fase 2: ¿el mismo modelo que crea ejercicios puede describir un dibujo sencillo?

Prueba dos formas: que escriba el dibujo completo (SVG) o que solo llene los datos
de una escena, que después dibujaría la app.
Ejemplo: python dibujos.py qwen3:8b
"""

import argparse
import json
import xml.etree.ElementTree as ET
from pathlib import Path

import httpx

from verificador import calcular

RESULTADOS = Path(__file__).parent / "resultados"

# (enunciado, expresión, tipo de dibujo que le corresponde)
CASOS = [
    ("La temperatura es de -4 grados. Sube 6 grados. ¿Qué temperatura hay ahora?", "-4 + 6", "termometro"),
    ("Estás en el piso 3. El ascensor baja 5 pisos. ¿A qué piso llegas?", "3 + (-5)", "ascensor"),
    ("Un buzo está a 2 metros bajo el agua. Baja 3 metros más. ¿Dónde está?", "-2 + (-3)", "mar"),
]

ESCENA = {
    "type": "object",
    "properties": {
        "tipo": {"type": "string", "enum": ["termometro", "ascensor", "mar", "recta"]},
        "inicio": {"type": "integer"},
        "cambio": {"type": "integer"},
        "descripcion": {"type": "string"},
    },
    "required": ["tipo", "inicio", "cambio", "descripcion"],
}
SVG = {"type": "object", "properties": {"svg": {"type": "string"}}, "required": ["svg"]}

PEDIDOS = {
    "escena": (ESCENA, "Describe el dibujo de este ejercicio de números enteros. inicio: el número donde "
                       "empieza. cambio: positivo si sube, negativo si baja. descripcion: el dibujo en una "
                       "frase fácil, sin decir el resultado. Ejercicio: "),
    "svg": (SVG, "Dibuja este ejercicio como un SVG sencillo de 300x300, con los números escritos y sin "
                 "mostrar el resultado. Escribe el SVG completo, de <svg xmlns=\"http://www.w3.org/2000/svg\"> "
                 "hasta </svg>. Ejercicio: "),
}


def revisar(forma, contenido, expresion, tipo):
    """Devuelve la lista de problemas; vacía si el dibujo se puede usar."""
    if forma == "svg":
        try:
            raiz = ET.fromstring(contenido["svg"])
        except ET.ParseError as error:
            return [f"SVG roto: {error}"]
        return [] if raiz.tag.endswith("svg") else ["no es un SVG"]
    problemas = []
    # Con el inicio y el cambio, la suma debe dar lo mismo que calcula SymPy.
    inicio = int(expresion.split(" + ")[0])
    if contenido["inicio"] != inicio or contenido["inicio"] + contenido["cambio"] != calcular(expresion):
        problemas.append("las cantidades no son las del ejercicio")
    if contenido["tipo"] != tipo:
        problemas.append("tipo de dibujo equivocado")
    return problemas


def main():
    lector = argparse.ArgumentParser()
    lector.add_argument("modelos", nargs="+")
    lector.add_argument("--url", default="http://ollama:11434")
    args = lector.parse_args()
    RESULTADOS.mkdir(exist_ok=True)

    with httpx.Client(base_url=args.url, timeout=900) as cliente:
        for modelo in args.modelos:
            salida = []
            for forma, (esquema, pedido) in PEDIDOS.items():
                for enunciado, expresion, tipo in CASOS:
                    respuesta = cliente.post("/api/chat", json={
                        "model": modelo, "stream": False, "think": False, "format": esquema,
                        "options": {"temperature": 0.3, "seed": 1, "num_ctx": 2048, "num_predict": 1200},
                        "messages": [{"role": "user", "content": pedido + enunciado}],
                    })
                    respuesta.raise_for_status()
                    datos = respuesta.json()
                    try:
                        contenido = json.loads(datos["message"]["content"])
                        problemas = revisar(forma, contenido, expresion, tipo)
                    except ValueError:
                        contenido, problemas = {}, ["JSON cortado o inválido"]
                    segundos = round(datos["total_duration"] / 1e9, 1)
                    print(f"{modelo} · {forma} · {expresion}: {problemas or 'bien'} ({segundos} s)")
                    salida.append({"forma": forma, "enunciado": enunciado, "expresion": expresion,
                                   "segundos": segundos, "problemas": problemas, **contenido})
            (RESULTADOS / f"dibujos_{modelo.replace(':', '_')}.json").write_text(
                json.dumps(salida, ensure_ascii=False, indent=2), encoding="utf-8")
            cliente.post("/api/generate", json={"model": modelo, "keep_alive": 0})


if __name__ == "__main__":
    main()
