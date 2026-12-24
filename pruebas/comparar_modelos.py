"""Fase 2: cada modelo inventa ejercicios de Enteros y SymPy revisa las respuestas.

Ejemplo: python comparar_modelos.py qwen3:1.7b qwen3:8b --por-plantilla 10
"""

import argparse
import json
import random
import re
import statistics
import time
from pathlib import Path

import httpx

from verificador import normalizar, verificar

RESULTADOS = Path(__file__).parent / "resultados"

# Estructura provisional: la definitiva la define el ingeniero.
PLANTILLAS = [
    {"nombre": "suma", "operaciones": "+", "maximo": 10,
     "pedido": "una suma de dos números enteros entre -10 y 10, con al menos un negativo"},
    {"nombre": "resta", "operaciones": "-", "maximo": 10,
     "pedido": "una resta de dos números enteros entre -10 y 10, con al menos un negativo"},
    {"nombre": "multiplicacion", "operaciones": "*", "maximo": 10,
     "pedido": "una multiplicación de dos números enteros entre -10 y 10, con al menos un negativo"},
    {"nombre": "division", "operaciones": "/", "maximo": 100,
     "pedido": "una división exacta de dos números enteros, con al menos un negativo; "
               "el dividendo entre -100 y 100 y el divisor entre -10 y 10"},
    {"nombre": "problema", "operaciones": "+", "maximo": 20,
     "pedido": "un problema corto de la vida diaria (temperatura, dinero, pisos de un edificio o "
               "nivel del mar) que se resuelva con una suma de dos enteros entre -20 y 20, uno negativo"},
]

INSTRUCCIONES = """Eres Aristóteles, un profesor amable de matemáticas de 8.º EGB en Ecuador.
Creas ejercicios para estudiantes con discapacidad intelectual leve.
Reglas:
- Escribe en español, con frases cortas y palabras fáciles.
- "expresion": solo números, + - * / y paréntesis. Los negativos que van segundos llevan paréntesis: 3 + (-5).
- "enunciado": la pregunta para el estudiante, con los mismos números de la expresión y sin dar la respuesta.
- Si hay dinero, usa dólares.
- "respuesta": el resultado exacto, un número entero.
- "opciones": 4 números enteros distintos; uno es la respuesta.
- "pista": una ayuda que no dice la respuesta.
- "explicacion": cómo se resuelve, en 2 frases como máximo."""

# Ollama obliga al modelo a responder con esta forma exacta (parámetro "format").
# La expresión va primero para que el modelo calcule sobre algo ya escrito.
ESQUEMA = {
    "type": "object",
    "properties": {
        "expresion": {"type": "string"},
        "enunciado": {"type": "string"},
        "respuesta": {"type": "integer"},
        "opciones": {"type": "array", "items": {"type": "integer"}, "minItems": 4, "maxItems": 4},
        "pista": {"type": "string"},
        "explicacion": {"type": "string"},
    },
    "required": ["expresion", "enunciado", "respuesta", "opciones", "pista", "explicacion"],
}


def sortear(plantilla, cantidad):
    """Elige expresiones distintas con Python, para el modo --numeros-dados."""
    azar = random.Random(7)  # semilla fija: todos los modelos reciben los mismos números
    elegidas = []
    while len(elegidas) < cantidad:
        tope = 10 if plantilla["maximo"] == 100 else plantilla["maximo"]
        a, b = (azar.choice([n for n in range(-tope, tope + 1) if n]) for _ in range(2))
        if plantilla["nombre"] == "division":
            a *= b  # así la división siempre es exacta
        if (a > 0 and b > 0) or (plantilla["nombre"] == "problema" and a * b > 0):
            continue
        expresion = f"{a} {plantilla['operaciones']} " + (f"({b})" if b < 0 else str(b))
        if expresion not in elegidas:
            elegidas.append(expresion)
    return elegidas


def preguntar(cliente, modelo, mensaje, semilla, cpu):
    opciones = {"temperature": 0.8, "seed": semilla, "num_ctx": 2048, "num_predict": 600}
    if cpu:
        opciones["num_gpu"] = 0  # 0 capas en la gráfica = todo en el procesador
    respuesta = cliente.post("/api/chat", json={
        "model": modelo, "stream": False, "think": False, "format": ESQUEMA,
        "keep_alive": "10m", "options": opciones,
        "messages": [{"role": "system", "content": INSTRUCCIONES},
                     {"role": "user", "content": mensaje}],
    })
    if respuesta.is_error:
        raise RuntimeError(f"Ollama respondió {respuesta.status_code}: {respuesta.text}")
    return respuesta.json()


def probar(cliente, modelo, cantidad, cpu, numeros_dados):
    # La primera llamada carga el modelo en memoria; no cuenta para los tiempos.
    preguntar(cliente, modelo, "Crea una suma de enteros.", 0, cpu)
    cargado = next(m for m in cliente.get("/api/ps").json()["models"] if m["name"] == modelo)
    en_grafica = round(100 * cargado["size_vram"] / cargado["size"])
    filas = []
    for plantilla in PLANTILLAS:
        usadas = []
        pedidas = sortear(plantilla, cantidad) if numeros_dados else [None] * cantidad
        for i in range(cantidad):
            mensaje = f"Crea {plantilla['pedido']}."
            if pedidas[i]:
                mensaje += f" La expresión debe ser exactamente: {pedidas[i]}"
            elif usadas:
                mensaje += " No repitas estas expresiones: " + "; ".join(usadas)
            inicio = time.perf_counter()
            datos = preguntar(cliente, modelo, mensaje, 1000 + i, cpu)
            fila = {"modelo": modelo, "plantilla": plantilla["nombre"],
                    "segundos": round(time.perf_counter() - inicio, 2),
                    "tokens": datos["eval_count"],
                    "tokens_por_segundo": round(datos["eval_count"] / datos["eval_duration"] * 1e9, 1)}
            try:
                ejercicio = json.loads(datos["message"]["content"])
                fila |= {"ejercicio": ejercicio, **verificar(ejercicio, plantilla, pedidas[i])}
                # Sin espacios ni paréntesis: "3 + (-5)" y "3+(-5)" son el mismo ejercicio.
                clave = re.sub(r"[ ()]", "", normalizar(ejercicio["expresion"]))
                fila["repetido"] = clave in [re.sub(r"[ ()]", "", normalizar(u)) for u in usadas]
                usadas.append(ejercicio["expresion"])
            except (ValueError, KeyError, TypeError) as error:
                fila |= {"ejercicio": datos["message"]["content"], "correcta": None,
                         "errores": [f"JSON inválido: {error}"], "avisos": [], "repetido": False}
            filas.append(fila)
        print(f"  {modelo} · {plantilla['nombre']}: "
              f"{sum(not f['errores'] for f in filas[-cantidad:])}/{cantidad} sin errores")
    cliente.post("/api/generate", json={"model": modelo, "keep_alive": 0})  # libera la memoria
    return {"modelo": modelo, "cpu": cpu, "numeros_dados": numeros_dados,
            "porcentaje_en_grafica": en_grafica, "ejercicios": filas}


def resumir(prueba):
    filas = prueba["ejercicios"]
    total = len(filas)
    buenos = [f for f in filas if not f["errores"]]
    utiles = [f for f in buenos if not f["avisos"] and not f["repetido"]]
    segundos = sum(f["segundos"] for f in filas)
    return {
        "Modelo": prueba["modelo"] + (" (CPU)" if prueba["cpu"] else "")
                  + (" (números dados)" if prueba["numeros_dados"] else ""),
        "En gráfica": f"{prueba['porcentaje_en_grafica']} %",
        "Respuesta correcta": f"{sum(f['correcta'] is not None and f['ejercicio']['respuesta'] == f['correcta'] for f in filas)}/{total}",
        "Pasa todo SymPy": f"{len(buenos)}/{total}",
        "Repetidos": sum(f["repetido"] for f in filas),
        "Aprovechables": f"{len(utiles)}/{total}",
        "Segundos (mediana)": round(statistics.median(f["segundos"] for f in filas), 1),
        "Segundos por aprovechable": round(segundos / len(utiles), 1) if utiles else "-",
        "Tokens/s": round(statistics.median(f["tokens_por_segundo"] for f in filas), 1),
    }


def releer(archivo):
    """Vuelve a revisar un resultado guardado, sin llamar otra vez a la IA."""
    prueba = json.loads(archivo.read_text(encoding="utf-8"))
    por_plantilla = len(prueba["ejercicios"]) // len(PLANTILLAS)
    for p, plantilla in enumerate(PLANTILLAS):
        pedidas = sortear(plantilla, por_plantilla) if prueba["numeros_dados"] else [None] * por_plantilla
        for i, pedida in enumerate(pedidas):
            fila = prueba["ejercicios"][p * por_plantilla + i]
            if isinstance(fila["ejercicio"], dict):
                fila |= verificar(fila["ejercicio"], plantilla, pedida)
    return prueba


def imprimir_tabla(resumenes):
    titulos = list(resumenes[0])
    print("\n| " + " | ".join(titulos) + " |\n|" + " --- |" * len(titulos))
    for r in resumenes:
        print("| " + " | ".join(str(r[t]) for t in titulos) + " |")


def main():
    lector = argparse.ArgumentParser()
    lector.add_argument("modelos", nargs="*", help="si no pones ninguno, resume lo ya guardado")
    lector.add_argument("--por-plantilla", type=int, default=10)
    lector.add_argument("--cpu", action="store_true", help="no usar la tarjeta gráfica")
    lector.add_argument("--numeros-dados", action="store_true",
                        help="el backend elige los números y la IA solo redacta")
    lector.add_argument("--url", default="http://ollama:11434")
    args = lector.parse_args()

    RESULTADOS.mkdir(exist_ok=True)
    if not args.modelos:
        archivos = [a for a in sorted(RESULTADOS.glob("*.json")) if not a.name.startswith("dibujos_")]
        if archivos:
            imprimir_tabla([resumir(releer(a)) for a in archivos])
        return
    resumenes = []
    with httpx.Client(base_url=args.url, timeout=900) as cliente:
        for modelo in args.modelos:
            print(f"Probando {modelo}...")
            try:
                prueba = probar(cliente, modelo, args.por_plantilla, args.cpu, args.numeros_dados)
            except (RuntimeError, httpx.HTTPError) as error:
                print(f"  NO SE PUDO: {error}")
                continue
            nombre = modelo.replace(":", "_") + ("_cpu" if args.cpu else "") + ("_dados" if args.numeros_dados else "")
            (RESULTADOS / f"{nombre}.json").write_text(
                json.dumps(prueba, ensure_ascii=False, indent=2), encoding="utf-8")
            resumenes.append(resumir(prueba))
    if resumenes:
        imprimir_tabla(resumenes)


if __name__ == "__main__":
    main()
