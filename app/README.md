# App de Aristóteles y el Mundo Algebraico

App en Flutter. Solo habla con el backend, nunca directo con Ollama.

## Probarla en el emulador

1. Abre Docker Desktop. En la carpeta `aristoteles`, ejecuta `docker compose up -d`.
2. Abre <http://localhost:8000/salud> y comprueba que diga `ok`.
3. Entra en la carpeta de la app y mira el nombre de tu emulador:

   ```powershell
   cd app
   flutter emulators
   ```

4. Enciende el emulador (cambia el nombre si el tuyo es otro) y ejecuta la app:

   ```powershell
   flutter emulators --launch Medium_Phone_API_37.0
   flutter run
   ```

Mientras la app está abierta, `r` aplica los cambios del código, `R` la reinicia y `q` la cierra.

## Cambiar la dirección del backend

Sin indicar nada, la app usa `http://10.0.2.2:8000`: dentro del emulador, esa dirección es tu laptop. Para un celular real o el miniservidor, la dirección se da al ejecutar o compilar, sin tocar el código:

```powershell
flutter run --dart-define=API_URL=http://192.168.1.20:8000
flutter build apk --dart-define=API_URL=http://192.168.1.20:8000
```

Cambia `192.168.1.20` por la IP de tu laptop (`ipconfig`) o del servidor. El celular y la laptop deben estar en la misma red WiFi.

La versión web todavía no puede usar el backend: falta que el backend dé permiso a páginas web (CORS).

## Qué hay en cada archivo

```
app/
├── assets/fuentes/             Letra Lexend y su licencia
├── lib/
│   ├── main.dart               Arranca la app y elige la primera pantalla
│   ├── configuracion.dart      Dirección del backend (API_URL)
│   ├── tema.dart               Colores, tamaño de letra y forma de los botones
│   ├── servicios/
│   │   ├── api.dart            Único lugar que envía pedidos al backend
│   │   ├── sesion.dart         Sabe quién entró y recuerda la sesión
│   │   └── avance.dart         Lo resuelto en cada isla y las medallas
│   ├── widgets/
│   │   ├── formulario.dart     Formulario, campos y avisos que se repiten
│   │   ├── codigo.dart         Casilla del código y botón para pedir otro
│   │   ├── aristoteles.dart    Aristóteles y su globo de diálogo
│   │   ├── texto_con_x.dart    Pinta la x siempre de azul
│   │   ├── carga.dart          Espera, error y volver a probar
│   │   ├── fichas.dart         Racha y dracmas
│   │   ├── dracmas.dart        Lo ganado o perdido en una respuesta
│   │   ├── islas.dart          Las cinco islas y su tarjeta
│   │   ├── ruta_de_islas.dart  El mar con las islas dibujadas
│   │   ├── tarjeta.dart        Tarjeta con borde y sombra
│   │   ├── dibujo_companero.dart  Rutín, Sofía y Pitágoras
│   │   └── escena_barco.dart   Dibujo de la bienvenida
│   └── pantallas/
│       ├── bienvenida.dart     Empezar o Ya tengo cuenta
│       ├── registro.dart       Apodo, Gmail, contraseña y código del correo
│       ├── ingreso.dart        Entrar con apodo o correo
│       ├── recuperacion.dart   Código por correo y contraseña nueva
│       ├── inicio.dart         Decide qué ve cada persona al entrar
│       ├── companero.dart      Elegir compañero
│       ├── menu.dart           Menú de abajo: Mapa, Práctica, Tienda y Perfil
│       ├── mapa.dart           Saludo, avance y mar con las islas
│       ├── practica.dart       Isla recomendada y cursos
│       ├── tienda.dart         Aviso de que abre pronto
│       ├── perfil.dart         Compañero, logros y cerrar sesión
│       ├── ejercicio.dart      Ejercicio, pistas y resultado
│       └── cursos.dart         Código del curso y permiso para el tutor
└── test/
    ├── ayudas.dart             Backend de mentira para las pruebas
    ├── cuentas_test.dart       Pruebas de registro, ingreso y recuperación
    ├── ejercicio_test.dart     Pruebas de ejercicios, pistas y dracmas
    └── mapa_test.dart          Pruebas de compañero, menú, mapa y cursos
```

## Ejecutar las pruebas

```powershell
flutter analyze
flutter test
```
