// Prueba la configuración y las traducciones con un backend de mentira.
import 'dart:convert';
import 'dart:io';

import 'package:aristoteles/servicios/ajustes.dart';
import 'package:aristoteles/servicios/idioma.dart';
import 'package:aristoteles/servicios/textos.dart';
import 'package:aristoteles/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

/// Contraste entre dos colores, como lo mide WCAG. Para leer bien hace falta 4.5 o más.
double contraste(Color a, Color b) {
  final (x, y) = (a.computeLuminance() + 0.05, b.computeLuminance() + 0.05);
  return x > y ? x / y : y / x;
}

void main() {
  late Map<String, dynamic> enLaCuenta;
  late List<String?> idiomas;
  late bool hayInternet;
  setUp(() {
    enLaCuenta = {};
    idiomas = [];
    hayInternet = true;
    Idioma.actual = Idioma.es;
  });
  tearDown(() => Idioma.actual = Idioma.es);

  http.Response backend(http.Request pedido) {
    idiomas.add(pedido.headers['Accept-Language']);
    if (pedido.url.path == '/yo') {
      return responder(200, {...cuentaDeAna, 'configuracion': enLaCuenta});
    }
    if (pedido.url.path == '/yo/perfil') {
      if (!hayInternet) return responder(503, {});
      enLaCuenta = (jsonDecode(pedido.body) as Map)['configuracion'] as Map<String, dynamic>;
      return responder(200, {'configuracion': enLaCuenta});
    }
    return backendNormal(pedido);
  }

  Future<void> abrirAjustes(WidgetTester tester) async {
    await abrir(tester, backend, token: 'abc');
    await tocar(tester, 'Perfil');
    await tocar(tester, 'Configuración');
  }

  Future<void> elegir(WidgetTester tester, String antes, String nuevo) async {
    await tocar(tester, antes);
    await tester.tap(find.text(nuevo).last);
    await tester.pumpAndSettle();
  }

  testWidgets('al cambiar el idioma cambia toda la app y se avisa al backend', (tester) async {
    await abrirAjustes(tester);
    await elegir(tester, 'Español', 'English');
    expect(find.text('Settings'), findsOneWidget);
    expect(enLaCuenta, {'idioma': 'en'});
    await volver(tester);
    // La pantalla de abajo ya estaba abierta y también cambió.
    expect(find.text('Your achievements'), findsOneWidget);
    expect(find.text('Map'), findsOneWidget);
    expect(idiomas.first, 'es');
    expect(idiomas.last, 'en');
  });

  testWidgets('tema oscuro, letra y dislexia se aplican y se pueden quitar', (tester) async {
    await abrirAjustes(tester);
    ThemeData tema() => Theme.of(tester.element(find.text('Configuración').first));
    await elegir(tester, 'Claro', 'Oscuro');
    expect(tema().brightness, Brightness.dark);
    expect(tema().scaffoldBackgroundColor, Paleta.noche.fondo);
    await elegir(tester, 'Normal', 'Muy grande');
    final escala = MediaQuery.textScalerOf(tester.element(find.text('Configuración').first));
    expect(escala.scale(10), 14);
    await tocar(tester, 'Modo dislexia');
    expect(tema().textTheme.bodyLarge!.letterSpacing, greaterThan(0));
    expect(find.text('Estilo de letra'), findsNothing);
    expect(enLaCuenta, {'tema': 'oscuro', 'tamano_letra': 'muyGrande', 'modo_dislexia': true});
    await tocar(tester, 'Volver a lo normal');
    expect(tema().brightness, Brightness.light);
    expect(enLaCuenta, isEmpty);
  });

  testWidgets('la configuración de la cuenta llega a un celular nuevo', (tester) async {
    enLaCuenta = {'idioma': 'pt', 'tema': 'oscuro'};
    await abrir(tester, backend, token: 'abc');
    expect(find.text('Olá, ana!'), findsOneWidget);
    expect(jsonDecode(almacen.ajustes!)['valores'], enLaCuenta);
  });

  testWidgets('sin internet, el cambio se ve y se envía la próxima vez', (tester) async {
    await abrirAjustes(tester);
    hayInternet = false;
    await tocar(tester, 'Alto contraste');
    expect(enLaCuenta, isEmpty);
    final guardado = almacen.ajustes;
    final ajustes = Ajustes()..leer(guardado);
    expect(ajustes.contraste, isTrue);
    expect(ajustes.pendiente, isTrue);
  });

  testWidgets('se puede configurar antes de entrar', (tester) async {
    await abrir(tester, backend);
    await tocar(tester, 'Configuración');
    await elegir(tester, 'Español', 'Português');
    await volver(tester);
    expect(find.text('Já tenho conta'), findsOneWidget);
    expect(pedidos, isEmpty);
  });

  testWidgets('con letra muy grande la configuración cabe en la pantalla', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrirAjustes(tester);
    await tester.ensureVisible(find.text('Volver a lo normal'));
    expect(tester.takeException(), isNull);
  });

  test('lo guardado dañado o desconocido no rompe la app', () {
    final ajustes = Ajustes()..leer('{dañado');
    expect(ajustes.tema, Tema.claro);
    ajustes.leer('{"valores": {"tema": "arcoiris", "idioma": 3}, "pendiente": false}');
    expect(ajustes.tema, Tema.claro);
    expect(ajustes.idioma, Idioma.es);
  });

  test('las letras se leen bien en todos los colores', () {
    for (final oscuro in [false, true]) {
      for (final alto in [false, true]) {
        for (final daltonismo in Daltonismo.values) {
          final p = Paleta.de(oscuro: oscuro, contraste: alto, daltonismo: daltonismo);
          final caso = 'oscuro: $oscuro, contraste: $alto, $daltonismo';
          for (final fondo in [
            p.fondo, p.tarjeta, p.amarillo, p.acierto, p.aviso, p.lila, p.apagado, //
          ]) {
            expect(contraste(p.tinta, fondo), greaterThan(4.5), reason: caso);
          }
          for (final fondo in [p.fondo, p.tarjeta, p.lila]) {
            expect(contraste(p.azul, fondo), greaterThan(4.5), reason: caso);
          }
          expect(contraste(p.sobreAzul, p.azul), greaterThan(4.5), reason: caso);
          expect(contraste(p.corregir, p.fondo), greaterThan(4.5), reason: caso);
        }
      }
    }
  });

  test('todos los textos tienen traducción', () {
    final faltan = <String>{};
    for (final archivo in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final codigo = archivo.readAsStringSync();
      for (final uso in RegExp(r"\btr\(\s*'([^']*)'").allMatches(codigo)) {
        if (!textos.containsKey(uso[1])) faltan.add('${archivo.path}: ${uso[1]}');
      }
      // Un texto escrito directo en la pantalla no se podría traducir.
      for (final uso in RegExp(
        r"(?:Text|Dice)\(\s*'([^'$]*\p{L}[^'$]*)'",
        unicode: true,
      ).allMatches(codigo)) {
        if (uso[1] != 'Aristóteles y el Mundo Algebraico') faltan.add('sin tr: ${uso[1]}');
      }
    }
    expect(faltan, isEmpty);
    int datos(String texto) => '{}'.allMatches(texto).length;
    textos.forEach((es, otros) {
      expect(datos(otros.$1), datos(es), reason: es);
      expect(datos(otros.$2), datos(es), reason: es);
    });
  });
}
