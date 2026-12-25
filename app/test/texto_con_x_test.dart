// Prueba qué letras se pintan como variables.
import 'package:aristoteles/tema.dart';
import 'package:aristoteles/widgets/texto_con_x.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Las letras pintadas de un texto, en orden.
Future<String> pintadas(WidgetTester tester, String texto) async {
  await tester.pumpWidget(MaterialApp(home: TextoConX(texto, enPapel: true)));
  final letras = StringBuffer();
  tester.widget<Text>(find.byType(Text)).textSpan!.visitChildren((parte) {
    final color = parte.style?.color;
    if (color == Pinturas.azul || color == Pinturas.rosa) {
      letras.write((parte as TextSpan).text);
      expect(color, parte.text == 'x' ? Pinturas.azul : Pinturas.rosa);
    }
    return true;
  });
  return '$letras';
}

void main() {
  testWidgets('pinta x e y cuando son variables, no cuando son palabras', (tester) async {
    final casos = {
      '¿Cuánto valen x e y si x + y = 8, 2x - 3y = 2?': 'xyxyxy',
      'What are x and y if y - x = 2?': 'xyyx',
      'x = 5, y = 3': 'xy',
      'Cada caja guarda y manzanas.': 'y',
      'Junta 3 y 5 en la expresión.': '',
      r'La recta que pasa por $(1, 3)$ y $(4, 9)$': '',
      'Sirven el 4 y todos los números mayores.': '',
    };
    for (final MapEntry(key: texto, value: letras) in casos.entries) {
      expect(await pintadas(tester, texto), letras, reason: texto);
    }
  });

  testWidgets('las desigualdades se ven con su signo', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TextoConX(r'$2x + 3 \ge 11$')));
    expect(find.text('2x\u00A0+\u00A03\u00A0≥\u00A011'), findsOneWidget);
  });

  testWidgets('dibuja exponentes con letras, logaritmos y matrices', (tester) async {
    for (final veces in [1.0, 2.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(veces)),
            child: Scaffold(
              body: ListView(
                children: const [
                  TextoConX(r'¿Qué valor de x cumple $2^{x + 1} = 16$?'),
                  TextoConX(r'$\log_2(8) = 3$'),
                  TextoConX(r'$\begin{pmatrix}1 & -2 \\ 3 & 4\end{pmatrix}$'),
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('log₂(8)\u00A0=\u00A03'), findsOneWidget);
      // El exponente es más pequeño que su base y está más arriba.
      final base = tester.getRect(find.byType(TextoConX).first);
      final exponente = tester.getRect(find.text('x + 1'));
      expect(exponente.height, lessThan(base.height));
      // Cada número en su sitio de la matriz.
      Offset numero(String n) => tester.getCenter(find.text(n));
      expect(numero('−2').dx, greaterThan(numero('1').dx));
      expect(numero('4').dy, greaterThan(numero('−2').dy));
      expect(numero('3').dx, closeTo(numero('1').dx, 4));
    }
  });

  test('en una carta, una operación solo se corta antes de un signo', () {
    for (final (formula, partes) in [
      ('x^2 - 7x + 10', ['x^2', '- 7x', '+ 10']),
      ('(x - 2)(x - 5)', ['(x - 2)', '(x - 5)']),
      ('-3 + 5', ['-3', '+ 5']),
      ('6 - (-3)', ['6', '- (-3)']),
      (r'2^{x + 1} = 16', ['2^{x + 1}', '= 16']),
      (r'\log_5(625) + \log_5(25)', [r'\log_5(625)', r'+ \log_5(25)']),
      (r'x \ge 10', ['x', r'\ge 10']),
      ('4 × (-2)', ['4', '× (-2)']),
    ]) {
      expect(OperacionAngosta.partes(formula), partes);
    }
  });
}
