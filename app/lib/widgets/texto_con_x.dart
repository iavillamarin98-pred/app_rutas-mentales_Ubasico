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

  /// Los exponentes que son solo números: ^2 o ^{12}.
  static final _exponente = RegExp(r'\^(?:(\d)|\{(\d+)\})');
  static final _logaritmo = RegExp(r'\\log_\{?(\d+)\}?');

  /// Lo que no se puede escribir con letras: un exponente como x + 1, o una matriz.
  static final _dibujado = RegExp(
    r'([\da-z]+|\([^()]*\))\^(?:\{([^}]*)\}|([a-z]))|\\begin\{pmatrix\}(.*?)\\end\{pmatrix\}',
    dotAll: true,
  );

  /// Guarda en el texto el sitio de cada parte dibujada.
  static const _hueco = '\uE000';

  /// Los espacios de una operación, como los de "8x = 96".
  static final _signo = RegExp(r'(?<=[\dxy)⁰-⁹²³¹\uE000]) ([-−+=×÷≥≤<>]) (?=[\dxyf(−\uE000-])');

  static const _elevados = '⁰¹²³⁴⁵⁶⁷⁸⁹';
  static const _bajados = '₀₁₂₃₄₅₆₇₈₉';

  static String _cifras(String numero, String forma) =>
      [for (final cifra in numero.split('')) forma[int.parse(cifra)]].join();

  static final _signoSuelto = RegExp(' ([+−=×÷<>≤≥]) ');

  /// Una operación larga puede no caber en una línea. Así se corta antes de un signo,
  /// nunca en medio de un número.
  static String _conCortes(String formula) => formula.length <= 14
      ? formula
      : formula.replaceAllMapped(_signoSuelto, (s) => ' ${s[1]}\u00A0');

  static String _paraVer(String formula) => formula
      .replaceAllMapped(_exponente, (e) => _cifras((e[1] ?? e[2])!, _elevados))
      .replaceAllMapped(_logaritmo, (l) => 'log${_cifras(l[1]!, _bajados)}')
      .replaceAll(r'\ge', '≥')
      .replaceAll(r'\le', '≤')
      .replaceAll('-', '−');

  @override
  Widget build(BuildContext context) {
    final letra = DefaultTextStyle.of(context).style.merge(estilo);
    final dibujos = <InlineSpan>[];
    final visible = texto
        .replaceAllMapped(
          _formula,
          (f) => _conCortes(_paraVer(f[1]!)).replaceAllMapped(_dibujado, (parte) {
            final matriz = parte[4];
            dibujos.add(
              matriz == null
                  ? _potencia(parte[1]!, (parte[2] ?? parte[3])!, letra)
                  : _matrizDibujada(matriz, letra),
            );
            return _hueco;
          }),
        )
        // Con espacios que no se cortan, la operación queda entera en una línea.
        .replaceAllMapped(_signo, (s) => '\u00A0${s[1]}\u00A0');
    return Text.rich(
      TextSpan(children: _pintar(visible, letra, dibujos)),
      style: estilo,
      textAlign: alineacion,
      semanticsLabel: _formula.hasMatch(texto)
          ? texto.replaceAllMapped(_formula, (f) => Voz.paraLeer(f[1]!))
          : null,
    );
  }

  static final _partes = RegExp('${_variable.pattern}|$_hueco[?!.,;:)]*', unicode: true);

  /// Las variables con su color y las partes dibujadas en su sitio.
  List<InlineSpan> _pintar(String visible, TextStyle letra, [List<InlineSpan> dibujos = const []]) {
    final partes = <InlineSpan>[];
    var desde = 0;
    var dibujo = 0;
    for (final parte in _partes.allMatches(visible)) {
      partes.add(TextSpan(text: visible.substring(desde, parte.start)));
      desde = parte.end;
      if (parte[0]!.startsWith(_hueco)) {
        final pieza = dibujos[dibujo++];
        final cola = parte[0]!.substring(1);
        partes.add(cola.isEmpty ? pieza : _conCola(pieza, cola, letra));
        continue;
      }
      final color = switch ((parte[0], enPapel)) {
        ('x', true) => Pinturas.azul,
        ('x', false) => Colores.azul,
        (_, true) => Pinturas.rosa,
        (_, false) => Colores.rosa,
      };
      partes.add(
        TextSpan(
          text: parte[0],
          style: TextStyle(color: color, fontWeight: FontWeight.w800),
        ),
      );
    }
    return partes..add(TextSpan(text: visible.substring(desde)));
  }

  /// Un trozo de fórmula dentro del texto. El texto de fuera ya lo agranda: aquí no crece otra vez.
  Widget _trozo(String formula, TextStyle letra, [List<InlineSpan> despues = const []]) =>
      Text.rich(
        TextSpan(children: [..._pintar(formula, letra), ...despues]),
        style: letra.copyWith(height: 1.1),
        textScaler: TextScaler.noScaling,
        softWrap: false,
      );

  /// Pega a la parte dibujada el signo que la sigue, para que "?" no quede solo en otra línea.
  InlineSpan _conCola(InlineSpan pieza, String cola, TextStyle letra) => WidgetSpan(
    alignment: PlaceholderAlignment.baseline,
    baseline: TextBaseline.alphabetic,
    child: _trozo('', letra, [pieza, TextSpan(text: cola)]),
  );

  /// La base y su exponente van en una sola pieza, para que no se separen en dos líneas.
  InlineSpan _potencia(String base, String exponente, TextStyle letra) {
    final tamano = letra.fontSize ?? 18;
    final arriba = WidgetSpan(
      alignment: PlaceholderAlignment.aboveBaseline,
      baseline: TextBaseline.alphabetic,
      child: Padding(
        padding: EdgeInsets.only(left: 1, bottom: tamano * 0.38),
        child: _trozo(exponente, letra.copyWith(fontSize: tamano * 0.72)),
      ),
    );
    return WidgetSpan(
      alignment: PlaceholderAlignment.baseline,
      baseline: TextBaseline.alphabetic,
      child: _trozo(base, letra, [arriba]),
    );
  }

  /// Los datos vienen como en LaTeX: & separa columnas y \\ separa filas.
  InlineSpan _matrizDibujada(String matriz, TextStyle letra) => WidgetSpan(
    alignment: PlaceholderAlignment.middle,
    // Con letra muy grande se encoge antes que salirse de la pantalla.
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: CustomPaint(
        painter: _PintorDeParentesis(letra.color ?? Colores.tinta),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              for (final fila in matriz.split(r'\\'))
                TableRow(
                  children: [
                    for (final numero in fila.split('&'))
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        child: Center(child: _trozo(numero.trim(), letra)),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Los dos paréntesis altos de una matriz.
class _PintorDeParentesis extends CustomPainter {
  const _PintorDeParentesis(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final linea = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (final (borde, dentro) in [(2.0, 10.0), (size.width - 2, size.width - 10)]) {
      canvas.drawPath(
        Path()
          ..moveTo(dentro, 2)
          ..quadraticBezierTo(
            borde - (dentro - borde) * 0.5,
            size.height / 2,
            dentro,
            size.height - 2,
          ),
        linea,
      );
    }
  }

  @override
  bool shouldRepaint(_PintorDeParentesis anterior) => anterior.color != color;
}

/// Una operación en un espacio angosto, como una carta. Solo baja de línea antes de un
/// signo; si una parte sola no cabe, se encoge. Nunca parte un número en dos.
class OperacionAngosta extends StatelessWidget {
  const OperacionAngosta(this.texto, {super.key, required this.estilo, this.enPapel = false});

  final String texto;
  final TextStyle estilo;

  /// Igual que en [TextoConX].
  final bool enPapel;

  /// "x^2 - 7x + 10" -> "x^2", "- 7x", "+ 10". No corta dentro de paréntesis ni exponentes.
  static List<String> partes(String formula) {
    final partes = <String>[];
    var hondo = 0;
    var desde = 0;
    for (var i = 0; i < formula.length; i++) {
      final letra = formula[i];
      final signo =
          letra == ' ' &&
          i + 2 < formula.length &&
          // En "+ \log", el signo ya se separó.
          !(i > 0 && '+-=<>×÷'.contains(formula[i - 1])) &&
          '+-=<>×÷\\'.contains(formula[i + 1]) &&
          !'0123456789('.contains(formula[i + 2]);
      if (hondo == 0 && i > desde && (signo || (letra == '(' && formula[i - 1] == ')'))) {
        partes.add(formula.substring(desde, i).trim());
        desde = i;
      }
      if ('({'.contains(letra)) hondo++;
      if (')}'.contains(letra)) hondo--;
    }
    return partes..add(formula.substring(desde).trim());
  }

  @override
  Widget build(BuildContext context) {
    final formula = texto.replaceAll(r'$', '');
    return Semantics(
      label: Voz.paraLeer(formula),
      excludeSemantics: true,
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          for (final parte in partes(formula))
            FittedBox(
              fit: BoxFit.scaleDown,
              child: TextoConX('\$$parte\$', estilo: estilo, enPapel: enPapel),
            ),
        ],
      ),
    );
  }
}
