// Prueba el avatar propio con un backend de mentira: no necesita Docker.
import 'dart:convert';

import 'package:aristoteles/widgets/avatar_propio.dart';
import 'package:aristoteles/widgets/dibujo_companero.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

/// Guarda el perfil como el backend: cada campo enviado reemplaza al anterior.
class BackendConPerfil {
  BackendConPerfil(Map<String, dynamic> cambios) : cuenta = {...cuentaDeAna, ...cambios};

  Map<String, dynamic> cuenta;

  http.Response call(http.Request pedido) {
    if (pedido.url.path == '/yo/perfil') {
      cuenta = {...cuenta, ...jsonDecode(pedido.body) as Map<String, dynamic>};
      return responder(200, {'companero': cuenta['companero'], 'avatar': cuenta['avatar']});
    }
    return pedido.url.path == '/yo' ? responder(200, cuenta) : backendNormal(pedido);
  }
}

Finder dibujado(Personaje personaje) =>
    find.byWidgetPredicate((parte) => parte is DibujoCompanero && parte.companero == personaje);

void main() {
  testWidgets('una cuenta nueva crea su avatar y entra al mapa', (tester) async {
    final backend = BackendConPerfil({'companero': null});
    await abrir(tester, backend.call, token: 'abc');
    await tocar(tester, 'Crear mi avatar');
    for (final parte in ['Tono 5', 'Rizado', 'Negro', 'Verde']) {
      await tocar(tester, parte);
    }
    await tocar(tester, 'Usar este avatar');
    expect(backend.cuenta['avatar'], {
      'piel': 'tono5',
      'peinado': 'rizado',
      'cabello': 'negro',
      'ropa': 'verde',
    });
    expect(find.text('¡Hola, ana!'), findsOneWidget);
    expect(
      dibujado(
        const AvatarPropio(
          piel: Piel.tono5,
          peinado: Peinado.rizado,
          cabello: ColorDeCabello.negro,
          ropa: Ropa.verde,
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('el avatar conserva lo de la tienda, y se puede volver a un compañero', (
    tester,
  ) async {
    final backend = BackendConPerfil({
      'avatar': {'accesorio': 'gafas', 'fondo': 'playa'},
    });
    await abrir(tester, backend.call, token: 'abc');
    await tocar(tester, 'Perfil');
    await tocar(tester, 'Cambiar compañero o avatar');
    await tocar(tester, 'Crear mi avatar');
    await tocar(tester, 'Usar este avatar');
    expect(backend.cuenta['companero'], isNull);
    expect(backend.cuenta['avatar'], containsPair('accesorio', 'gafas'));
    expect(backend.cuenta['avatar'], containsPair('fondo', 'playa'));
    expect(find.text('Viajas con tu avatar'), findsOneWidget);

    await tocar(tester, 'Cambiar compañero o avatar');
    await tocar(tester, 'Rutín');
    await tocar(tester, 'Continuar');
    expect(find.text('Viajas con Rutín'), findsOneWidget);
    // Su avatar sigue guardado para cuando quiera volver.
    await tocar(tester, 'Cambiar compañero o avatar');
    await tocar(tester, 'Tu avatar');
    await tocar(tester, 'Continuar');
    expect(find.text('Viajas con tu avatar'), findsOneWidget);
  });

  test('una parte desconocida no rompe el avatar', () {
    final avatar = AvatarPropio.guardado({
      'avatar': {'piel': 'tono2', 'peinado': 'uno_nuevo'},
    });
    expect(avatar, const AvatarPropio(piel: Piel.tono2));
  });

  testWidgets('cabe en un celular pequeño con letra muy grande', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrir(tester, BackendConPerfil({'companero': null}).call, token: 'abc');
    await tocar(tester, 'Crear mi avatar');
    await tocar(tester, 'Coletas');
    expect(tester.takeException(), isNull);
  });
}
