# Entorno de Aristóteles y el Mundo Algebraico

Esta guía levanta tres servicios en tu laptop con Windows 11: la base de datos (PostgreSQL), la IA (Ollama) y el backend (FastAPI). Los tres funcionan dentro de Docker, así que no instalas PostgreSQL, Python ni Ollama en Windows.

## Qué hay en cada archivo

```
aristoteles/
├── docker-compose.yml       Define los tres servicios y cómo se conectan
├── docker-compose.gpu.yml   Opcional: permite usar una gráfica NVIDIA
├── .env.example             Plantilla de configuración, sin claves reales
├── .gitignore               Evita subir el .env a GitHub
├── .gitattributes           Mantiene iguales los archivos en Windows y Linux
└── backend/
    ├── Dockerfile           Receta para construir el contenedor del backend
    ├── .dockerignore        Archivos que no se copian al contenedor
    ├── requirements.txt     Librerías de Python con su versión
    └── app/
        ├── __init__.py      Archivo vacío: indica que "app" es un paquete de Python
        ├── config.py        Lee la configuración del .env
        ├── salud.py         Comprueba PostgreSQL y Ollama
        └── main.py          Crea el backend y la ruta /salud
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

## Paso 2. Colocar el proyecto

Descomprime `aristoteles.zip` en `C:\`, de modo que exista `C:\aristoteles\docker-compose.yml`. Evita las carpetas que sincroniza OneDrive, porque puede bloquear archivos mientras trabajas.

```powershell
cd C:\aristoteles
```

Todos los comandos siguientes se ejecutan desde esa carpeta.

## Paso 3. Crear tu archivo .env

```powershell
Copy-Item .env.example .env
notepad .env
```

Cambia `CAMBIA_ESTA_CLAVE` por una contraseña tuya, **solo con letras y números**, y guarda. Lo demás puede quedarse igual.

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

## Paso 5. Descargar un modelo pequeño

```powershell
docker compose exec ollama ollama pull qwen3:1.7b
```

`exec ollama` significa "ejecuta esto dentro del contenedor ollama". El modelo pesa 1,4 GB y sirve solo para probar el entorno. Los candidatos del proyecto se comparan en la fase 2.

## Paso 6. Probar los tres servicios

**Los tres a la vez.** Abre <http://localhost:8000/salud>. Debes ver:

```json
{
  "estado": "ok",
  "base_de_datos": { "funciona": true },
  "ollama": { "funciona": true, "modelo": "qwen3:1.7b", "modelo_descargado": true }
}
```

Si `modelo_descargado` es `false`, falta el paso 5.

**La IA.** Pídele algo directamente:

```powershell
docker compose exec ollama ollama run qwen3:1.7b "Resuelve 2x + 3 = 11"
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

1. **`backend/app/config.py`**: la clase `Configuracion` tiene tres datos: `database_url`, `ollama_url` y `ollama_modelo`. `BaseSettings` los llena con las variables del mismo nombre. Si falta una, el backend no arranca y dice cuál es.
2. **`backend/app/salud.py`**: `revisar_base_de_datos()` se conecta y ejecuta `SELECT 1`, la consulta más simple posible. `revisar_ollama()` pide la lista de modelos descargados y busca el tuyo. El `try / except` evita que el backend se caiga si un servicio no responde.
3. **`backend/app/main.py`**: `@app.get("/salud")` indica qué función responde en esa dirección. Si algo falla, devuelve el código HTTP 503, que significa "servicio no disponible".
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

1. Instala Docker en el servidor y copia la carpeta del proyecto, sin tu `.env`.
2. Crea allí un `.env` nuevo a partir de `.env.example`, con otra contraseña.
3. Si el servidor ya tiene su propio Ollama, cambia dos líneas del `.env`:

   ```
   COMPOSE_PROFILES=
   OLLAMA_URL=http://host.docker.internal:11434
   ```

   Ese Ollama debe aceptar conexiones desde Docker (variable `OLLAMA_HOST`). Por defecto solo escucha dentro del propio servidor, así que habrá que pedírselo a quien lo administra.
4. Ejecuta `docker compose up -d --build`.

No hay que tocar `docker-compose.yml` ni el código.
