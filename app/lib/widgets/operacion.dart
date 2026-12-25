import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../tema.dart';
import 'cantidades.dart';
import 'tarjeta.dart';
import 'texto_con_x.dart';
import 'trazos.dart';

/// La operación de un ejercicio, dibujada: 2x + 3x son 2 bolsas y 3 bolsas con x manzanas cada una.
///
/// Los datos vienen del backend, de la misma expresión que comprueba SymPy.
/// El dibujo ayuda a pensar, pero nunca muestra la respuesta.
class Operacion extends StatelessWidget {
  const Operacion(this.datos, {super.key});

  final Map<String, dynamic> datos;

  @override
  Widget build(BuildContext context) {
    final (dibujo, descripcion) = switch (datos['tipo']) {
      'expresion' => _expresion(datos['terminos'] as List),
      'ecuacion' => _ecuacion(datos['izquierda'] as List, datos['derecha'] as List),
      'recta' => _recta(datos['inicio'] as int, datos['cambio'] as int?),
      'area' => _area(),
      // Un dibujo que esta versión de la app no conoce: el ejercicio funciona igual.
      _ => (null, ''),
    };
    if (dibujo == null) return const SizedBox.shrink();
    return Semantics(
      image: true,
      label: descripcion,
      child: ExcludeSemantics(
        // Papel claro en todos los temas: los dibujos tienen borde oscuro.
        child: Tarjeta(
          color: Pinturas.blanco,
          child: Center(child: dibujo),
        ),
      ),
    );
  }

  (Widget, String) _expresion(List<dynamic> terminos) => (
    Column(
      children: [
        for (final (i, termino) in terminos.indexed) ...[
          if (i > 0) _Signo(termino['resta'] == true ? '−' : '+'),
          _Piezas(termino as Map<String, dynamic>),
        ],
        _Leyenda(terminos),
      ],
    ),
    _describir(terminos),
  );

  (Widget, String) _ecuacion(List<dynamic> izquierda, List<dynamic> derecha) {
    Widget plato(List<dynamic> terminos) => Column(
      children: [
        for (final (i, termino) in terminos.indexed) ...[
          if (i > 0) _Signo(termino['resta'] == true ? '−' : '+', tamano: 24),
          _Piezas(termino as Map<String, dynamic>, tamano: 34),
        ],
      ],
    );
    return (
      Column(
        children: [
          Balanza(izquierda: plato(izquierda), derecha: plato(derecha)),
          _Leyenda([...izquierda, ...derecha]),
        ],
      ),
      tr('{}. Pesa igual que: {}', [_describir(izquierda), _describir(derecha)]),
    );
  }

  (Widget, String) _recta(int inicio, int? cambio) {
    final paso = switch (cambio) {
      null => tr('¿Hacia dónde vas?'),
      > 0 => tr('Avanza {}', [cambio]),
      _ => tr('Retrocede {}', [cambio.abs()]),
    };
    return (
      Column(
        children: [
          _Letra(tr('Empieza en {}', [_numero(inicio)])),
          SizedBox(
            height: 84,
            width: double.infinity,
            child: CustomPaint(painter: _PintorDeRecta(inicio, cambio)),
          ),
          _Letra(paso),
        ],
      ),
      '${tr('Empieza en {}', [_numero(inicio)])}. $paso',
    );
  }

  /// Multiplicar es hallar el área: los lados son los factores y dentro va el producto.
  (Widget, String) _area() {
    final ancho = (datos['ancho'] as List?)?.cast<String>();
    final alto = (datos['alto'] as List?)?.cast<String>();
    final celdas = datos['celdas'] as List?;
    final columnas = ancho?.length ?? (celdas!.first as List).length;
    final filas = alto?.length ?? celdas!.length;
    const colores = [Pinturas.amarillo, Pinturas.lila, Pinturas.coral, Color(0xFFCDE4F6)];

    Widget lado(String? texto) => Padding(
      padding: const EdgeInsets.all(8),
      child: Center(child: _Formula(texto ?? '?')),
    );
    return (
      Column(
        children: [
          Table(
            columnWidths: const {0: IntrinsicColumnWidth()},
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(
                children: [
                  const SizedBox.shrink(),
                  for (var c = 0; c < columnas; c++) lado(ancho?[c]),
                ],
              ),
              for (var f = 0; f < filas; f++)
                TableRow(
                  children: [
                    lado(alto?[f]),
                    for (var c = 0; c < columnas; c++)
                      Container(
                        height: 76,
                        decoration: BoxDecoration(
                          color: colores[(f * 2 + c) % 4],
                          border: Border.all(color: Pinturas.marino, width: 2),
                        ),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: _Formula(celdas == null ? '?' : '${(celdas[f] as List)[c]}'),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
          // Ya resuelto tiene los lados y las partes: no queda nada que buscar.
          if (ancho == null || celdas == null) ...[
            const SizedBox(height: 10),
            _Letra(
              celdas == null
                  ? tr('Multiplica los lados para llenar cada parte.')
                  : tr('Busca los lados: ¿qué se repite en todas las partes?'),
            ),
          ],
        ],
      ),
      ancho != null && alto != null
          ? tr('Un rectángulo. Lados: {} y {}.', [ancho.join(' + '), alto.join(' + ')])
          : tr('Un rectángulo con estas partes: {}. Faltan los lados.', [
              [for (final fila in celdas!) ...(fila as List)].join(', '),
            ]),
    );
  }

  static String _describir(List<dynamic> terminos) {
    final partes = StringBuffer();
    for (final (i, termino) in terminos.indexed) {
      if (i > 0) partes.write(termino['resta'] == true ? ' ${tr('menos')} ' : ' ${tr('más')} ');
      partes.write(_nombre(termino as Map<String, dynamic>));
    }
    return '$partes';
  }

  static String _nombre(Map<String, dynamic> termino) {
    final cantidad = termino['cantidad'] as int;
    if (termino['pieza'] != 'bolsa') {
      return cantidad == 1 ? tr('1 manzana') : tr('{} manzanas', [cantidad]);
    }
    final contenido = termino['contenido'] as int?;
    final dentro = contenido == null ? 'x' : _numero(contenido);
    return cantidad == 1
        ? tr('1 bolsa con {}', [dentro])
        : tr('{} bolsas con {} cada una', [cantidad, dentro]);
  }
}

String _numero(int numero) => '$numero'.replaceAll('-', '−');

/// Las piezas de un término: 3x son 3 bolsas.
class _Piezas extends StatelessWidget {
  const _Piezas(this.termino, {this.tamano = 46});

  final Map<String, dynamic> termino;
  final double tamano;

  /// Más piezas ya no se cuentan de un vistazo: se dibuja una y se escribe cuántas son.
  static const _maximo = 20;

  @override
  Widget build(BuildContext context) {
    final cantidad = termino['cantidad'] as int;
    final muchas = cantidad > _maximo;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 5,
      runSpacing: 5,
      children: [
        for (var n = 0; n < (muchas ? 1 : cantidad); n++)
          CustomPaint(
            size: Size.square(termino['pieza'] == 'bolsa' ? tamano * 1.2 : tamano * 0.85),
            painter: PintorDePieza(
              '${termino['pieza']}',
              termino['contenido'] as int?,
              tachada: termino['resta'] == true,
            ),
          ),
        if (muchas) _Letra('× $cantidad', tamano: 24),
      ],
    );
  }
}

/// Qué guarda cada bolsa. Es la idea más importante del dibujo: x es una cantidad.
class _Leyenda extends StatelessWidget {
  const _Leyenda(this.terminos);

  final List<dynamic> terminos;

  @override
  Widget build(BuildContext context) {
    final bolsas = terminos.where((t) => t['pieza'] == 'bolsa');
    if (bolsas.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: _Letra(switch (bolsas.first['contenido'] as int?) {
        null => tr('Cada bolsa guarda x manzanas.'),
        final int n when n < 0 => tr('Cada bolsa vale {}.', [_numero(n)]),
        1 => tr('Cada bolsa guarda 1 manzana.'),
        final n => tr('Cada bolsa guarda {} manzanas.', [n]),
      }),
    );
  }
}

class _Signo extends StatelessWidget {
  const _Signo(this.signo, {this.tamano = 30});

  final String signo;
  final double tamano;

  @override
  Widget build(BuildContext context) => _Letra(signo, tamano: tamano);
}

/// Texto sobre el papel claro del dibujo: siempre oscuro, también de noche.
class _Letra extends StatelessWidget {
  const _Letra(this.texto, {this.tamano = 17});

  final String texto;
  final double tamano;

  @override
  Widget build(BuildContext context) => TextoConX(
    texto,
    colorDeX: Pinturas.azul,
    alineacion: TextAlign.center,
    estilo: TextStyle(fontSize: tamano, fontWeight: FontWeight.w700, color: Pinturas.marino),
  );
}

class _Formula extends StatelessWidget {
  const _Formula(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => _Letra('\$$texto\$', tamano: 22);
}

/// Recta numérica. Dice dónde empieza y hacia dónde va, pero no dónde termina.
class _PintorDeRecta extends CustomPainter {
  const _PintorDeRecta(this.inicio, this.cambio);

  final int inicio;
  final int? cambio;

  @override
  void paint(Canvas canvas, Size size) {
    // Lo mismo a cada lado: la forma de la recta no da la respuesta.
    final lados = (cambio?.abs() ?? 8) + 2;
    var desde = inicio - lados;
    var hasta = inicio + lados;
    if (desde > 0) desde = 0;
    if (hasta < 0) hasta = 0;
    const margen = 16.0;
    final paso = (size.width - margen * 2) / (hasta - desde);
    double en(int numero) => margen + (numero - desde) * paso;
    const y = 46.0;

    canvas.drawLine(const Offset(2, y), Offset(size.width - 2, y), trazo(3));
    // Se escriben todos los números que caben sin tocarse.
    final cada = [1, 2, 5, 10].firstWhere((n) => n * paso >= 34, orElse: () => 20);
    for (var n = desde; n <= hasta; n++) {
      final escrito = n % cada == 0;
      final largo = n == 0 ? 13.0 : (escrito ? 9.0 : 5.0);
      canvas.drawLine(Offset(en(n), y - largo), Offset(en(n), y + largo), trazo(n == 0 ? 4 : 2));
      if (escrito) pintarTexto(canvas, _numero(n), Offset(en(n), y + 26), 14);
    }
    pintarFigura(canvas, ovalo(en(inicio), y, 20, 20), Pinturas.amarillo, 3);

    if (cambio case final cambio?) {
      // La flecha solo dice el sentido: siempre mide lo mismo.
      final sentido = cambio > 0 ? 1.0 : -1.0;
      final cola = Offset(en(inicio) + 4 * sentido, 18);
      final punta = cola + Offset(44 * sentido, 0);
      final azul = trazo(5)..color = Pinturas.azul;
      canvas
        ..drawLine(cola, punta, azul)
        ..drawLine(punta, punta + Offset(-11 * sentido, -9), azul)
        ..drawLine(punta, punta + Offset(-11 * sentido, 9), azul);
    }
  }

  @override
  bool shouldRepaint(_PintorDeRecta anterior) =>
      anterior.inicio != inicio || anterior.cambio != cambio;
}
