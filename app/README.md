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

El ícono está en `android/app/src/main/res/drawable` (`ic_aristoteles.xml` y `ic_fondo.xml`). Los `ic_launcher.png` son el mismo dibujo para celulares con Android anterior al 8.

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
│   │   ├── ajustes.dart        Idioma, tema, letra y demás opciones de la persona
│   │   ├── idioma.dart         tr(): traduce un texto fijo de la app
│   │   ├── voz.dart            Leer en voz alta con la voz del celular
│   │   ├── textos.dart         Los textos en inglés y portugués
│   │   └── avance.dart         Las islas del grado, lo resuelto y las medallas
│   ├── widgets/
│   │   ├── formulario.dart     Formulario, campos y avisos que se repiten
│   │   ├── codigo.dart         Casilla del código y botón para pedir otro
│   │   ├── aristoteles.dart    Aristóteles y su globo de diálogo
│   │   ├── resolver_ejercicio.dart  Opciones, pistas y resultado de un ejercicio
│   │   ├── escena_de_historia.dart  Paisaje y personajes de una escena
│   │   ├── cantidades.dart     Cofres, balanza y escala de una escena
│   │   ├── boton_de_voz.dart   El botón para escuchar un texto
│   │   ├── operacion.dart      La operación de un ejercicio, dibujada: bolsas, balanzas, recta o área
│   │   ├── celebracion.dart    Papelitos al acertar y estrellas hacia la medalla
│   │   ├── escribiendo.dart    La espera mientras la IA escribe la historia
│   │   ├── trazos.dart         Trazos que comparten los dibujos
│   │   ├── texto_con_x.dart    Pinta la x de azul y la y de rosa
│   │   ├── carga.dart          Espera, error y volver a probar
│   │   ├── fichas.dart         Racha y dracmas
│   │   ├── articulos.dart      Dibujos de la tienda: accesorios, fondos y barcos
│   │   ├── dracmas.dart        Lo ganado o perdido en una respuesta
│   │   ├── islas.dart          Tarjeta de una isla
│   │   ├── ruta_de_islas.dart  El mar con las islas dibujadas
│   │   ├── tarjeta.dart        Tarjeta con borde y sombra
│   │   ├── avatar_propio.dart  Partes y dibujo del avatar propio
│   │   ├── dibujo_companero.dart  Rutín, Sofía y Pitágoras
│   │   └── escena_barco.dart   Dibujo de la bienvenida
│   └── pantallas/
│       ├── aventura.dart       Elegir una historia y vivir sus cinco escenas
│       ├── bienvenida.dart     Empezar o Ya tengo cuenta
│       ├── registro.dart       Apodo, Gmail, contraseña y código del correo
│       ├── grado.dart          Elegir el grado escolar, de 8.º a bachillerato
│       ├── ingreso.dart        Entrar con apodo o correo
│       ├── recuperacion.dart   Código por correo y contraseña nueva
│       ├── inicio.dart         Decide qué ve cada persona al entrar
│       ├── companero.dart      Elegir compañero
│       ├── avatar.dart         Crear el avatar propio: piel, peinado, cabello y ropa
│       ├── menu.dart           Menú de abajo: Mapa, Práctica, Tienda y Perfil
│       ├── mapa.dart           Saludo, avance y mar con las islas
│       ├── juegos.dart         Elegir isla, pedir la partida y cobrar el premio
│       ├── memoria.dart        Juego Memoria: unir cada operación con su resultado
│       ├── rompecabezas.dart   Juego Rompecabezas: descubrir un dibujo
│       ├── laberinto.dart      Juego Laberinto: el camino que vale lo mismo
│       ├── practica.dart       Isla recomendada, juegos, historias y cursos
│       ├── tienda.dart         Artículos: comprar, usar y dejar de usar
│       ├── perfil.dart         Compañero, logros y cerrar sesión
│       ├── reto.dart           Reto de dracmas cada 5 ejercicios
│       ├── ejercicio.dart      Practicar una isla, un ejercicio tras otro
│       ├── configuracion.dart  Elegir idioma, tema, letra y accesibilidad
│       ├── chat.dart           Pregúntale a Aristóteles
│       └── cursos.dart         Código del curso y permiso para el tutor
│       ├── cursos_abiertos.dart  Cursos sin código y su tabla de posiciones
└── test/
    ├── ayudas.dart             Backend de mentira para las pruebas
    ├── cuentas_test.dart       Pruebas de registro, ingreso y recuperación
    ├── ejercicio_test.dart     Pruebas de ejercicios, pistas y dracmas
    ├── mapa_test.dart          Pruebas de compañero, menú, mapa y cursos
    ├── aventura_test.dart      Pruebas de las historias
    ├── voz_test.dart           Pruebas de la lectura en voz alta
    ├── texto_con_x_test.dart   Pruebas de las variables pintadas
    ├── operacion_test.dart     Pruebas de los dibujos de las operaciones
    ├── ajustes_test.dart       Pruebas de la configuración y las traducciones
    ├── chat_test.dart          Pruebas del chat con Aristóteles
    └── reto_test.dart          Pruebas del reto de dracmas y la tienda
```

## Ejecutar las pruebas

```powershell
flutter analyze
flutter test
```
