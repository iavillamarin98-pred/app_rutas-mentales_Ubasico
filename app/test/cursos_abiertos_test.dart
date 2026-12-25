// Prueba los cursos abiertos y su tabla con un backend de mentira: no necesita Docker.
import 'dart:convert';

import 'package:aristoteles/widgets/islas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

Map<String, Object> fila(int puesto, String apodo, int bien, {bool yo = false}) => {
  'puesto': puesto,
  'apodo': apodo,
  'respondidos_bien': bien,
  'soy_yo': yo,
};

final conmigo = {
  'tabla': [fila(1, 'luna', 12), fila(1, 'rayo', 12), fila(3, 'mateo8', 1)],
  'yo': fila(24, 'andy', 1, yo: true),
};

http.Response Function(http.Request) backendAbierto(Map<String, Object?> posiciones) {
  var inscrito = false;
  return (pedido) {
    switch ('${pedido.method} ${pedido.url.path}') {
      case 'GET /inscripciones':
        return responder(200, [
          if (inscrito)
            {
              'id': 3,
              'curso': 'Reto de Enteros',
              'tipo': 'abierto',
              'temas': ['enteros'],
            },
        ]);
      case 'GET /cursos-abiertos':
        return responder(200, {
          'cursos': [
            {'id': 3, 'curso': 'Reto de Enteros', 'inscrito': inscrito},
          ],
          'que_veran_los_demas': ['Tu apodo', 'Tu puesto en la tabla de este curso'],
        });
      case 'POST /cursos-abiertos/3/inscripcion':
        expect(jsonDecode(pedido.body), {'acepto_permiso': true});
        inscrito = true;
        return responder(201, {'id': 3, 'curso': 'Reto de Enteros'});
      case 'GET /cursos-abiertos/3/posiciones':
        return responder(200, posiciones);
      default:
        return backendNormal(pedido);
    }
  };
}

Future<void> entrar(WidgetTester tester, Map<String, Object?> posiciones) async {
  await abrir(tester, backendAbierto(posiciones), token: 'abc');
  await tocar(tester, 'Práctica');
  await tocar(tester, 'Mis cursos');
  await tocar(tester, 'Ver cursos abiertos');
  await tocar(tester, 'Entrar');
}

void main() {
  testWidgets('antes de entrar se ve qué verán los demás', (tester) async {
    await entrar(tester, conmigo);
    expect(find.text('Tu puesto en la tabla de este curso'), findsOneWidget);
    expect(pedidos, isNot(contains('POST /cursos-abiertos/3/inscripcion')));

    await tocar(tester, 'Acepto y entro');
    expect(find.text('Curso abierto'), findsOneWidget);

    await tocar(tester, 'Practicar');
    // El curso solo tiene un tema.
    expect(find.text('Enteros'), findsOneWidget);
    expect(find.byType(TarjetaDeIsla), findsOneWidget);
  });

  testWidgets('la tabla muestra a los primeros y, aparte, el puesto propio', (tester) async {
    await entrar(tester, conmigo);
    await tocar(tester, 'Acepto y entro');
    await tocar(tester, 'Ver la tabla');
    expect(find.text('luna'), findsOneWidget);
    expect(find.text('12 ejercicios bien resueltos'), findsNWidgets(2));
    expect(find.text('Tu puesto'), findsOneWidget);
    expect(find.text('andy (tú)'), findsOneWidget);
  });

  testWidgets('sin aciertos, la tabla invita a empezar', (tester) async {
    await entrar(tester, {'tabla': <Object>[], 'yo': null});
    await tocar(tester, 'Acepto y entro');
    await tocar(tester, 'Ver la tabla');
    expect(find.textContaining('Todavía no hay nadie'), findsOneWidget);
    expect(find.text('Tu puesto'), findsNothing);
  });

  testWidgets('la tabla cabe con letra muy grande', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await entrar(tester, conmigo);
    await tocar(tester, 'Acepto y entro');
    await tocar(tester, 'Ver la tabla');
    expect(tester.takeException(), isNull);
  });
}
