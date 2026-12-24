// Prueba el reto de dracmas y la tienda con un backend de mentira: no necesita Docker.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';
import 'ejercicio_test.dart' show BackendConEjercicio;

/// Tenía 40 dracmas, ganó 65 en cinco ejercicios y le falta responder el reto.
class BackendConReto {
  int dracmas = 105;
  bool pendiente = true;
  final compras = <String>{};
  Map<String, dynamic> avatar = {};

  static const articulos = {'gafas': 15, 'bufanda': 200, 'noche': 60, 'luna': 50, 'cohete': 5};

  http.Response call(http.Request pedido) {
    final ruta = '${pedido.method} ${pedido.url.path}';
    switch (ruta) {
      case 'GET /yo':
        return responder(200, {...cuentaDeAna, 'dracmas': dracmas, 'avatar': avatar});
      case 'GET /retos/pendiente':
        return responder(200, {
          'reto': pendiente ? {'id': 3, 'cuenta': '40 + 65', 'premio': 16} : null,
        });
      case 'POST /retos/3/respuesta':
        if (!pendiente) return responder(409, {'detail': 'Ya respondiste este reto.'});
        pendiente = false;
        final correcto = jsonDecode(pedido.body)['total'] == 105;
        dracmas += correcto ? 16 : -16;
        return responder(200, {
          'correcto': correcto,
          'mensaje': correcto ? '¡Muy bien! 40 + 65 = 105.' : 'Casi. 40 + 65 = 105.',
          'cambio_de_dracmas': correcto ? 16 : -16,
          'dracmas': dracmas,
        });
      case 'GET /tienda':
        return responder(200, {
          'dracmas': dracmas,
          'articulos': [
            for (final MapEntry(key: id, value: precio) in articulos.entries)
              {
                'id': id,
                'nombre': 'Un $id',
                'tipo': 'accesorio',
                'precio': precio,
                'es_mio': compras.contains(id),
              },
          ],
        });
      case 'POST /tienda/gafas/compra':
        if (!compras.add('gafas')) return responder(409, {'detail': 'Ya tienes este artículo.'});
        dracmas -= 15;
        return responder(201, {'dracmas': dracmas});
      case 'PATCH /yo/perfil':
        avatar = jsonDecode(pedido.body)['avatar'] as Map<String, dynamic>;
        return responder(200, {'companero': 'sofia', 'avatar': avatar, 'configuracion': {}});
      default:
        return backendNormal(pedido);
    }
  }
}

void main() {
  late BackendConReto backend;
  setUp(() => backend = BackendConReto());

  testWidgets('el reto pendiente se retoma sin mostrar el total', (tester) async {
    await abrir(tester, backend.call, token: 'abc');
    expect(find.textContaining('105'), findsNothing);
    await tocar(tester, 'Reto de dracmas');
    expect(find.text('40 + 65 = ?'), findsOneWidget);
    expect(find.text('Si aciertas, ganas 16 dracmas. Si no, pierdes 16.'), findsOneWidget);
    expect(find.textContaining('105'), findsNothing);

    await escribir(tester, ['105']);
    await tocar(tester, 'Responder');
    expect(find.text('¡Muy bien! 40 + 65 = 105.'), findsOneWidget);
    expect(find.text('+16 dracmas'), findsOneWidget);
    await tocar(tester, 'Seguir');
    expect(find.text('Dracmas: 121'), findsOneWidget);
    expect(find.text('Reto de dracmas'), findsNothing);
  });

  testWidgets('al fallar el reto se explica con calma', (tester) async {
    await abrir(tester, backend.call, token: 'abc');
    await tocar(tester, 'Reto de dracmas');
    await escribir(tester, ['100']);
    await tocar(tester, 'Responder');
    expect(find.text('Casi. 40 + 65 = 105.'), findsOneWidget);
    expect(find.text('-16 dracmas'), findsOneWidget);
  });

  testWidgets('sin un número no se gasta el intento', (tester) async {
    await abrir(tester, backend.call, token: 'abc');
    await tocar(tester, 'Reto de dracmas');
    await tocar(tester, 'Responder');
    expect(find.text('Escribe solo el número. Ejemplo: 20'), findsOneWidget);
    expect(backend.pendiente, isTrue);
  });

  testWidgets('si se corta internet al responder el reto, no queda trabado', (tester) async {
    var cortado = false;
    await abrir(tester, (pedido) {
      final respuesta = backend(pedido);
      if (!cortado && pedido.url.path == '/retos/3/respuesta') {
        cortado = true;
        throw http.ClientException('sin internet');
      }
      return respuesta;
    }, token: 'abc');
    await tocar(tester, 'Reto de dracmas');
    await escribir(tester, ['105']);
    await tocar(tester, 'Responder');
    expect(find.textContaining('No pudimos conectarnos'), findsOneWidget);
    await tocar(tester, 'Responder');
    expect(find.text('Ya respondiste este reto.'), findsOneWidget);
    await tocar(tester, 'Seguir');
    expect(find.text('Dracmas: 121'), findsOneWidget);
  });

  testWidgets('al quinto ejercicio aparece el reto y se oculta el total', (tester) async {
    final conEjercicio = BackendConEjercicio();
    await abrir(tester, (pedido) {
      final respuesta = conEjercicio(pedido);
      if (!pedido.url.path.endsWith('/respuesta')) return respuesta;
      return responder(200, {
        ...jsonDecode(utf8.decode(respuesta.bodyBytes)) as Map<String, dynamic>,
        'reto': {'id': 3, 'cuenta': '0 + 55', 'premio': 14},
      });
    }, token: 'abc');
    await tocar(tester, 'Enteros');
    await tocar(tester, '-7');
    await tocar(tester, 'Responder');
    expect(find.text('+15 dracmas'), findsOneWidget);
    expect(find.text('Dracmas: 55'), findsNothing);
    expect(find.text('Otro ejercicio'), findsNothing);
    await tocar(tester, 'Ir al reto');
    expect(find.text('0 + 55 = ?'), findsOneWidget);
  });

  testWidgets('comprar pide confirmar, y luego se puede usar y dejar de usar', (tester) async {
    backend.pendiente = false;
    await abrir(tester, backend.call, token: 'abc');
    await tocar(tester, 'Tienda');
    expect(find.text('Te faltan 95 dracmas.'), findsOneWidget);
    // Algo que esta versión no sabe dibujar no aparece.
    expect(find.text('Un cohete'), findsNothing);

    Future<void> tocarComprar() async {
      await tester.ensureVisible(find.text('Comprar').first);
      await tester.tap(find.text('Comprar').first);
      await tester.pumpAndSettle();
    }

    await tocarComprar();
    expect(find.text('Cuesta 15 dracmas.'), findsOneWidget);
    await tocar(tester, 'No');
    expect(backend.compras, isEmpty);

    await tocarComprar();
    await tocar(tester, 'Sí');
    expect(backend.compras, {'gafas'});
    expect(find.text('Dracmas: 90'), findsOneWidget);

    backend.avatar = {};
    await tocar(tester, 'Usar');
    expect(backend.avatar, {'accesorio': 'gafas'});
    expect(find.text('Lo estás usando'), findsOneWidget);
    await tocar(tester, 'Dejar de usar');
    expect(backend.avatar, isEmpty);
  });

  testWidgets('con un reto abierto no se compra ni se habla del saldo', (tester) async {
    await abrir(tester, backend.call, token: 'abc');
    await tocar(tester, 'Tienda');
    expect(find.textContaining('Primero resuelve tu reto'), findsOneWidget);
    expect(find.textContaining('Te faltan'), findsNothing);
    final boton = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Comprar').first);
    expect(boton.onPressed, isNull);
  });

  testWidgets('con letra muy grande el reto y la tienda caben en la pantalla', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrir(tester, backend.call, token: 'abc');
    await tocar(tester, 'Tienda');
    await tocar(tester, 'Reto de dracmas');
    await escribir(tester, ['105']);
    await tocar(tester, 'Responder');
    expect(tester.takeException(), isNull);
  });
}
