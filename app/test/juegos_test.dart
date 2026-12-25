// Prueba Rompecabezas y Laberinto con un backend de mentira: no necesita Docker.
import 'package:aristoteles/widgets/texto_con_x.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';
import 'memoria_test.dart' show parejas;

const cruces = [
  {
    'pregunta': r'$-3 + 5$',
    'caminos': ['-4', r'$4 - 2$', '8'],
    'correcto': 1,
  },
  {
    'pregunta': r'$2 × (-3)$',
    'caminos': [r'$-1 - 5$', '6', '-5'],
    'correcto': 0,
  },
  {
    'pregunta': r'$10 - 4$',
    'caminos': ['4', '14', r'$3 + 3$'],
    'correcto': 2,
  },
];

http.Response backendConJuegos(http.Request pedido) => switch (pedido.url.path) {
  '/yo/avance' => responder(200, [
    for (final tema in temas)
      {
        ...isla(tema),
        if (tema == 'enteros') 'juegos': ['memoria', 'rompecabezas', 'laberinto', 'uno_nuevo'],
      },
  ]),
  '/juegos/rompecabezas' => responder(201, {
    'id': 1,
    'tema': 'enteros',
    'parejas': [
      for (final MapEntry(:key, :value) in parejas.entries) {'pregunta': key, 'respuesta': value},
    ],
  }),
  '/juegos/laberinto' => responder(201, {'id': 2, 'tema': 'enteros', 'cruces': cruces}),
  // Ya ganó hoy todo lo que se puede ganar jugando.
  '/juegos/rompecabezas/1/terminado' => responder(200, {'cambio_de_dracmas': 0, 'dracmas': 40}),
  '/juegos/laberinto/2/terminado' => responder(200, {'cambio_de_dracmas': 10, 'dracmas': 50}),
  _ => backendNormal(pedido),
};

Future<void> abrirJuego(WidgetTester tester, String nombre) async {
  await abrir(tester, backendConJuegos, token: 'abc');
  await tocar(tester, 'Práctica');
  await tocar(tester, nombre);
  await tocar(tester, 'Enteros');
}

Future<void> tocarOperacion(WidgetTester tester, String texto) async {
  final pieza = find.byWidgetPredicate(
    (parte) => parte is OperacionAngosta && parte.texto == texto,
  );
  await tester.ensureVisible(pieza);
  // El toque lo recibe la tarjeta que la envuelve.
  await tester.tap(pieza, warnIfMissed: false);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el rompecabezas se arma poniendo cada pieza en su hueco', (tester) async {
    await abrirJuego(tester, 'Rompecabezas');
    await tocarOperacion(tester, '2');
    expect(find.text('Primero toca una pieza.'), findsOneWidget);

    await tocarOperacion(tester, r'$-3 + 5$');
    await tocarOperacion(tester, '9');
    expect(find.text('Ese no es su hueco. Prueba en otro.'), findsOneWidget);
    // No tiene que volver a elegir la pieza.
    await tocarOperacion(tester, '2');
    expect(find.text('Piezas puestas: 1 de 4'), findsOneWidget);

    await tocar(tester, 'Pista (quedan 3)');
    await tocar(tester, 'Aquí');
    expect(find.text('Piezas puestas: 2 de 4'), findsOneWidget);
    for (final MapEntry(:key, :value) in parejas.entries) {
      final hueco = find.byWidgetPredicate(
        (parte) => parte is OperacionAngosta && parte.texto == value,
      );
      if (hueco.evaluate().isEmpty) continue;
      await tocarOperacion(tester, key);
      await tocarOperacion(tester, value);
    }
    expect(find.text('¡Muy bien! Terminaste el juego.'), findsOneWidget);
    // Sin premio no se dice "+0".
    expect(find.textContaining('+0'), findsNothing);
    expect(find.text('Jugar otra vez'), findsOneWidget);
  });

  testWidgets('en el laberinto se avanza por el camino que vale lo mismo', (tester) async {
    await abrirJuego(tester, 'Laberinto');
    expect(find.text('Cruce 1 de 3'), findsOneWidget);
    await tocar(tester, '−4');
    expect(find.text('Por ahí no se puede pasar. Prueba otro camino.'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Cerrado')), findsOneWidget);
    await tocar(tester, '4 − 2');
    await tocar(tester, 'Ir al siguiente cruce');

    // Dos pistas dejan un solo camino, y ya no se ofrecen más.
    await tocar(tester, 'Pista (quedan 3)');
    await tocar(tester, 'Pista (quedan 2)');
    expect(find.textContaining('Pista'), findsNothing);
    await tocar(tester, '−1 − 5');
    await tocar(tester, 'Ir al siguiente cruce');

    await tocar(tester, '3 + 3');
    expect(find.text('¡Muy bien! Terminaste el juego.'), findsOneWidget);
    expect(find.text('Dracmas: 50'), findsOneWidget);
  });

  testWidgets('caben en un celular pequeño con letra muy grande', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final nombre in ['Rompecabezas', 'Laberinto']) {
      await abrirJuego(tester, nombre);
      await tocar(tester, 'Pista (quedan 3)');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
