// Prueba la lectura en voz alta con un celular de mentira.
import 'package:aristoteles/servicios/idioma.dart';
import 'package:aristoteles/servicios/voz.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';
import 'ejercicio_test.dart' show BackendConEjercicio;

void main() {
  const canal = MethodChannel('aristoteles/voz');
  late List<MethodCall> llamadas;
  late bool tieneVoz;

  setUp(() {
    llamadas = [];
    tieneVoz = true;
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger.setMockMethodCallHandler(
      canal,
      (llamada) async {
        llamadas.add(llamada);
        return llamada.method == 'leer' ? tieneVoz : null;
      },
    );
  });
  tearDown(() {
    Voz.leyendo.value = null;
    Idioma.actual = Idioma.es;
  });

  test('los signos se leen con palabras', () {
    final casos = {
      '¿Cuánto es -3 - (-4)?':
          '¿Cuánto es menos 3 menos abre paréntesis menos 4 cierra paréntesis ?',
      '3x + 5 = 11': '3 x más 5 es igual a 11',
      r'¿Cómo se factoriza $x^2 - 9$?': '¿Cómo se factoriza x al cuadrado menos 9?',
      '15 - x': '15 menos x',
      '«un número menos 15»': 'un número menos 15',
      r'¿Cuánto es $f(4)$ si $f(x) = 2x + 3$?': '¿Cuánto es f de 4 si f de x es igual a 2 x más 3?',
      r'$2x + 3 \ge 11$': '2 x más 3 mayor o igual que 11',
      '¿Cuánto valen x e y si x + y = 8, 2x - y = 7?':
          '¿Cuánto valen x e y si x más y es igual a 8, 2 x menos y es igual a 7?',
      r'$2^{x + 1} = 16$': '2 elevado a x más 1 es igual a 16',
      r'$2^x = 8$': '2 elevado a x es igual a 8',
      r'¿Cuánto es $\log_2(8)$?': '¿Cuánto es logaritmo en base 2 de 8?',
      r'$\begin{pmatrix}1 & -2 \\ 3 & 4\end{pmatrix}$': 'matriz con filas: 1, menos 2; 3, 4',
      'La expresión es corta.': 'La expresión es corta.',
    };
    casos.forEach((texto, leido) => expect(Voz.paraLeer(texto), leido));
    Idioma.actual = Idioma.en;
    expect(Voz.paraLeer('2x + 3x = 15'), '2 x plus 3 x equals 15');
  });

  testWidgets('lee el ejercicio con sus opciones, y se calla al salir', (tester) async {
    await abrir(tester, BackendConEjercicio().call, token: 'abc');
    await tocar(tester, 'Enteros');
    await tester.tap(find.byTooltip('Escuchar'));
    await tester.pumpAndSettle();
    final datos = llamadas.single.arguments as Map;
    expect(datos['texto'], '¿Cuánto es menos 14 más 7? Opciones: menos 21; 21; menos 7; 7.');
    expect(datos['idioma'], 'es-US');
    expect(find.byTooltip('Callar'), findsOneWidget);
    await volver(tester);
    expect(llamadas.last.method, 'callar');
  });

  testWidgets('cada texto se lee con la voz de su idioma', (tester) async {
    Idioma.actual = Idioma.pt;
    await Voz.leer('Olá', quien: 1);
    await Voz.leer('Hola', quien: 1, idioma: Idioma.es);
    expect(
      [for (final llamada in llamadas) (llamada.arguments as Map)['idioma']],
      ['pt-BR', 'es-US'],
    );
  });

  testWidgets('el botón vuelve a su estado cuando termina de leer', (tester) async {
    await abrir(tester, BackendConEjercicio().call, token: 'abc');
    await tocar(tester, 'Enteros');
    await tester.tap(find.byTooltip('Escuchar'));
    await tester.pumpAndSettle();
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      canal.name,
      canal.codec.encodeMethodCall(const MethodCall('termino')),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Escuchar'), findsOneWidget);
  });

  testWidgets('si el celular no tiene voz, se explica', (tester) async {
    tieneVoz = false;
    await abrir(tester, BackendConEjercicio().call, token: 'abc');
    await tocar(tester, 'Enteros');
    await tester.tap(find.byTooltip('Escuchar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Tu celular no tiene voz para este idioma.'), findsOneWidget);
    expect(find.byTooltip('Escuchar'), findsOneWidget);
  });

  testWidgets('se puede elegir voz lenta o quitar los botones', (tester) async {
    await abrir(tester, backendNormal, token: 'abc');
    expect(find.byTooltip('Escuchar'), findsOneWidget);
    await tocar(tester, 'Perfil');
    await tocar(tester, 'Configuración');
    await tocar(tester, 'Voz normal');
    await tester.tap(find.text('Voz lenta').last);
    await tester.pumpAndSettle();
    await volver(tester);
    await tocar(tester, 'Mapa');
    await tester.tap(find.byTooltip('Escuchar'));
    await tester.pumpAndSettle();
    expect((llamadas.last.arguments as Map)['velocidad'], 0.7);

    await tocar(tester, 'Perfil');
    await tocar(tester, 'Configuración');
    await tocar(tester, 'Voz lenta');
    await tester.tap(find.text('Sin botones de voz').last);
    await tester.pumpAndSettle();
    await volver(tester);
    await tocar(tester, 'Mapa');
    expect(find.byTooltip('Escuchar'), findsNothing);
  });
}
