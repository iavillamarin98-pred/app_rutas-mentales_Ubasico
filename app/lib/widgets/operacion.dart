import 'dart:math';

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
      'sistema' => _sistema((datos['ecuaciones'] as List).cast()),
      'inecuacion' => _inecuacion(
        datos['izquierda'] as List,
        '${datos['signo']}',
        datos['derecha'] as List,
      ),
      'semirrecta' => _semirrecta(
        datos['desde'] as int,
        incluido: datos['incluido'] == true,
        sube: datos['hacia'] == 'derecha',
      ),
      'plano' => _plano([
        for (final punto in datos['puntos'] as List) (punto[0] as int, punto[1] as int),
      ]),
      'potencias' => _potencias(
        datos['base'] as int,
        (datos['pasos'] as List).cast(),
        datos['meta'] as int,
      ),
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

  static Widget _plato(List<dynamic> terminos) => Column(
    children: [
      for (final (i, termino) in terminos.indexed) ...[
        if (i > 0) _Signo(termino['resta'] == true ? '−' : '+', tamano: 24),
        _Piezas(termino as Map<String, dynamic>, tamano: 34),
      ],
    ],
  );

  (Widget, String) _ecuacion(List<dynamic> izquierda, List<dynamic> derecha) => (
    Column(
      children: [
        Balanza(izquierda: _plato(izquierda), derecha: _plato(derecha)),
        _Leyenda([...izquierda, ...derecha]),
      ],
    ),
    tr('{}. Pesa igual que: {}', [_describir(izquierda), _describir(derecha)]),
  );

  /// Dos balanzas a la vez: las bolsas y las cajas guardan lo mismo en las dos.
  (Widget, String) _sistema(List<Map<String, dynamic>> ecuaciones) {
    final descripciones = <String>[];
    final todos = <dynamic>[];
    final balanzas = <Widget>[];
    for (final ecuacion in ecuaciones) {
      final izquierda = ecuacion['izquierda'] as List;
      final derecha = ecuacion['derecha'] as List;
      if (balanzas.isNotEmpty) {
        balanzas.add(const Divider(height: 36, thickness: 2, color: Pinturas.marino));
      }
      balanzas.add(Balanza(izquierda: _plato(izquierda), derecha: _plato(derecha)));
      todos
        ..addAll(izquierda)
        ..addAll(derecha);
      descripciones.add(tr('{}. Pesa igual que: {}', [_describir(izquierda), _describir(derecha)]));
    }
    return (Column(children: [...balanzas, _Leyenda(todos)]), descripciones.join('. '));
  }

  /// Una balanza inclinada: un lado pesa más que el otro.
  (Widget, String) _inecuacion(List<dynamic> izquierda, String signo, List<dynamic> derecha) {
    final lado = switch (signo) {
      '>' => tr('El lado izquierdo pesa más.'),
      '>=' => tr('El lado izquierdo pesa más, o igual.'),
      '<' => tr('El lado izquierdo pesa menos.'),
      _ => tr('El lado izquierdo pesa menos, o igual.'),
    };
    return (
      Column(
        children: [
          Balanza(
            izquierda: _plato(izquierda),
            derecha: _plato(derecha),
            pesaMas: signo.startsWith('>') ? AxisDirection.left : AxisDirection.right,
          ),
          _Letra(lado),
          _Leyenda([...izquierda, ...derecha]),
        ],
      ),
      '${tr('A la izquierda: {}. A la derecha: {}.', [_describir(izquierda), _describir(derecha)])} $lado',
    );
  }

  /// Todos los números que cumplen una desigualdad. Solo llega al acertar.
  (Widget, String) _semirrecta(int desde, {required bool incluido, required bool sube}) {
    final numero = _numero(desde);
    final texto = switch ((incluido, sube)) {
      (true, true) => tr('Sirven el {} y todos los números mayores.', [numero]),
      (true, false) => tr('Sirven el {} y todos los números menores.', [numero]),
      (false, true) => tr('Sirven los números mayores que {}, pero no el {}.', [numero, numero]),
      (false, false) => tr('Sirven los números menores que {}, pero no el {}.', [numero, numero]),
    };
    return (
      Column(
        children: [
          SizedBox(
            height: 84,
            width: double.infinity,
            child: CustomPaint(painter: _PintorDeSemirrecta(desde, incluido, sube)),
          ),
          _Letra(texto),
        ],
      ),
      texto,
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

  /// 1, 2, 4, 8: el exponente cuenta cuántas veces se multiplica por la base.
  /// Sin resolver solo se ven el principio y la meta.
  (Widget, String) _potencias(int base, List<int> pasos, int meta) {
    final resuelto = pasos.last == meta;
    final veces = pasos.length - 1;
    final texto = switch ((resuelto, veces)) {
      (false, _) => tr('¿Cuántas veces multiplicas por {} para llegar a {}?', [base, meta]),
      (true, 1) => tr('Multiplicaste 1 vez por {}.', [base]),
      (true, _) => tr('Multiplicaste {} veces por {}.', [veces, base]),
    };
    final por = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Letra('× $base'),
        const Icon(Icons.arrow_right_alt, size: 24, color: Pinturas.marino),
      ],
    );
    return (
      Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 10,
            children: [
              for (final (i, paso) in pasos.indexed) ...[
                if (i > 0) por,
                _Casilla(paso, Pinturas.amarillo),
              ],
              if (!resuelto) ...[por, const _Letra('…', tamano: 26), _Casilla(meta, Pinturas.lila)],
            ],
          ),
          const SizedBox(height: 12),
          _Letra(texto),
        ],
      ),
      '${tr('Empieza en {} y llega a {}.', [pasos.first, meta])} $texto',
    );
  }

  /// Una recta en la cuadrícula. La pendiente se puede contar en los cuadros.
  (Widget, String) _plano(List<(int, int)> puntos) {
    final pregunta = tr('¿Cuánto cambia la altura por cada paso a la derecha?');
    return (
      Column(
        children: [
          SizedBox(
            height: 260,
            width: double.infinity,
            child: CustomPaint(painter: _PintorDePlano(puntos)),
          ),
          const SizedBox(height: 10),
          _Letra(pregunta),
        ],
      ),
      '${tr('Una recta pasa por {} y {}.', [for (final (x, y) in puntos) '($x, $y)'])} $pregunta',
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

    // En x² = 25 se ve un cuadrado con todo, menos cuánto mide x.
    final cuadrado = columnas == 1 && filas == 1;
    final medida = cuadrado && celdas != null && ancho?.first == 'x'
        ? '${(celdas.first as List).first}'
        : null;

    Widget lado(String? texto) => Padding(
      padding: const EdgeInsets.all(8),
      child: Center(child: _Formula(texto ?? '?')),
    );
    return (
      Column(
        children: [
          Table(
            columnWidths: const {0: IntrinsicColumnWidth()},
            defaultColumnWidth: cuadrado ? const FixedColumnWidth(120) : const FlexColumnWidth(),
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
                        height: cuadrado ? 120 : 76,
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
          if (ancho == null || celdas == null || medida != null) ...[
            const SizedBox(height: 10),
            _Letra(switch ((medida, celdas)) {
              (final medida?, _) => tr('¿Qué número, multiplicado por sí mismo, da {}?', [medida]),
              (_, null) => tr('Multiplica los lados para llenar cada parte.'),
              _ => tr('Busca los lados: ¿qué se repite en todas las partes?'),
            }),
          ],
        ],
      ),
      medida != null
          ? '${tr('Un cuadrado. Cada lado mide x.')} '
                '${tr('¿Qué número, multiplicado por sí mismo, da {}?', [medida])}'
          : ancho != null && alto != null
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
    if (termino['pieza'] == 'manzana') {
      return cantidad == 1 ? tr('1 manzana') : tr('{} manzanas', [cantidad]);
    }
    final contenido = termino['contenido'] as int?;
    final esCaja = termino['pieza'] == 'caja';
    final dentro = contenido == null ? (esCaja ? 'y' : 'x') : _numero(contenido);
    if (esCaja) {
      return cantidad == 1
          ? tr('1 caja con {}', [dentro])
          : tr('{} cajas con {} cada una', [cantidad, dentro]);
    }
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
            size: Size.square(termino['pieza'] == 'manzana' ? tamano * 0.85 : tamano * 1.2),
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

/// Qué guarda cada bolsa y cada caja. Es la idea más importante del dibujo: x es una cantidad.
class _Leyenda extends StatelessWidget {
  const _Leyenda(this.terminos);

  final List<dynamic> terminos;

  @override
  Widget build(BuildContext context) {
    final bolsas = terminos.where((t) => t['pieza'] == 'bolsa');
    final cajas = terminos.where((t) => t['pieza'] == 'caja');
    return Column(
      children: [
        if (bolsas.isNotEmpty) ...[
          const SizedBox(height: 12),
          _Letra(switch (bolsas.first['contenido'] as int?) {
            null => tr('Cada bolsa guarda x manzanas.'),
            final int n when n < 0 => tr('Cada bolsa vale {}.', [_numero(n)]),
            1 => tr('Cada bolsa guarda 1 manzana.'),
            final n => tr('Cada bolsa guarda {} manzanas.', [n]),
          }),
        ],
        if (cajas.isNotEmpty) ...[
          const SizedBox(height: 6),
          _Letra(switch (cajas.first['contenido'] as int?) {
            null => tr('Cada caja guarda y manzanas.'),
            final int n when n < 0 => tr('Cada caja vale {}.', [_numero(n)]),
            1 => tr('Cada caja guarda 1 manzana.'),
            final n => tr('Cada caja guarda {} manzanas.', [n]),
          }),
        ],
      ],
    );
  }
}

/// Un número de la fila de potencias.
class _Casilla extends StatelessWidget {
  const _Casilla(this.numero, this.color);

  final int numero;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 46),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Pinturas.marino, width: 2),
    ),
    child: _Letra('$numero', tamano: 20),
  );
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
    enPapel: true,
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

/// La parte de la recta que cumple: círculo lleno si el número también sirve, vacío si no.
class _PintorDeSemirrecta extends CustomPainter {
  const _PintorDeSemirrecta(this.desde, this.incluido, this.sube);

  final int desde;
  final bool incluido;
  final bool sube;

  @override
  void paint(Canvas canvas, Size size) {
    const lados = 5;
    const y = 36.0;
    final paso = (size.width - 32) / (lados * 2);
    double en(int numero) => size.width / 2 + (numero - desde) * paso;

    canvas.drawLine(const Offset(2, y), Offset(size.width - 2, y), trazo(3));
    final cada = paso >= 34 ? 1 : 2;
    for (var n = desde - lados; n <= desde + lados; n++) {
      canvas.drawLine(Offset(en(n), y - 7), Offset(en(n), y + 7), trazo(2));
      if ((n - desde) % cada == 0) {
        pintarTexto(canvas, _numero(n), Offset(en(n), y + 28), n == desde ? 18 : 14);
      }
    }
    final sentido = sube ? 1.0 : -1.0;
    final punta = Offset(sube ? size.width - 6 : 6, y);
    final azul = trazo(8)..color = Pinturas.azul;
    canvas
      ..drawLine(Offset(en(desde), y), punta, azul)
      ..drawLine(punta, punta + Offset(-13 * sentido, -11), azul)
      ..drawLine(punta, punta + Offset(-13 * sentido, 11), azul);
    pintarFigura(
      canvas,
      ovalo(en(desde), y, 24, 24),
      incluido ? Pinturas.azul : Pinturas.blanco,
      4,
    );
  }

  @override
  bool shouldRepaint(_PintorDeSemirrecta anterior) =>
      anterior.desde != desde || anterior.incluido != incluido || anterior.sube != sube;
}

/// Cuadrícula desde (0, 0) con la recta que pasa por dos puntos.
class _PintorDePlano extends CustomPainter {
  const _PintorDePlano(this.puntos);

  final List<(int, int)> puntos;

  @override
  void paint(Canvas canvas, Size size) {
    final [(x1, y1), (x2, y2)] = puntos;
    final ancho = max(6, max(x1, x2) + 1);
    final alto = max(10, max(y1, y2) + 1);
    final cuadros = Rect.fromLTRB(28, 6, size.width - 8, size.height - 26);
    Offset en(num x, num y) => Offset(
      cuadros.left + x * cuadros.width / ancho,
      cuadros.bottom - y * cuadros.height / alto,
    );

    final fina = trazo(1)..color = Pinturas.marino.withValues(alpha: 0.25);
    for (var x = 0; x <= ancho; x++) {
      canvas.drawLine(en(x, 0), en(x, alto), x == 0 ? trazo(3) : fina);
      pintarTexto(canvas, '$x', en(x, 0) + const Offset(0, 15), 14);
    }
    for (var y = 0; y <= alto; y++) {
      canvas.drawLine(en(0, y), en(ancho, y), y == 0 ? trazo(3) : fina);
      if (y > 0 && y.isEven) pintarTexto(canvas, '$y', en(0, y) - const Offset(14, 0), 14);
    }

    // Cuánto se avanza y cuánto se sube entre los dos puntos.
    final esquina = en(x2, y1);
    final escalon = trazo(4)..color = Pinturas.rosa;
    canvas
      ..drawLine(en(x1, y1), esquina, escalon)
      ..drawLine(esquina, en(x2, y2), escalon);

    final sentido = en(x2, y2) - en(x1, y1);
    canvas
      ..save()
      ..clipRect(cuadros)
      ..drawLine(
        en(x1, y1) - sentido * 20,
        en(x2, y2) + sentido * 20,
        trazo(5)..color = Pinturas.azul,
      )
      ..restore();
    for (final (x, y) in puntos) {
      pintarFigura(canvas, ovalo(en(x, y).dx, en(x, y).dy, 15, 15), Pinturas.amarillo, 3);
    }
  }

  @override
  bool shouldRepaint(_PintorDePlano anterior) => anterior.puntos != puntos;
}
