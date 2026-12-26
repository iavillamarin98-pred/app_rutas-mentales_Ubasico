# Mudarlo al miniservidor Ubuntu (fase 7)

Solo cambia el archivo `.env` del servidor y la dirección que usa la app. El código es el mismo.

**Qué está probado.** El 25 de diciembre de 2026 se ensayó en la laptop con una segunda copia del proyecto: otra contraseña, un Ollama externo y los datos restaurados desde un respaldo. Funcionó. **En el servidor real todavía no se ha probado nada**, así que lo propio de Ubuntu (pasos 1, 4 y 6) puede necesitar ajustes.

## Antes de empezar, pregunta al ingeniero

1. ¿Con qué usuario y dirección se entra al servidor (SSH, VPN)? ¿Ese usuario puede usar Docker?
2. ¿Ollama ya está instalado allí? ¿Con qué modelo y qué tarjeta gráfica?
3. ¿Qué puerto podemos usar? ¿El 8000 está libre?
4. ¿Los celulares llegarán al servidor desde fuera de la facultad? ¿Hay un dominio con HTTPS?

## 1. Docker

Comprueba si ya está:

```bash
docker compose version
```

Si no está, se instala con la guía oficial: <https://docs.docker.com/engine/install/ubuntu/>.

## 2. Descargar el proyecto

```bash
git clone https://github.com/iavillamarin98-pred/app_rutas-mentales_Ubasico.git aristoteles
cd aristoteles
```

El repositorio es privado y GitHub no acepta tu contraseña normal en la terminal. Cuando la pida, pega un token de solo lectura. Lo crea Ivan, que es el dueño del repositorio, en <https://github.com/settings/personal-access-tokens>.

## 3. Crear el .env del servidor

```bash
cp .env.example .env
nano .env
```

| Línea | Qué poner |
| --- | --- |
| `POSTGRES_PASSWORD` | Una contraseña nueva, larga, solo con letras y números. No uses la de tu laptop |
| `BACKEND_PUERTO` | El puerto que te den, si no es el 8000 |
| `SMTP_USUARIO` y `SMTP_CLAVE` | La cuenta de Gmail que envía los códigos (parte 10 de `backend/README.md`) |
| `OLLAMA_MODELO` | El modelo que decida el ingeniero, si cambia |

Sin las líneas de correo nadie podrá registrarse solo: el código aparecería únicamente en los registros del servidor.

## 4. Elegir qué Ollama se usa

**Si el servidor no tiene Ollama**, deja el `.env` como está. Se levanta en Docker con todo lo demás.

**Si ya tiene uno**, cambia dos líneas:

```
COMPOSE_PROFILES=
OLLAMA_URL=http://host.docker.internal:11434
```

Ese Ollama solo escucha dentro del propio servidor, y Docker cuenta como "fuera". Quien lo administra tiene que hacer que acepte la conexión: `sudo systemctl edit ollama.service`, agregar lo siguiente y reiniciarlo con `sudo systemctl restart ollama`.

```
[Service]
Environment="OLLAMA_HOST=0.0.0.0:11434"
```

Eso también lo abre a la red, así que el firewall debe permitir el puerto 11434 solo a Docker. Con `ufw` activo:

```bash
sudo ufw allow from 172.16.0.0/12 to any port 11434 proto tcp
```

Estos cambios afectan a las otras apps que usan ese Ollama: pídelos, no los hagas por tu cuenta.

## 5. Llevar los datos (opcional)

Si prefieres empezar con la base vacía, pasa al paso 6.

El respaldo tiene correos y respuestas de estudiantes. No lo subas a GitHub ni lo mandes por chat, y bórralo al terminar.

**En la laptop**, con los servicios encendidos:

```powershell
docker compose exec db sh -c 'pg_dump -U $POSTGRES_USER -Fc $POSTGRES_DB -f /tmp/respaldo.dump'
docker compose cp db:/tmp/respaldo.dump respaldo.dump
scp respaldo.dump USUARIO@SERVIDOR:aristoteles/
```

No lo hagas con `>`: en PowerShell puede dañar el archivo.

**En el servidor**, enciende solo la base. Tiene que estar vacía, por eso va antes que el backend:

```bash
docker compose up -d db
docker compose cp respaldo.dump db:/tmp/respaldo.dump
docker compose exec db sh -c 'pg_restore -U $POSTGRES_USER -d $POSTGRES_DB --no-owner --exit-on-error /tmp/respaldo.dump'
```

Las cuentas conservan sus contraseñas.

## 6. Encender

```bash
docker compose up -d --build
```

Si usas el Ollama de Docker, descarga el modelo. Si usas el del servidor, comprueba que lo tenga con `ollama list`.

```bash
docker compose exec ollama ollama pull qwen3:8b
```

Comprueba, primero en el servidor y después desde otra computadora de la red:

```bash
curl http://localhost:8000/salud
```

Debe decir `"estado":"ok"` y `"modelo_descargado":true`.

| Qué ves | Qué revisar |
| --- | --- |
| `ollama` en `false` | El paso 4: `OLLAMA_HOST` o el firewall |
| Funciona en el servidor, pero no desde otra computadora | El puerto está cerrado en la red de la facultad |

## 7. Compilar la app con la dirección nueva

En tu laptop, dentro de `app/`:

```powershell
flutter build apk --dart-define=API_URL=http://IP_DEL_SERVIDOR:8000
```

El APK queda en `app/build/app/outputs/flutter-apk/app-release.apk`. Pásalo al celular e instálalo.

Por ahora se firma con la clave de prueba de cada laptop. Si el celular tiene la app compilada en otra laptop, desinstálala primero. Antes de repartirla a estudiantes hay que crear una sola clave para el equipo: <https://docs.flutter.dev/deployment/android#sign-the-app>.

## Antes de que entren estudiantes reales

- **HTTPS.** Con `http://` las contraseñas viajan sin cifrar. Pide al ingeniero un dominio con HTTPS delante del backend y compila la app con `https://`.
- **Respaldos.** Hoy no hay ninguno automático. El paso 5 sirve para hacerlo a mano.
- **Un solo proceso.** No agregues `--workers` al `Dockerfile` del backend: la fila de pedidos a la IA y el generador viven dentro de un proceso, y con varios se duplicarían.

## Actualizar después

```bash
git pull
docker compose up -d --build
```

Los cambios de la base de datos se aplican solos al arrancar. No uses `docker compose down -v`: borra los datos.
