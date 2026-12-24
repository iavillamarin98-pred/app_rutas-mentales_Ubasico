// Prueba las pantallas de cuentas con un backend de mentira: no necesita Docker.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

void main() {
  testWidgets('registrarse guarda la sesión, y salir la borra', (tester) async {
    String? grado;
    await abrir(tester, (pedido) {
      if (pedido.url.path == '/cuentas/estudiantes') {
        grado = (jsonDecode(pedido.body) as Map)['grado'] as String?;
      }
      return backendNormal(pedido);
    });
    await tocar(tester, 'Empezar');
    await tocar(tester, '9.º EGB');
    await escribir(tester, ['ana', 'ana@gmail.com', 'secreta123']);
    await tocar(tester, 'Continuar');
    await escribir(tester, ['123456']);
    await tocar(tester, 'Crear mi cuenta');

    expect(grado, '9egb');
    expect(find.text('¡Hola, ana!'), findsOneWidget);
    expect(find.text('Dracmas: 40'), findsOneWidget);
    expect(almacen.token, 'abc');

    await tocar(tester, 'Perfil');
    await tocar(tester, 'Cerrar sesión');
    expect(find.text('Empezar'), findsOneWidget);
    expect(almacen.token, isNull);
  });

  testWidgets('los datos incompletos no se envían', (tester) async {
    await abrir(tester, backendNormal);
    await tocar(tester, 'Empezar');
    await tocar(tester, '9.º EGB');
    await escribir(tester, ['a b', 'ana', '123']);
    await tocar(tester, 'Continuar');

    expect(find.text('Escribe 8 letras o números, o más.'), findsOneWidget);
    expect(pedidos, ['GET /grados']);
  });

  testWidgets('un correo que no es Gmail se explica en español', (tester) async {
    await abrir(
      tester,
      (pedido) => pedido.method == 'GET'
          ? backendNormal(pedido)
          : responder(422, {
              'detail': [
                {
                  'loc': ['body', 'correo'],
                  'msg': 'Value error',
                },
              ],
            }),
    );
    await tocar(tester, 'Empezar');
    await tocar(tester, '9.º EGB');
    await escribir(tester, ['ana', 'ana@otro.com', 'secreta123']);
    await tocar(tester, 'Continuar');

    expect(find.textContaining('Usa un correo de Gmail'), findsOneWidget);
  });

  testWidgets('si el apodo ya existe, se cambia sin pedir otro código', (tester) async {
    await abrir(tester, (pedido) {
      if (pedido.url.path == '/cuentas/estudiantes' && pedido.body.contains('"ana"')) {
        return responder(409, {'detail': 'Ese apodo o ese correo ya está registrado.'});
      }
      return backendNormal(pedido);
    });
    await tocar(tester, 'Empezar');
    await tocar(tester, '9.º EGB');
    await escribir(tester, ['ana', 'ana@gmail.com', 'secreta123']);
    await tocar(tester, 'Continuar');
    await escribir(tester, ['123456']);
    await tocar(tester, 'Crear mi cuenta');
    expect(find.textContaining('ya está registrado'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await escribir(tester, ['ana2']);
    await tocar(tester, 'Continuar');
    await escribir(tester, ['123456']);
    await tocar(tester, 'Crear mi cuenta');
    expect(find.text('¡Hola, ana!'), findsOneWidget);
    expect(pedidos.where((p) => p == 'POST /cuentas/codigo'), hasLength(1));
  });

  testWidgets('pedir otro código se activa después de 60 segundos', (tester) async {
    await abrir(tester, backendNormal);
    await tocar(tester, 'Empezar');
    await tocar(tester, '9.º EGB');
    await escribir(tester, ['ana', 'ana@gmail.com', 'secreta123']);
    await tocar(tester, 'Continuar');
    expect(find.text('Pedir otro código'), findsNothing);

    await tester.pump(const Duration(seconds: 61));
    await tocar(tester, 'Pedir otro código');
    expect(pedidos.where((p) => p == 'POST /cuentas/codigo'), hasLength(2));
    expect(find.text('Pedir otro código'), findsNothing);
  });

  testWidgets('una contraseña equivocada muestra la frase del backend', (tester) async {
    await abrir(
      tester,
      (_) => responder(401, {'detail': 'El usuario o la contraseña no coinciden.'}),
    );
    await tocar(tester, 'Ya tengo cuenta');
    await escribir(tester, ['ana', 'otra']);
    await tocar(tester, 'Entrar');

    expect(find.text('El usuario o la contraseña no coinciden.'), findsOneWidget);
  });

  testWidgets('recuperar la cuenta con el código deja la sesión iniciada', (tester) async {
    await abrir(tester, backendNormal);
    await tocar(tester, 'Ya tengo cuenta');
    await tocar(tester, 'Olvidé mi contraseña');
    await escribir(tester, ['ana@gmail.com']);
    await tocar(tester, 'Enviar código');
    await escribir(tester, ['123456', 'nueva1234']);
    await tocar(tester, 'Guardar y entrar');

    expect(find.text('¡Hola, ana!'), findsOneWidget);
    expect(pedidos, [
      'POST /recuperacion',
      'POST /recuperacion/confirmar',
      'GET /yo',
      'GET /retos/pendiente',
      'GET /yo/avance',
    ]);
  });

  testWidgets('sin internet no se pierde la sesión guardada', (tester) async {
    var hayInternet = false;
    await abrir(tester, (pedido) {
      if (!hayInternet) throw http.ClientException('sin internet');
      return backendNormal(pedido);
    }, token: 'abc');
    expect(find.text('No hay conexión'), findsOneWidget);
    expect(almacen.token, 'abc');

    hayInternet = true;
    await tocar(tester, 'Volver a probar');
    expect(find.text('¡Hola, ana!'), findsOneWidget);
  });

  testWidgets('una sesión vencida vuelve a la bienvenida', (tester) async {
    await abrir(tester, (_) => responder(401, {'detail': 'Inicia sesión.'}), token: 'viejo');
    expect(find.text('Empezar'), findsOneWidget);
    expect(almacen.token, isNull);
  });

  testWidgets('con letra muy grande nada se sale de la pantalla', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrir(tester, backendNormal, token: 'abc');
    expect(tester.takeException(), isNull);
    await tocar(tester, 'Perfil');
    await tocar(tester, 'Cerrar sesión');
    expect(tester.takeException(), isNull);
  });
}
