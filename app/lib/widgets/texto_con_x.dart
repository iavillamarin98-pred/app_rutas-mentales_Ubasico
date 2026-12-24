import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Texto que pinta la variable x siempre de azul, para reconocerla de un vistazo.
class TextoConX extends StatelessWidget {
  const TextoConX(this.texto, {super.key, required this.estilo});

  final String texto;
  final TextStyle estilo;

  /// Una x sola o pegada a un número (2x), pero no la de una palabra como "expresión".
  static final _x = RegExp(r'(?<!\p{L})x(?!\p{L})', unicode: true);

  @override
  Widget build(BuildContext context) {
    final partes = <TextSpan>[];
    var desde = 0;
    for (final x in _x.allMatches(texto)) {
      partes
        ..add(TextSpan(text: texto.substring(desde, x.start)))
        ..add(
          const TextSpan(
            text: 'x',
            style: TextStyle(color: Colores.azul, fontWeight: FontWeight.w800),
          ),
        );
      desde = x.end;
    }
    partes.add(TextSpan(text: texto.substring(desde)));
    return Text.rich(TextSpan(children: partes), style: estilo);
  }
}
