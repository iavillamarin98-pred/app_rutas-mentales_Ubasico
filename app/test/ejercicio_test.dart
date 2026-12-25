// Prueba ejercicios, pistas y dracmas con un backend de mentira: no necesita Docker.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

/// Un ejercicio cuya respuesta es -7, con las mismas reglas de dracmas del backend.
class BackendConEjercicio {
  int dracmas = 40;
  int racha = 2;
  int perdidos = 0;
  int pistas = 0;
  int entregados = 0;
  bool sinTiempo = false;
  bool primerIntento = true;
  final List<Map<String, dynamic>> enviados = [];

  http.Response call(http.Request pedido) {
    final datos = pedido.body.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(pedido.body) as Map<String, dynamic>;
    switch (pedido.url.path) {
      case '/yo/avance':
        return responder(200, [for (final tema in temas) isla(tema)]);
      case '/ejercicios/siguiente':
        entregados++;
        enviados.add(datos);
        primerIntento = true;
        return responder(201, {
          'id': entregados,
          'tema': datos['tema'],
          'enunciado': '¿Cuánto es -14 + 7?',
          'opciones': ['-21', '21', '-7', '7'],
          'pistas_usadas': pistas,
          'pistas_en_total': 2,
          'sin_tiempo': sinTiempo,
        });
      case final ruta when ruta.endsWith('/pista'):
        pistas++;
        return responder(200, {
          'numero': pistas,
          'pista': 'Pista número $pistas',
          'quedan': 2 - pistas,
        });
      case final ruta when ruta.endsWith('/respuesta'):
        enviados.add(datos);
        final correcto = datos['respuesta'] == '-7';
        final int cambio;
        if (!correcto) {
          cambio = -5;
          perdidos += 5;
          racha = 0;
        } else if (primerIntento) {
          racha++;
          cambio = racha >= 3 ? 15 : 10;
        } else {
          cambio = perdidos;
        }
        primerIntento = false;
        dracmas += cambio;
        return responder(200, {
          'correcto': correcto,
          'mensaje': correcto ? '¡Muy bien!' : 'Casi. Inténtalo otra vez o pide una pista.',
          'explicacion': correcto ? 'La cuenta es -14 + 7 = -7' : null,
          'cambio_de_dracmas': cambio,
          'dracmas': dracmas,
          'racha': racha,
        });
      default:
        return backendNormal(pedido);
    }
  }
}

void main() {
  late BackendConEjercicio backend;
  setUp(() => backend = BackendConEjercicio());

  testWidgets('acertar muestra la explicación, los dracmas y otro ejercicio', (tester) async {
    await abrir(tester, backend.call, token: 'abc');
    await tocar(tester, 'Enteros');
    expect(backend.enviados.last, {'tema': 'enteros', 'curso_id': null});
    expect(conTexto('¿Cuánto es -14 + 7?'), findsOneWidget);

    await tocar(tester, '-7');
    await tocar(tester, 'Responder');
    expect(conTexto('La cuenta es -14 + 7 = -7'), findsOneWidget);
    expect(find.text('+15 dracmas'), findsOneWidget);
    expect(find.text('¡Llevas 3 aciertos seguidos!'), findsOneWidget);
    expect(find.text('Dracmas: 55'), findsOneWidget);
    expect(find.text('Responder'), findsNothing);

    await tocar(tester, 'Otro ejercicio');
    expect(backend.entregados, 2);
    expect(find.text('Responder'), findsOneWidget);
    expect(find.text('¡Muy bien!'), findsNothing);
  });

  testWidgets('equivocarse no revela la respuesta, y corregir recupera lo perdido', (tester) async {
    await abrir(tester, backend.call, token: 'abc');
    await tocar(tester, 'Enteros');
    await tocar(tester, '7');
    await tocar(tester, 'Responder');
    expect(find.textContaining('Casi.'), findsOneWidget);
    expect(find.text('-5 dracmas'), findsOneWidget);
    expect(find.text('Si lo corriges, los recuperas.'), findsOneWidget);
    expect(find.textContaining('La cuenta es'), findsNothing);

    await tocar(tester, '-7');
    await tocar(tester, 'Responder');
    expect(find.text('+5 dracmas'), findsOneWidget);
  });

  testWidgets('las pistas salen una por una hasta que se acaban', (tester) async {
    await abrir(tester, backend.call, token: 'abc');
    await tocar(tester, 'Enteros');
    await tocar(tester, 'Pista (quedan 2)');
    expect(find.text('Pista número 1'), findsOneWidget);
    await tocar(tester, 'Pista (queda 1)');
    expect(find.text('Pista número 1'), findsOneWidget);
    expect(find.text('Pista número 2'), findsOneWidget);
    expect(find.textContaining('Pista (qued'), findsNothing);
  });

  testWidgets('al retomar un ejercicio se ven las pistas que ya pidió', (tester) async {
    await abrir(tester, (pedido) {
      if (pedido.url.path == '/ejercicios/siguiente') {
        return responder(201, {
          'id': 1,
          'enunciado': 'Si x = 7, ¿cuánto es x + 8?',
          'opciones': ['15', '16', '7', '-1'],
          'pistas_usadas': 1,
          'pistas_vistas': ['Quita la x y escribe el número.'],
          'pistas_en_total': 3,
          'sin_tiempo': false,
        });
      }
      return backend(pedido);
    }, token: 'abc');
    await tocar(tester, 'Valores');
    expect(conTexto('Si x = 7, ¿cuánto es x + 8?'), findsOneWidget);
    expect(find.text('Quita la x y escribe el número.'), findsOneWidget);
    expect(find.text('Pista (quedan 2)'), findsOneWidget);
  });

  testWidgets('en modo sin tiempo no se envían los segundos', (tester) async {
    backend.sinTiempo = true;
    await abrir(tester, backend.call, token: 'abc');
    await tocar(tester, 'Enteros');
    await tocar(tester, '-7');
    await tocar(tester, 'Responder');
    expect(backend.enviados.last, {'respuesta': '-7', 'segundos': null});
  });

  testWidgets('si todavía no hay ejercicios, se puede volver a probar', (tester) async {
    var vacio = true;
    await abrir(tester, (pedido) {
      if (vacio && pedido.url.path == '/ejercicios/siguiente') {
        return responder(404, {'detail': 'Este curso todavía no tiene ese tema.'});
      }
      return backend(pedido);
    }, token: 'abc');
    await tocar(tester, 'Enteros');
    expect(find.text('Este curso todavía no tiene ese tema.'), findsOneWidget);

    vacio = false;
    await tocar(tester, 'Volver a probar');
    expect(conTexto('¿Cuánto es -14 + 7?'), findsOneWidget);
  });

  testWidgets('si se corta internet al responder, no se pierde el acierto', (tester) async {
    var intentos = 0;
    await abrir(tester, (pedido) {
      if (pedido.url.path.endsWith('/respuesta')) {
        intentos++;
        // El primer intento se guardó, pero la respuesta no llegó al celular.
        if (intentos == 1) throw http.ClientException('sin internet');
        return responder(409, {'detail': 'Ya resolviste este ejercicio.'});
      }
      return backend(pedido);
    }, token: 'abc');
    await tocar(tester, 'Enteros');
    await tocar(tester, '-7');
    await tocar(tester, 'Responder');
    expect(find.textContaining('No pudimos conectarnos'), findsOneWidget);

    await tocar(tester, 'Responder');
    expect(find.text('Ya resolviste este ejercicio.'), findsOneWidget);
    expect(find.text('Otro ejercicio'), findsOneWidget);
  });

  testWidgets('dentro de un curso, el ejercicio se pide para ese curso', (tester) async {
    await abrir(tester, (pedido) {
      if (pedido.url.path == '/inscripciones') {
        return responder(200, [
          {'id': 7, 'curso': '8.º A', 'tipo': 'privado'},
        ]);
      }
      return backend(pedido);
    }, token: 'abc');
    await tocar(tester, 'Práctica');
    await tocar(tester, 'Mis cursos');
    await tocar(tester, 'Practicar');
    await tocar(tester, 'Balanza');
    expect(backend.enviados.last, {'tema': 'balanza', 'curso_id': 7});
  });

  testWidgets('las fórmulas se ven con exponentes y se responden tal como llegaron', (
    tester,
  ) async {
    String? enviada;
    await abrir(tester, (pedido) {
      if (pedido.url.path == '/ejercicios/siguiente') {
        return responder(201, {
          'id': 1,
          'enunciado': r'¿Cómo se factoriza $x^2 - 9$?',
          'opciones': [r'$(x - 3)(x + 3)$', r'$(x - 3)^2$', r'$x^3$'],
          'pistas_usadas': 1,
          'pistas_vistas': [r'Mira $x^2$.'],
          'pistas_en_total': 3,
          'sin_tiempo': false,
        });
      }
      if (pedido.url.path.endsWith('/respuesta')) {
        enviada = (jsonDecode(pedido.body) as Map)['respuesta'] as String;
      }
      return backend(pedido);
    }, token: 'abc');
    await tocar(tester, 'Enteros');
    expect(conTexto('¿Cómo se factoriza x² − 9?'), findsOneWidget);
    // La operación no se parte entre dos líneas.
    expect(find.text('¿Cómo se factoriza x²\u00A0−\u00A09?'), findsOneWidget);
    expect(find.text('Mira x².'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('x al cuadrado menos 9')), findsOneWidget);
    await tocar(tester, '(x − 3)(x + 3)');
    await tocar(tester, 'Responder');
    expect(enviada, r'$(x - 3)(x + 3)$');
  });

  testWidgets('con letra muy grande el ejercicio cabe en la pantalla', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrir(tester, backend.call, token: 'abc');
    await tocar(tester, 'Enteros');
    await tocar(tester, 'Pista (quedan 2)');
    await tocar(tester, '7');
    await tocar(tester, 'Responder');
    await tocar(tester, '-7');
    await tocar(tester, 'Responder');
    expect(tester.takeException(), isNull);
  });
}
