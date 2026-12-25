// Prueba las historias con un backend de mentira: no necesita Docker.
import 'dart:convert';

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

  testWidgets('mientras la IA escribe se espera, y si falla se puede reintentar', (tester) async {
    // Sin animaciones: si no, la pluma no dejaría de moverse.
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final lista = BackendConHistoria();
    var estado = 'escribiendo';
    var escritas = 0;
    await abrir(tester, (pedido) {
      final respuesta = lista(pedido);
      if (!pedido.url.path.startsWith('/historias/')) return respuesta;
      return agregar(respuesta, {
        'estado': estado,
        'titulo': escritas == 0 ? null : 'El tesoro del puerto',
        'total_escenas': 5,
        'escenas': (jsonDecode(utf8.decode(respuesta.bodyBytes))['escenas'] as List)
            .take(escritas)
            .toList(),
      });
    }, token: 'abc');
    int consultas() => pedidos.where((p) => p == 'GET /historias/9').length;
    Future<void> esperar() async {
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    }

    await abrirHistoria(tester);
    expect(find.text('Aristóteles está escribiendo tu historia'), findsOneWidget);
    await esperar();
    expect(consultas(), 1);
    escritas = 1;
    await esperar();
    expect(find.text('Escena 1 de 5'), findsOneWidget);
    // Con la escena lista ya no se pregunta más.
    await esperar();
    expect(consultas(), 2);

    await tocar(tester, '2');
    await tocar(tester, 'Responder');
    await tocar(tester, 'Seguir la historia');
    expect(find.text('Aristóteles está escribiendo lo que sigue'), findsOneWidget);
    estado = 'fallida';
    await esperar();
    expect(find.textContaining('no pudo escribir la historia'), findsOneWidget);
    estado = 'lista';
    escritas = 5;
    await tocar(tester, 'Intentar otra vez');
    expect(find.text('Escena 2 de 5'), findsOneWidget);
  });

  testWidgets('al salir mientras se escribe, se deja de preguntar', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final lista = BackendConHistoria();
    await abrir(tester, (pedido) {
      final respuesta = lista(pedido);
      if (!pedido.url.path.startsWith('/historias/')) return respuesta;
      return agregar(respuesta, {'estado': 'escribiendo', 'titulo': null, 'escenas': <Object>[]});
    }, token: 'abc');
    await abrirHistoria(tester);
    await volver(tester);
    await tester.pump(const Duration(seconds: 10));
    expect(pedidos, isNot(contains('GET /historias/9')));
  });
}
