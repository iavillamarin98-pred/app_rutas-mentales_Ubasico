# Pruebas de modelos (fase 2)

Cada modelo de Ollama inventa ejercicios de Enteros y SymPy revisa las respuestas.
Esta carpeta es solo para comparar: la app y el backend no la usan.

| Archivo | Qué hace |
| --- | --- |
| `comparar_modelos.py` | Pide ejercicios a cada modelo, mide el tiempo y arma la tabla |
| `verificador.py` | Revisa cada ejercicio con SymPy |
| `dibujos.py` | Prueba si el modelo puede describir un dibujo sencillo |
| `resultados/` | Todo lo que respondió cada modelo, en JSON |

## Cómo repetir la prueba

En PowerShell, desde la carpeta `aristoteles` y con Docker abierto:

1. Construye el contenedor de pruebas (solo la primera vez):

   ```powershell
   docker build -t aristoteles-pruebas ./pruebas
   ```

2. Descarga el modelo que quieras probar, si no lo tienes:

   ```powershell
   docker compose exec ollama ollama pull qwen3:8b
   ```

3. Compara (puedes poner varios modelos separados por espacios):

   ```powershell
   docker run --rm --network aristoteles_default -v "${PWD}/pruebas:/pruebas" aristoteles-pruebas qwen3:8b --numeros-dados
   ```

Opciones: `--numeros-dados` (Python elige los números y la IA redacta), `--cpu` (sin tarjeta
gráfica) y `--por-plantilla 2` (menos ejercicios). Sin ningún modelo, solo muestra la tabla
de lo ya guardado. Repetir una prueba reemplaza el resultado anterior de ese modelo.

Dibujos:

```powershell
docker run --rm --network aristoteles_default -v "${PWD}/pruebas:/pruebas" --entrypoint python aristoteles-pruebas -u dibujos.py qwen3:8b
```

## Resultados del 24 de diciembre de 2026

Laptop con RTX 4050 de 6 GB. "Aprovechables" son los que pasan SymPy, no se repiten y tienen
en el enunciado los mismos números que en la expresión. No garantiza que la historia tenga sentido:
eso hay que leerlo. Las filas de CPU tienen solo 10 ejercicios y las de `phi4`, 20.

| Modelo | En gráfica | Respuesta correcta | Pasa todo SymPy | Repetidos | Aprovechables | Segundos (mediana) | Segundos por aprovechable | Tokens/s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| phi4-mini:latest | 100 % | 45/50 | 23/50 | 8 | 17/50 | 1.7 | 5.9 | 63.5 |
| phi4-mini:latest (CPU) (números dados) | 0 % | 9/10 | 4/10 | 0 | 4/10 | 8.8 | 21.5 | 13.0 |
| phi4-mini:latest (números dados) | 100 % | 49/50 | 22/50 | 0 | 22/50 | 1.7 | 4.0 | 63.3 |
| phi4:latest | 43 % | 20/20 | 16/20 | 0 | 14/20 | 28.8 | 41.8 | 4.6 |
| phi4:latest (números dados) | 43 % | 20/20 | 20/20 | 0 | 20/20 | 27.5 | 28.4 | 4.6 |
| qwen2-math:7b | 87 % | 46/50 | 36/50 | 17 | 19/50 | 4.6 | 12.0 | 29.7 |
| qwen2-math:7b (CPU) (números dados) | 0 % | 10/10 | 10/10 | 0 | 9/10 | 13.6 | 15.6 | 9.2 |
| qwen2-math:7b (números dados) | 87 % | 50/50 | 44/50 | 0 | 42/50 | 4.5 | 5.5 | 29.6 |
| qwen3.5:4b | 100 % | 49/50 | 48/50 | 0 | 41/50 | 2.5 | 3.1 | 54.8 |
| qwen3.5:4b (CPU) (números dados) | 0 % | 10/10 | 10/10 | 0 | 9/10 | 12.7 | 14.3 | 11.9 |
| qwen3.5:4b (números dados) | 100 % | 50/50 | 50/50 | 0 | 46/50 | 2.5 | 2.8 | 53.9 |
| qwen3:1.7b | 100 % | 47/50 | 43/50 | 27 | 18/50 | 1.9 | 5.2 | 73.3 |
| qwen3:1.7b (CPU) (números dados) | 0 % | 8/10 | 8/10 | 0 | 7/10 | 12.2 | 18.4 | 11.4 |
| qwen3:1.7b (números dados) | 100 % | 41/50 | 41/50 | 0 | 39/50 | 1.9 | 2.4 | 73.5 |
| qwen3:8b | 72 % | 49/50 | 46/50 | 2 | 45/50 | 10.8 | 12.1 | 10.8 |
| qwen3:8b (CPU) (números dados) | 0 % | 10/10 | 10/10 | 0 | 10/10 | 17.6 | 18.7 | 6.5 |
| qwen3:8b (números dados) | 72 % | 50/50 | 50/50 | 0 | 50/50 | 11.2 | 11.7 | 10.9 |

Los ejercicios no usan todavía la estructura base del ingeniero: las plantillas son provisionales.
