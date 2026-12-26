# Aristóteles y el Mundo Algebraico

App para practicar álgebra, de 8.º EGB a 3.º de bachillerato, con ejercicios creados por una IA local.

| Si quieres | Lee |
| --- | --- |
| Encender el proyecto en tu laptop | Esta guía |
| Saber qué está hecho y por dónde seguir | [CONTINUAR.md](CONTINUAR.md) |
| Llevarlo al miniservidor Ubuntu | [SERVIDOR.md](SERVIDOR.md) |
| Ejecutar la app en el emulador o en un celular | [app/README.md](app/README.md) |
| Entender el backend, parte por parte | [backend/README.md](backend/README.md) |

Esta guía levanta tres servicios en tu laptop con Windows 11: la base de datos (PostgreSQL), la IA (Ollama) y el backend (FastAPI). Los tres funcionan dentro de Docker, así que no instalas PostgreSQL, Python ni Ollama en Windows.

## Qué hay en cada carpeta

```
app_rutas-mentales_Ubasico/
├── docker-compose.yml       Define los tres servicios y cómo se conectan
├── docker-compose.gpu.yml   Opcional: permite usar una gráfica NVIDIA
├── .env.example             Plantilla de configuración, sin claves reales
├── backend/                 El backend (Python y FastAPI) y sus pruebas
├── app/                     La app del estudiante y del tutor (Flutter)
└── pruebas/                 Comparación de los modelos de IA
```

## Paso 1. Instalar Docker Desktop

1. Abre PowerShell y ejecuta `wsl --version`. Si dice que WSL no está instalado, ejecuta `wsl --install` y reinicia la laptop.
2. Descarga Docker Desktop desde <https://docs.docker.com/desktop/setup/install/windows-install/> e instálalo. Si pregunta, elige **Use WSL 2 instead of Hyper-V**.
3. Abre Docker Desktop y espera a que indique que el motor está en marcha (*Engine running*).
4. En PowerShell, comprueba que responde:

   ```powershell
   docker compose version
   ```

Docker pide 8 GB de RAM como mínimo. Deja unos 15 GB libres en el disco: la imagen de Ollama ocupa casi 9 GB. Si Docker avisa que falta la virtualización, se activa en la BIOS de la laptop.

## Paso 2. Descargar el proyecto

Necesitas [Git](https://git-scm.com/downloads/win). Evita las carpetas que sincroniza OneDrive, porque puede bloquear archivos mientras trabajas.

```powershell
cd C:\
git clone https://github.com/iavillamarin98-pred/app_rutas-mentales_Ubasico.git
cd app_rutas-mentales_Ubasico
```

Todos los comandos siguientes se ejecutan desde esa carpeta.

## Paso 3. Crear tu archivo .env

```powershell
Copy-Item .env.example .env
notepad .env
```

Cambia `CAMBIA_ESTA_CLAVE` por una contraseña tuya, **solo con letras y números**, y guarda. Lo demás puede quedarse igual.

El `.env` es de cada computadora y no se sube a GitHub. No le pidas el suyo a tu compañero: tiene sus claves. Sin `SMTP_USUARIO` ni `SMTP_CLAVE` la app funciona igual, pero el código para registrarse no llega al correo. Lo ves con:

```powershell
docker compose logs --tail 20 backend
```

Para enviar correos de verdad, sigue la parte 10 de [backend/README.md](backend/README.md).

Hazlo antes del paso 4: PostgreSQL guarda la contraseña la primera vez que arranca. Cambiarla después en el `.env` no la cambia en la base de datos.

## Paso 4. Levantar los servicios

```powershell
docker compose up -d --build
```

- `up` crea y arranca los servicios.
- `-d` los deja funcionando en segundo plano.
- `--build` construye el backend con tu código actual.

La primera vez descarga varios gigabytes. Al terminar, mira el estado:

```powershell
docker compose ps
```

Deben aparecer `backend`, `db` y `ollama`, los tres con estado `Up`.

## Paso 5. Descargar el modelo

```powershell
docker compose exec ollama ollama pull qwen3:8b
```

`exec ollama` significa "ejecuta esto dentro del contenedor ollama". El modelo pesa 5,2 GB. Es provisional: se eligió comparando varios (ver `pruebas/README.md`).

## Paso 6. Probar los tres servicios

**Los tres a la vez.** Abre <http://localhost:8000/salud>. Debes ver:

```json
{
  "estado": "ok",
  "base_de_datos": { "funciona": true },
  "ollama": { "funciona": true, "modelo": "qwen3:8b", "modelo_descargado": true }
}
```

Si `modelo_descargado` es `false`, falta el paso 5.

**El banco de ejercicios.** Con el modelo descargado, el backend empieza a crear ejercicios solo. Sin gráfica NVIDIA, en una laptop cada uno tardó unos 7 segundos: en unos 7 minutos hay al menos uno de cada tipo, y en cerca de una hora el banco queda lleno. Mientras tanto el procesador trabaja mucho; es normal. Para que pese menos, baja `RESERVA_POR_PLANTILLA` en el `.env` y ejecuta `docker compose up -d`.

**La IA.** Pídele algo directamente:

```powershell
docker compose exec ollama ollama run qwen3:8b "Resuelve 2x + 3 = 11"
```

Puede equivocarse. Por eso el backend comprobará cada ejercicio con SymPy antes de mostrarlo.

**Que la ruta detecta fallos.** Apaga la base de datos, recarga la página y vuelve a encenderla:

```powershell
docker compose stop db
docker compose start db
```

Con la base apagada verás `"estado": "con_problemas"`.

**La documentación automática.** FastAPI la genera en <http://localhost:8000/docs>.

## Cómo funciona el código

1. **`backend/app/config.py`**: la clase `Configuracion` tiene un dato por cada opción del `.env`, y `BaseSettings` los llena con las variables del mismo nombre. Si falta una obligatoria, el backend no arranca y dice cuál es.
2. **`backend/app/salud.py`**: `revisar_base_de_datos()` se conecta y ejecuta `SELECT 1`, la consulta más simple posible. `revisar_ollama()` pide la lista de modelos descargados y busca el tuyo. El `try / except` evita que el backend se caiga si un servicio no responde.
3. **`backend/app/main.py`**: `@app.get("/salud")` indica qué función responde en esa dirección. Si algo falla, devuelve el código HTTP 503, que significa "servicio no disponible". Las demás rutas están en su propio archivo y aquí solo se conectan con `include_router`.
4. **`docker-compose.yml`**: dentro de Docker, cada servicio encuentra a los otros por su nombre. Por eso las direcciones usan `db` y `ollama` en lugar de `localhost`. Ollama no abre ningún puerto hacia fuera, así que la app no puede llamarlo directamente.

Si cambias código del backend, vuelve a ejecutar `docker compose up -d --build`.

## Comandos de cada día

| Para | Comando |
| --- | --- |
| Encender | `docker compose up -d` |
| Apagar sin perder datos | `docker compose down` |
| Ver mensajes del backend | `docker compose logs -f backend` (sales con `Ctrl + C`) |

`docker compose down -v` **borra la base de datos y los modelos descargados**. Úsalo solo si quieres empezar de cero.

## Si tienes una gráfica NVIDIA

1. Actualiza el controlador de NVIDIA en Windows.
2. En `.env`, quita el `# ` del principio de las líneas `COMPOSE_PATH_SEPARATOR` y `COMPOSE_FILE`.
3. Ejecuta `docker compose up -d`.
4. Comprueba que Ollama ve la gráfica: `docker compose exec ollama nvidia-smi`.

## Si algo falla

| Qué ves | Qué hacer |
| --- | --- |
| `Falta ... en el archivo .env` | Revisa que el archivo se llame `.env` y no `.env.txt` |
| `port is already allocated` o un error parecido con un puerto | Cambia `BACKEND_PUERTO` o `POSTGRES_PUERTO` en `.env` y repite `docker compose up -d` |
| `failed to connect to the docker API` | Abre Docker Desktop y espera a que arranque |
| `base_de_datos` en `false` después de cambiar la contraseña | Vuelve a poner la anterior, o empieza de cero con `down -v` si no hay datos que guardar |

## Probar desde el celular

Celular y laptop deben estar en la misma red WiFi. Ejecuta `ipconfig`, busca la **Dirección IPv4** de tu WiFi y abre `http://ESA_IP:8000/salud` en el celular. Si no carga, permite Docker Desktop en el Firewall de Windows para redes privadas. Algunas redes universitarias bloquean la conexión entre dispositivos.

## Mudarlo al miniservidor Ubuntu

Los pasos están en [SERVIDOR.md](SERVIDOR.md). No hay que tocar `docker-compose.yml` ni el código, solo el `.env`.
