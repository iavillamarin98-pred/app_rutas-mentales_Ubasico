// Prueba el juego Memoria con un backend de mentira: no necesita Docker.
import 'dart:convert';

import 'package:aristoteles/widgets/texto_con_x.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

const parejas = {r'$-3 + 5$': '2', r'$4 × (-2)$': '-8', r'$-14 + 7$': '-7', r'$6 - (-3)$': '9'};

class BackendConMemoria {
  int partidas = 0;

  /// Lo que responde al terminar. 200 = da el premio.
  int alTerminar = 200;

  http.Response call(http.Request pedido) => switch (pedido.url.path) {
    '/yo/avance' => responder(200, [
      for (final tema in temas)
        {
          ...isla(tema),
          if (tema == 'enteros') 'juegos': ['memoria'],
        },
    ]),
    '/juegos/memoria' => responder(201, {
      'id': ++partidas,
      'tema': jsonDecode(pedido.body)['tema'],
      'parejas': [
        for (final MapEntry(:key, :value) in parejas.entries) {'pregunta': key, 'respuesta': value},
      ],
    }),
    final ruta when ruta.endsWith('/terminado') => switch (alTerminar) {
      200 => responder(200, {'cambio_de_dracmas': 10, 'dracmas': 50}),
      final codigo => responder(codigo, {'detail': 'Esa partida ya terminó.'}),
    },
    _ => backendNormal(pedido),
  };
}

Future<void> abrirJuego(WidgetTester tester, BackendConMemoria backend) async {
  await abrir(tester, backend.call, token: 'abc');
  await tocar(tester, 'Práctica');
  await tocar(tester, 'Memoria');
  // Solo la isla que tiene el juego.
  expect(find.text('Balanza'), findsNothing);
  await tocar(tester, 'Enteros');
}

Future<void> aLaVista(WidgetTester tester) async {
  await tester.ensureVisible(find.byType(Switch));
  await tester.tap(find.byType(Switch));
  await tester.pumpAndSettle();
}

/// La carta con esa operación o ese resultado, a la vista.
Finder carta(String texto) =>
    find.byWidgetPredicate((parte) => parte is OperacionAngosta && parte.texto == texto);

Future<void> voltear(WidgetTester tester, String texto) async {
  await tester.ensureVisible(carta(texto));
  // El toque lo recibe la tarjeta que la envuelve.
  await tester.tap(carta(texto), warnIfMissed: false);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('uniendo todas las parejas gana dracmas y puede jugar otra vez', (tester) async {
    await abrirJuego(tester, BackendConMemoria());
    expect(find.byIcon(Icons.diamond_outlined), findsNWidgets(8));
    await aLaVista(tester);
    expect(find.byIcon(Icons.diamond_outlined), findsNothing);
    for (final MapEntry(:key, :value) in parejas.entries) {
      await voltear(tester, key);
      await voltear(tester, value);
    }
    expect(find.text('¡Muy bien! Encontraste todas las parejas.'), findsOneWidget);
    expect(find.text('Dracmas: 50'), findsOneWidget);
    expect(pedidos.where((p) => p == 'POST /juegos/memoria/1/terminado'), hasLength(1));

    await tocar(tester, 'Jugar otra vez');
    expect(find.text('Parejas encontradas: 0 de 4'), findsOneWidget);
    // Se recuerda que prefiere las cartas a la vista.
    expect(find.byIcon(Icons.diamond_outlined), findsNothing);
  });

  testWidgets('si no son pareja, las cartas siguen a la vista hasta tocar otra', (tester) async {
    await abrirJuego(tester, BackendConMemoria());
    final tapadas = find.byIcon(Icons.diamond_outlined);
    // La pista voltea una operación y señala su resultado: se toca uno que no es.
    await tocar(tester, 'Pista (quedan 3)');
    expect(tapadas, findsNWidgets(7));
    expect(find.text('Aquí'), findsOneWidget);
    final senalada = tester.getCenter(find.text('Aquí')).dy;
    final otra = [
      for (var i = 0; i < 7; i++)
        if (tester.getCenter(tapadas.at(i)).dx > 400 &&
            (tester.getCenter(tapadas.at(i)).dy - senalada).abs() > 50)
          i,
    ].first;
    await tester.tap(tapadas.at(otra));
    await tester.pumpAndSettle();
    expect(find.text('No son pareja. Míralas con calma y toca otra carta.'), findsOneWidget);
    // Sin límite de tiempo.
    await tester.pump(const Duration(minutes: 5));
    expect(tapadas, findsNWidgets(6));
    expect(find.text('Pista (quedan 2)'), findsOneWidget);
  });

  testWidgets('la pista lleva a una pareja', (tester) async {
    await abrirJuego(tester, BackendConMemoria());
    await tocar(tester, 'Pista (quedan 3)');
    await tocar(tester, 'Aquí');
    expect(find.text('Parejas encontradas: 1 de 4'), findsOneWidget);
    expect(find.text('Aquí'), findsNothing);
  });

  testWidgets('si falla el guardado, se vuelve a probar sin perder el juego', (tester) async {
    final backend = BackendConMemoria()..alTerminar = 500;
    await abrirJuego(tester, backend);
    await aLaVista(tester);
    for (final MapEntry(:key, :value) in parejas.entries) {
      await voltear(tester, value);
      await voltear(tester, key);
    }
    expect(find.text('Jugar otra vez'), findsNothing);
    // La primera vez sí se había guardado.
    backend.alTerminar = 409;
    await tocar(tester, 'Volver a probar');
    expect(find.text('Jugar otra vez'), findsOneWidget);
  });

  testWidgets('sin el dato del backend, el juego no aparece', (tester) async {
    await abrir(tester, backendNormal, token: 'abc');
    await tocar(tester, 'Práctica');
    expect(find.text('Memoria'), findsNothing);
  });

  testWidgets('cabe en un celular pequeño con letra muy grande', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrirJuego(tester, BackendConMemoria());
    await aLaVista(tester);
    expect(tester.takeException(), isNull);
  });
}
