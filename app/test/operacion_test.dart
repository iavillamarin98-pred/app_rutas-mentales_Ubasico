// Prueba los dibujos de las operaciones con un backend de mentira.
import 'package:aristoteles/widgets/operacion.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';
import 'ejercicio_test.dart' show BackendConEjercicio;

Map<String, dynamic> bolsas(int cantidad, {int? contenido, bool resta = false}) => {
  'cantidad': cantidad,
  'pieza': 'bolsa',
  'contenido': contenido,
  'resta': resta,
};
Map<String, dynamic> manzanas(int cantidad, {bool resta = false}) => {
  'cantidad': cantidad,
  'pieza': 'manzana',
  'contenido': null,
  'resta': resta,
};

Map<String, dynamic> cajas(int cantidad, {int? contenido, bool resta = false}) => {
  ...bolsas(cantidad, contenido: contenido, resta: resta),
  'pieza': 'caja',
};

/// Uno de cada clase, con lo que se lee en voz alta.
final dibujos = <String, (Map<String, dynamic>, String)>{
  'ecuacion': (
    {
      'tipo': 'ecuacion',
      'izquierda': [bolsas(2), bolsas(3)],
      'derecha': [manzanas(15)],
    },
    '2 bolsas con x cada una más 3 bolsas con x cada una. Pesa igual que: 15 manzanas',
  ),
  'semejantes': (
    {
      'tipo': 'expresion',
      'terminos': [bolsas(9), manzanas(10), bolsas(2, resta: true)],
    },
    '9 bolsas con x cada una más 10 manzanas menos 2 bolsas con x cada una',
  ),
  'valores': (
    {
      'tipo': 'expresion',
      'terminos': [bolsas(3, contenido: 6), manzanas(1)],
    },
    '3 bolsas con 6 cada una más 1 manzana',
  ),
  'negativo': (
    {
      'tipo': 'expresion',
      'terminos': [bolsas(3, contenido: -4)],
    },
    '3 bolsas con −4 cada una',
  ),
  'recta': ({'tipo': 'recta', 'inicio': -3, 'cambio': 4}, 'Empieza en −3. Avanza 4'),
  'recta_larga': ({'tipo': 'recta', 'inicio': 12, 'cambio': -20}, 'Empieza en 12. Retrocede 20'),
  'recta_sin_paso': (
    {'tipo': 'recta', 'inicio': -3, 'cambio': null},
    'Empieza en −3. ¿Hacia dónde vas?',
  ),
  'area': (
    {
      'tipo': 'area',
      'ancho': ['3x', '2'],
      'alto': ['6x'],
      'celdas': null,
    },
    'Un rectángulo. Lados: 3x + 2 y 6x.',
  ),
  'factor': (
    {
      'tipo': 'area',
      'ancho': null,
      'alto': null,
      'celdas': [
        ['6x^2', '48x'],
      ],
    },
    'Un rectángulo con estas partes: 6x^2, 48x. Faltan los lados.',
  ),
  'area_resuelta': (
    {
      'tipo': 'area',
      'ancho': ['x', '5'],
      'alto': ['x', '5'],
      'celdas': [
        ['x^2', '5x'],
        ['5x', '25'],
      ],
    },
    'Un rectángulo. Lados: x + 5 y x + 5.',
  ),
  'cuadrado': (
    {
      'tipo': 'area',
      'ancho': ['x'],
      'alto': ['x'],
      'celdas': [
        ['25'],
      ],
    },
    'Un cuadrado. Cada lado mide x. ¿Qué número, multiplicado por sí mismo, da 25?',
  ),
  'sistema': (
    {
      'tipo': 'sistema',
      'ecuaciones': [
        {
          'izquierda': [bolsas(1), cajas(1)],
          'derecha': [manzanas(8)],
        },
        {
          'izquierda': [bolsas(2), cajas(1, resta: true)],
          'derecha': [manzanas(7)],
        },
      ],
    },
    '1 bolsa con x más 1 caja con y. Pesa igual que: 8 manzanas. '
        '2 bolsas con x cada una menos 1 caja con y. Pesa igual que: 7 manzanas',
  ),
  'inecuacion': (
    {
      'tipo': 'inecuacion',
      'izquierda': [bolsas(2), manzanas(3)],
      'signo': '>=',
      'derecha': [manzanas(11)],
    },
    'A la izquierda: 2 bolsas con x cada una más 3 manzanas. A la derecha: 11 manzanas. '
        'El lado izquierdo pesa más, o igual.',
  ),
  'plano': (
    {
      'tipo': 'plano',
      'puntos': [
        [1, 3],
        [4, 9],
      ],
    },
    'Una recta pasa por (1, 3) y (4, 9). ¿Cuánto cambia la altura por cada paso a la derecha?',
  ),
  'potencias': (
    {
      'tipo': 'potencias',
      'base': 2,
      'pasos': [1],
      'meta': 8,
    },
    'Empieza en 1 y llega a 8. ¿Cuántas veces multiplicas por 2 para llegar a 8?',
  ),
  'potencias_resueltas': (
    {
      'tipo': 'potencias',
      'base': 2,
      'pasos': [1, 2, 4, 8, 16, 32, 64, 128, 256, 512],
      'meta': 512,
    },
    'Empieza en 1 y llega a 512. Multiplicaste 9 veces por 2.',
  ),
  'semirrecta': (
    {'tipo': 'semirrecta', 'desde': 4, 'incluido': true, 'hacia': 'derecha'},
    'Sirven el 4 y todos los números mayores.',
  ),
  'semirrecta_abierta': (
    {'tipo': 'semirrecta', 'desde': -4, 'incluido': false, 'hacia': 'izquierda'},
    'Sirven los números menores que −4, pero no el −4.',
  ),
};

/// El backend normal, pero con dibujo al pedir el ejercicio y al acertar.
http.Response Function(http.Request) conDibujo(
  Map<String, dynamic> dibujo, [
  Map<String, dynamic>? resuelto,
]) {
  final normal = BackendConEjercicio();
  return (pedido) {
    final respuesta = normal(pedido);
    final ruta = pedido.url.path;
    if (ruta == '/ejercicios/siguiente') return agregar(respuesta, {'dibujo': dibujo});
    if (ruta.endsWith('/respuesta')) {
      final acerto = respuesta.body.contains('"correcto":true');
      return agregar(respuesta, {'dibujo': acerto ? resuelto : null});
    }
    return respuesta;
  };
}

void main() {
  for (final MapEntry(key: nombre, value: (dibujo, descripcion)) in dibujos.entries) {
    testWidgets('dibuja $nombre y cabe con letra muy grande', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await abrir(tester, conDibujo(dibujo), token: 'abc');
      await tocar(tester, 'Enteros');
      expect(find.bySemanticsLabel(descripcion), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('las opciones con matrices caben y se pueden elegir', (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final normal = BackendConEjercicio();
    final opciones = [
      for (final n in [10, 25, 30, 48]) '\$\\begin{pmatrix}$n & -12 \\\\ 100 & 7\\end{pmatrix}\$',
    ];
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await abrir(
      tester,
      (pedido) => pedido.url.path == '/ejercicios/siguiente'
          ? agregar(normal(pedido), {'opciones': opciones})
          : normal(pedido),
      token: 'abc',
    );
    await tocar(tester, 'Enteros');
    expect(find.text('100'), findsNWidgets(4));
    expect(tester.takeException(), isNull);
    for (final n in ['10', '48']) {
      await tocar(tester, n);
    }
    // El último número de la matriz queda dentro de la pantalla.
    expect(tester.getRect(find.text('−12').last).right, lessThan(340));
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('las cantidades grandes se escriben en vez de dibujarse una por una', (tester) async {
    final dibujo = {
      'tipo': 'expresion',
      'terminos': [manzanas(48)],
    };
    await abrir(tester, conDibujo(dibujo), token: 'abc');
    await tocar(tester, 'Enteros');
    expect(find.text('× 48'), findsOneWidget);
  });

  testWidgets('un dibujo desconocido no estorba', (tester) async {
    await abrir(tester, conDibujo({'tipo': 'nuevo'}), token: 'abc');
    await tocar(tester, 'Enteros');
    expect(find.text('Responder'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('al acertar se abren las bolsas y sube la medalla', (tester) async {
    final (ecuacion, _) = dibujos['ecuacion']!;
    final abiertas = {
      'tipo': 'ecuacion',
      'izquierda': [bolsas(2, contenido: 3), bolsas(3, contenido: 3)],
      'derecha': [manzanas(15)],
    };
    await abrir(tester, conDibujo(ecuacion, abiertas), token: 'abc');
    await tocar(tester, 'Enteros');
    expect(find.text('0 de 5 para tu medalla'), findsOneWidget);

    await tocar(tester, '7');
    await tocar(tester, 'Responder');
    // Al fallar no aparece nada que delate la respuesta.
    expect(find.byType(Operacion), findsNWidgets(1));
    expect(find.text('0 de 5 para tu medalla'), findsOneWidget);

    await tocar(tester, '-7');
    await tocar(tester, 'Responder');
    expect(find.text('Cada bolsa guarda 3 manzanas.'), findsOneWidget);
    expect(find.text('1 de 5 para tu medalla'), findsOneWidget);
  });
}
