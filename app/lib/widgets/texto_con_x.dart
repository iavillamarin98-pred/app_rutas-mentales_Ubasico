import 'package:material_ui/material_ui.dart';

import '../servicios/voz.dart';
import '../tema.dart';

/// Texto que pinta la variable x siempre de azul y la variable y de rosa.
///
/// El backend escribe las fórmulas entre signos $, como "$x^2 - 9$". Aquí se ven como x² − 9.
class TextoConX extends StatelessWidget {
  const TextoConX(this.texto, {super.key, this.estilo, this.enPapel = false, this.alineacion});

  final String texto;
  final TextStyle? estilo;

  /// Sobre el papel claro de los dibujos los colores no cambian con el tema.
  final bool enPapel;
  final TextAlign? alineacion;

  /// Una x sola o pegada a un número (2x), pero no la de una palabra como "expresión".
  /// La y además tiene que estar en una operación, junto a la x o dentro de la caja: en "3 y 5" es una palabra.
  static final _variable = RegExp(
    r'(?<!\p{L})x(?!\p{L})'
    r'|(?<!\p{L})y(?=\s[-−+=≥≤<>]\s)'
    r'|(?<=[-−+=≥≤<>(]\s?|\d|(?<!\p{L})x (?:e|and) |guarda |holds )y(?!\p{L})',
    unicode: true,
  );
  static final _formula = RegExp(r'\$([^$]+)\$');
  static final _exponente = RegExp(r'\^(\d)');

  /// Los espacios de una operación, como los de "8x = 96".
  static final _signo = RegExp(r'(?<=[\dxy)²³]) ([-−+=×÷≥≤<>]) (?=[\dxyf(−-])');

  static const _elevados = '⁰¹²³⁴⁵⁶⁷⁸⁹';

  static String _paraVer(String formula) => formula
      .replaceAllMapped(_exponente, (e) => _elevados[int.parse(e[1]!)])
      .replaceAll(r'\ge', '≥')
      .replaceAll(r'\le', '≤')
      .replaceAll('-', '−');

  @override
  Widget build(BuildContext context) {
    final conFormulas = _formula.hasMatch(texto);
    final visible = texto
        .replaceAllMapped(_formula, (f) => _paraVer(f[1]!))
        // Con espacios que no se cortan, la operación queda entera en una línea.
        .replaceAllMapped(_signo, (s) => '\u00A0${s[1]}\u00A0');
    final partes = <TextSpan>[];
    var desde = 0;
    for (final letra in _variable.allMatches(visible)) {
      final color = switch ((letra[0], enPapel)) {
        ('x', true) => Pinturas.azul,
        ('x', false) => Colores.azul,
        (_, true) => Pinturas.rosa,
        (_, false) => Colores.rosa,
      };
      partes
        ..add(TextSpan(text: visible.substring(desde, letra.start)))
        ..add(
          TextSpan(
            text: letra[0],
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        );
      desde = letra.end;
    }
    partes.add(TextSpan(text: visible.substring(desde)));
    return Text.rich(
      TextSpan(children: partes),
      style: estilo,
      textAlign: alineacion,
      semanticsLabel: conFormulas
          ? texto.replaceAllMapped(_formula, (f) => Voz.paraLeer(f[1]!))
          : null,
    );
  }
}
