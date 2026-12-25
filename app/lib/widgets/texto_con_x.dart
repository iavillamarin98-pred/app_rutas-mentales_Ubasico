import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../tema.dart';

/// Texto que pinta la variable x siempre de azul, para reconocerla de un vistazo.
///
/// El backend escribe las fórmulas entre signos $, como "$x^2 - 9$". Aquí se ven como x² − 9.
class TextoConX extends StatelessWidget {
  const TextoConX(this.texto, {super.key, this.estilo, this.colorDeX, this.alineacion});

  final String texto;
  final TextStyle? estilo;

  /// null = el azul del tema.
  final Color? colorDeX;
  final TextAlign? alineacion;

  /// Una x sola o pegada a un número (2x), pero no la de una palabra como "expresión".
  static final _x = RegExp(r'(?<!\p{L})x(?!\p{L})', unicode: true);
  static final _formula = RegExp(r'\$([^$]+)\$');
  static final _exponente = RegExp(r'\^(\d)');

  static const _elevados = '⁰¹²³⁴⁵⁶⁷⁸⁹';

  static String _paraVer(String formula) =>
      formula.replaceAllMapped(_exponente, (e) => _elevados[int.parse(e[1]!)]).replaceAll('-', '−');

  /// Para el lector de pantalla: "x al cuadrado menos 9".
  static String _paraOir(String formula) => formula
      .replaceAllMapped(
        _exponente,
        (e) =>
            ' ${switch (e[1]) {
              '2' => tr('al cuadrado'),
              '3' => tr('al cubo'),
              final numero => tr('a la {}', [numero]),
            }}',
      )
      .replaceAll('(', ' ${tr('abre paréntesis')} ')
      .replaceAll(')', ' ${tr('cierra paréntesis')} ')
      .replaceAll('+', ' ${tr('más')} ')
      .replaceAll('-', ' ${tr('menos')} ')
      .replaceAll(RegExp(' +'), ' ')
      .trim();

  @override
  Widget build(BuildContext context) {
    final conFormulas = _formula.hasMatch(texto);
    final visible = texto.replaceAllMapped(_formula, (f) => _paraVer(f[1]!));
    final partes = <TextSpan>[];
    var desde = 0;
    for (final x in _x.allMatches(visible)) {
      partes
        ..add(TextSpan(text: visible.substring(desde, x.start)))
        ..add(
          TextSpan(
            text: 'x',
            style: TextStyle(color: colorDeX ?? Colores.azul, fontWeight: FontWeight.w800),
          ),
        );
      desde = x.end;
    }
    partes.add(TextSpan(text: visible.substring(desde)));
    return Text.rich(
      TextSpan(children: partes),
      style: estilo,
      textAlign: alineacion,
      semanticsLabel: conFormulas ? texto.replaceAllMapped(_formula, (f) => _paraOir(f[1]!)) : null,
    );
  }
}
