# Por dónde seguir

Estado al 25 de diciembre de 2026. Todo lo hecho está en la rama `main`.

Ese día se descargó `main` en una carpeta nueva, se siguió el `README.md` y se comprobó:

- Los tres servicios arrancan desde cero y pasan las 557 pruebas del backend y las 124 de la app.
- Los seis grados entregan ejercicios, con cuentas de prueba y la IA real.
- Un tutor crea un curso, abre una isla, y un estudiante entra con el código y practica solo esa.

## Tu primer día

1. Sigue el [README.md](README.md) hasta que <http://localhost:8000/salud> diga `ok`. El `.env` es tuyo: créalo con tu propia contraseña.
2. Instala Flutter **3.50.4 o posterior** y Android Studio con la guía oficial: <https://docs.flutter.dev/get-started>. `flutter doctor` dice si falta algo.
3. Abre la app con [app/README.md](app/README.md) y crea una cuenta de estudiante y otra de tutor. Necesitas dos correos de Gmail; el código sale en `docker compose logs --tail 20 backend`.
4. Trabaja en una rama tuya y trae `main` antes de subir:

   ```powershell
   git switch -c mi-cambio
   git pull origin main
   ```

5. Antes de subir, ejecuta las pruebas. Desde la carpeta principal: `docker compose run --rm --build pruebas-backend`. Desde `app/`: `flutter analyze` y `flutter test`.

Nunca subas el `.env` ni un respaldo de la base de datos.

## Qué está hecho

| Fase | Estado |
| --- | --- |
| 1. Entorno | Hecha |
| 2. Prueba de modelos | Hecha. Modelo provisional: `qwen3:8b` ([resultados](pruebas/README.md)) |
| 3. Backend | Hecha, 25 partes ([detalle](backend/README.md)) |
| 4. App del estudiante | Hecha |
| 5. Panel del tutor | Hecha |
| 6. Pruebas con personas | **Falta** |
| 7. Miniservidor | Pasos listos y ensayados en la laptop ([SERVIDOR.md](SERVIDOR.md)). **Falta hacerlo en el servidor** |
| 8. Versión para Telegram | Para después |

## Qué falta

**Se puede hacer ya**

1. Probar la app en un celular real. Hasta ahora se ha usado el emulador.
2. Medir qué pasa con varios estudiantes a la vez. La IA atiende un pedido por turno: sin tarjeta gráfica, una respuesta del chat del tutor tardó 47 segundos mientras se llenaba el banco.
3. Leer con el QR el código del curso. Hoy el tutor lo muestra, pero el estudiante tiene que escribirlo.
4. Crear la clave para firmar el APK del equipo.

**Necesita que otra persona revise**

5. Un docente: los temas de cada grado, las plantillas de ejercicios y el aviso "Puede necesitar apoyo" (5 respuestas o más y más de la mitad mal).
6. Quien domine inglés y portugués: las traducciones, sobre todo los mensajes de seguridad del chat.
7. El equipo: el máximo de 3 partidas con premio al día en los juegos.

**Necesita el servidor**

8. Hacer la mudanza, con HTTPS y respaldos automáticos.
9. Para Telegram: dar permiso a páginas web en el backend (CORS) y publicar `flutter build web`.

## Qué preguntar

**Al ingeniero**

- [ ] ¿Qué memoria, procesador y tarjeta gráfica tiene el miniservidor? De eso depende el modelo.
- [ ] ¿Todas las apps usarán el mismo modelo?
- [ ] ¿Cómo se entra al servidor? ¿Los celulares llegarán desde fuera de la facultad, con dominio y HTTPS?
- [ ] ¿La base de datos irá en ese mismo servidor?
- [ ] ¿Cuántos estudiantes la usarán a la vez?
- [ ] ¿Es correcta la estructura de los ejercicios? Las plantillas actuales las propusimos nosotros.
- [ ] ¿La app se reparte como APK o por Play Store?

**A un docente o a la unidad educativa**

- [ ] ¿Son correctos los temas de cada grado?
- [ ] ¿Qué permisos hacen falta para guardar datos de menores de edad?
- [ ] Si un estudiante cuenta en el chat que está en peligro, ¿hay que avisar a alguien? Hoy la app solo le anima a hablar con un adulto de confianza, y nadie recibe un aviso.

## Reglas que no hay que romper

- La app nunca llama directo a Ollama: todo pasa por el backend.
- Ningún ejercicio llega a un estudiante sin que SymPy compruebe su respuesta.
- Direcciones y claves van en el `.env`, nunca en el código.
- No edites una migración que ya está en `main`: crea la siguiente, `029_nombre.sql`.
- La persona que estudia decide si se une a un curso, y antes ve qué verá su tutor.
