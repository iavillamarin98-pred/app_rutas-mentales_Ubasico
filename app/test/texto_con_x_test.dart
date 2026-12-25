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
}
