// Prueba el chat con un backend de mentira: no necesita Docker ni la IA.
import 'dart:convert';

import 'package:aristoteles/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';
import 'ejercicio_test.dart' show BackendConEjercicio;

void main() {
  late List<Map<String, dynamic>> preguntas;
  late http.Response respuesta;
  setUp(() {
    preguntas = [];
    respuesta = responder(201, {'tipo': 'matematicas', 'mensaje': 'Es una letra.'});
  });

  http.Response backend(http.Request pedido) {
    if (pedido.url.path != '/asistente') return BackendConEjercicio().call(pedido);
    switch (pedido.method) {
      case 'GET':
        return responder(200, [
          {'autor': 'estudiante', 'texto': 'Hola', 'creado_en': ''},
          {'autor': 'aristoteles', 'texto': '¡Hola, Ana!', 'creado_en': ''},
        ]);
      case 'DELETE':
        return http.Response('', 204);
      default:
        preguntas.add(jsonDecode(pedido.body) as Map<String, dynamic>);
        return respuesta;
    }
  }

  Future<void> abrirChat(WidgetTester tester) async {
    await abrir(tester, backend, token: 'abc');
    await tester.tap(find.byTooltip('Preguntar a Aristóteles'));
    await tester.pumpAndSettle();
  }

  Future<void> preguntar(WidgetTester tester, String texto) async {
    await tester.enterText(find.byType(TextField), texto);
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pumpAndSettle();
  }

  testWidgets('muestra lo guardado, responde y se puede borrar', (tester) async {
    await abrirChat(tester);
    expect(find.text('¡Hola, Ana!'), findsOneWidget);
    // Con mensajes guardados, el basurero sale sin tener que preguntar nada.
    expect(find.byTooltip('Borrar la conversación'), findsOneWidget);
    final enviar = tester.widget<RichText>(
      find.descendant(of: find.byIcon(Icons.send), matching: find.byType(RichText)),
    );
    expect(enviar.text.style!.color, Colores.sobreAzul);
    await preguntar(tester, '¿Qué es x?');
    expect(preguntas, [
      {'mensaje': '¿Qué es x?', 'ejercicio_id': null},
    ]);
    expect(find.text('¿Qué es x?'), findsOneWidget);
    expect(find.text('Es una letra.'), findsOneWidget);

    await tester.tap(find.byTooltip('Borrar la conversación'));
    await tester.pumpAndSettle();
    await tocar(tester, 'Borrar');
    expect(find.text('Es una letra.'), findsNothing);
    // Con el chat vacío salen preguntas de ejemplo.
    await tocar(tester, '¿Qué es una variable?');
    expect(preguntas.last['mensaje'], '¿Qué es una variable?');
  });

  testWidgets('desde un ejercicio se envía cuál es', (tester) async {
    await abrir(tester, backend, token: 'abc');
    await tocar(tester, 'Enteros');
    await tocar(tester, 'Preguntar a Aristóteles');
    await preguntar(tester, 'No entiendo');
    expect(preguntas.single['ejercicio_id'], 1);
  });

  testWidgets('si la IA no responde, la pregunta no se pierde', (tester) async {
    respuesta = responder(503, {'detail': 'Aristóteles no pudo responder.'});
    await abrirChat(tester);
    await preguntar(tester, 'No entiendo');
    expect(find.widgetWithText(TextField, 'No entiendo'), findsOneWidget);
    expect(find.text('Aristóteles no pudo responder.'), findsOneWidget);
  });

  testWidgets('el mensaje de apoyo queda fijo con el 911', (tester) async {
    respuesta = responder(201, {'tipo': 'malestar', 'mensaje': 'Habla con un adulto.'});
    await abrirChat(tester);
    await preguntar(tester, 'Estoy mal');
    expect(find.text('Emergencias: 911'), findsOneWidget);
    respuesta = responder(201, {'tipo': 'saludo', 'mensaje': 'Aquí estoy.'});
    await preguntar(tester, 'Gracias');
    expect(find.text('Habla con un adulto.'), findsOneWidget);
  });

  testWidgets('los datos personales no se quedan en la pantalla', (tester) async {
    respuesta = responder(201, {'tipo': 'datos_personales', 'mensaje': 'Mejor no.'});
    await abrirChat(tester);
    await preguntar(tester, 'Mi celular es 0991234567');
    expect(find.text('Mejor no.'), findsOneWidget);
    expect(find.textContaining('0991234567'), findsNothing);
  });

  testWidgets('con letra muy grande el chat cabe en la pantalla', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrirChat(tester);
    await preguntar(tester, 'Una pregunta larga ' * 8);
    expect(tester.takeException(), isNull);
  });
}
