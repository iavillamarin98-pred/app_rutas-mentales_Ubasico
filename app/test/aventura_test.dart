// Prueba las historias con un backend de mentira: no necesita Docker.
import 'package:aristoteles/widgets/cantidades.dart';
import 'package:aristoteles/widgets/escena_de_historia.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

Map<String, dynamic> grupo(String pieza, int cantidad, {int? contenido, bool quitar = false}) => {
  'pieza': pieza,
  'cantidad': cantidad,
  'contenido': contenido,
  'quitar': quitar,
};

/// Cinco escenas que usan todas las piezas que puede pedir el backend.
final dibujos = [
  {
    'lugar': 'mar',
    'momento': 'dia',
    'personajes': ['aristoteles', 'buzo'],
    'decorado': ['gaviota', 'nube'],
    'cantidades': {'tipo': 'recta', 'medida': 'metros', 'inicio': -14, 'cambio': 8},
  },
  {
    'lugar': 'puerto',
    'momento': 'atardecer',
    'personajes': ['aristoteles', 'companero', 'pescador'],
    'decorado': ['barco', 'faro'],
    'cantidades': {
      'tipo': 'objetos',
      'grupos': [grupo('cofre', 10), grupo('cofre', 3, quitar: true)],
    },
  },
  {
    'lugar': 'bosque',
    'momento': 'noche',
    'personajes': ['aristoteles'],
    'decorado': ['arbol', 'templo', 'palmera'],
    'cantidades': {
      'tipo': 'objetos',
      'grupos': [grupo('cofre', 6, contenido: 10), grupo('manzana', 10)],
    },
  },
  {
    'lugar': 'montana',
    'momento': 'dia',
    'personajes': ['aristoteles', 'companero'],
    'decorado': ['nube'],
    'cantidades': {
      'tipo': 'balanza',
      'izquierda': [grupo('cofre', 6), grupo('llave', 8)],
      'derecha': [grupo('llave', 20)],
    },
  },
  {
    'lugar': 'templo',
    'momento': 'atardecer',
    'personajes': ['aristoteles', 'companero'],
    'decorado': <String>[],
    'cantidades': {
      'tipo': 'objetos',
      'grupos': [grupo('concha', 9), grupo('moneda', 4, quitar: true)],
    },
  },
];

class BackendConHistoria {
  int resueltas = 0;

  http.Response call(http.Request pedido) => switch (pedido.url.path) {
    '/historias/siguiente' => responder(201, _historia),
    '/historias/9' => responder(200, _historia),
    final ruta when ruta.endsWith('/respuesta') => () {
      resueltas++;
      return responder(200, {
        'correcto': true,
        'mensaje': '¡Muy bien!',
        'explicacion': null,
        'cambio_de_dracmas': 10,
        'dracmas': 40 + resueltas * 10,
        'racha': 1,
        'reto': null,
      });
    }(),
    _ => backendNormal(pedido),
  };

  Map<String, dynamic> get _historia => {
    'id': 9,
    'tema': 'enteros',
    'titulo': 'El tesoro del puerto',
    'escena_actual': resueltas == 5 ? null : resueltas + 1,
    'escenas': [
      for (final (i, dibujo) in dibujos.indexed)
        {
          'numero': i + 1,
          'resuelta': i < resueltas,
          'titulo': 'Título ${i + 1}',
          'texto': 'Texto ${i + 1}',
          'dibujo': {...dibujo, 'descripcion': 'Descripción ${i + 1}'},
          'ejercicio': i == resueltas
              ? {
                  'id': 100 + i,
                  'enunciado': 'Pregunta ${i + 1}',
                  'opciones': ['1', '2', '3', '4'],
                  'pistas_usadas': 0,
                  'pistas_vistas': <String>[],
                  'pistas_en_total': 3,
                  'sin_tiempo': false,
                }
              : null,
        },
    ],
  };
}

Future<void> abrirHistoria(WidgetTester tester) async {
  await tocar(tester, 'Práctica');
  await tocar(tester, 'Vivir una historia');
  await tocar(tester, 'Enteros');
}

void main() {
  testWidgets('se viven las cinco escenas hasta el final', (tester) async {
    await abrir(tester, BackendConHistoria().call, token: 'abc');
    await abrirHistoria(tester);
    expect(find.text('El tesoro del puerto'), findsOneWidget);
    for (var n = 1; n <= 5; n++) {
      expect(find.text('Escena $n de 5'), findsOneWidget);
      expect(find.text('Pregunta $n'), findsOneWidget);
      expect(find.bySemanticsLabel('Descripción $n'), findsOneWidget);
      expect(find.byType(EscenaDeHistoria), findsOneWidget);
      expect(find.byType(Cantidades), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tocar(tester, '2');
      await tocar(tester, 'Responder');
      await tocar(tester, n == 5 ? 'Ver el final' : 'Seguir la historia');
    }
    expect(find.textContaining('¡Terminaste la historia!'), findsOneWidget);
    await tocar(tester, 'Volver');
    expect(find.text('Elige una isla y vive una historia.'), findsOneWidget);
  });

  testWidgets('si no hay una historia, se explica', (tester) async {
    await abrir(
      tester,
      (pedido) => pedido.url.path == '/historias/siguiente'
          ? responder(404, {'detail': 'Todavía no hay una historia nueva en esta isla.'})
          : backendNormal(pedido),
      token: 'abc',
    );
    await abrirHistoria(tester);
    expect(find.text('Todavía no hay una historia nueva en esta isla.'), findsOneWidget);
  });

  testWidgets('con letra muy grande las escenas caben en la pantalla', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrir(tester, BackendConHistoria().call, token: 'abc');
    await abrirHistoria(tester);
    for (var n = 1; n <= 5; n++) {
      await tocar(tester, '2');
      await tocar(tester, 'Responder');
      await tocar(tester, n == 5 ? 'Ver el final' : 'Seguir la historia');
    }
    expect(tester.takeException(), isNull);
  });
}
