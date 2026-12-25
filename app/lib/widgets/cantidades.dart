import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../tema.dart';
import 'tarjeta.dart';
import 'trazos.dart';

/// Lo que se cuenta en una escena: objetos, una balanza o una escala.
/// Las cantidades vienen del backend y coinciden con el ejercicio.
///
/// La descripción de la escena ya dice todo esto al lector de pantalla.
class Cantidades extends StatelessWidget {
  const Cantidades(this.datos, {super.key});

  final Map<String, dynamic> datos;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Tarjeta(
      // Papel claro en todos los temas: los dibujos tienen borde oscuro.
      color: Pinturas.blanco,
      child: switch (datos['tipo']) {
        'objetos' => _Grupos(datos['grupos'] as List),
        'balanza' => Balanza(
          izquierda: _Grupos(datos['izquierda'] as List, tamano: 30),
          derecha: _Grupos(datos['derecha'] as List, tamano: 30),
        ),
        'recta' => SizedBox(
          height: 300,
          width: double.infinity,
          child: CustomPaint(
            painter: _PintorDeEscala(
              '${datos['medida']}',
              datos['inicio'] as int,
              datos['cambio'] as int,
            ),
          ),
        ),
        _ => const SizedBox.shrink(),
      },
    ),
  );
}

class _Grupos extends StatelessWidget {
  const _Grupos(this.grupos, {this.tamano = 42});

  final List<dynamic> grupos;
  final double tamano;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      for (final (i, grupo) in grupos.indexed) ...[
        if (i > 0) const SizedBox(height: 14),
        if (grupo['quitar'] == true)
          Text(
            tr('Se quitan'),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Pinturas.marino),
          ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var n = 0; n < (grupo['cantidad'] as int); n++)
              CustomPaint(
                size: Size.square(grupo['pieza'] == 'cofre' ? tamano * 1.25 : tamano),
                painter: PintorDePieza(
                  '${grupo['pieza']}',
                  grupo['contenido'] as int?,
                  tachada: grupo['quitar'] == true,
                ),
              ),
          ],
        ),
      ],
    ],
  );
}

/// Una balanza: en equilibrio, los dos lados pesan igual.
class Balanza extends StatelessWidget {
  const Balanza({super.key, required this.izquierda, required this.derecha, this.pesaMas});

  final Widget izquierda;
  final Widget derecha;

  /// El lado que baja. null = está en equilibrio.
  final AxisDirection? pesaMas;

  static const _desnivel = 22.0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        // Las piezas se apoyan en los platos.
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: pesaMas == AxisDirection.right ? _desnivel : 0),
              child: izquierda,
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: pesaMas == AxisDirection.left ? _desnivel : 0),
              child: derecha,
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      SizedBox(
        height: 64,
        width: double.infinity,
        child: CustomPaint(painter: _PintorDeBalanza(pesaMas)),
      ),
    ],
  );
}

class _PintorDeBalanza extends CustomPainter {
  const _PintorDeBalanza(this.pesaMas);

  final AxisDirection? pesaMas;

  @override
  void paint(Canvas canvas, Size size) {
    final ancho = size.width;
    final plato = (ancho - 24) / 2;
    // Cuánto sube cada plato: sube el que pesa menos.
    final sube = [
      pesaMas == AxisDirection.right ? Balanza._desnivel : 0.0,
      pesaMas == AxisDirection.left ? Balanza._desnivel : 0.0,
    ];
    final eje = 16 - (sube[0] + sube[1]) / 2;
    pintarFigura(canvas, caja(ancho / 2 - 4, eje, 8, 54 - eje), Pinturas.lila, 2.5);
    pintarFigura(canvas, caja(ancho / 2 - 32, 52, 64, 9, 4), Pinturas.lila, 2.5);
    canvas.drawLine(
      Offset(plato / 2, 18 - sube[0]),
      Offset(ancho - plato / 2, 18 - sube[1]),
      trazo(5),
    );
    for (final (i, x) in [0.0, ancho - plato].indexed) {
      final y = -sube[i];
      canvas.drawLine(Offset(x + plato / 2, y + 8), Offset(x + plato / 2, y + 18), trazo(4));
      pintarFigura(canvas, caja(x + 1, y + 1, plato - 2, 8, 4), Pinturas.amarillo, 2.5);
    }
  }

  @override
  bool shouldRepaint(_PintorDeBalanza anterior) => anterior.pesaMas != pesaMas;
}

/// Una moneda, una manzana, un cofre, una bolsa… en una hoja de 100 x 100.
class PintorDePieza extends CustomPainter {
  const PintorDePieza(this.pieza, this.contenido, {required this.tachada});

  final String pieza;

  /// Lo que guarda un cofre, una bolsa o una caja. null = está cerrado: guarda x, y la caja y.
  final int? contenido;
  final bool tachada;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    const grueso = 5.0;
    switch (pieza) {
      case 'moneda':
        pintarFigura(canvas, ovalo(50, 50, 84, 84), Pinturas.amarillo, grueso);
        canvas.drawPath(ovalo(50, 50, 56, 56), trazo(3));
        pintarFigura(canvas, estrella(const Offset(50, 51), 18), Pinturas.blanco, 3);
      case 'llave':
        const dorado = Color(0xFFF0C04F);
        pintarFigura(canvas, caja(44, 44, 12, 48, 3), dorado, grueso);
        pintarFigura(canvas, caja(54, 72, 20, 9, 2), dorado, grueso);
        pintarFigura(canvas, caja(54, 56, 14, 9, 2), dorado, grueso);
        pintarFigura(canvas, ovalo(50, 28, 44, 44), dorado, grueso);
        pintarFigura(canvas, ovalo(50, 28, 16, 16), Pinturas.blanco, grueso);
      case 'concha':
        pintarFigura(
          canvas,
          Path()
            ..moveTo(38, 88)
            ..lineTo(62, 88)
            ..lineTo(66, 76)
            ..cubicTo(110, 52, 92, 10, 50, 12)
            ..cubicTo(8, 10, -10, 52, 34, 76)
            ..close(),
          Pinturas.coral,
          grueso,
        );
        for (final x in [24.0, 50.0, 76.0]) {
          canvas.drawLine(Offset(50 + (x - 50) * 0.3, 74), Offset(x, 26), trazo(3.5));
        }
      case 'manzana':
        pintarFigura(
          canvas,
          Path()
            ..moveTo(50, 30)
            ..cubicTo(20, 10, -4, 44, 18, 76)
            ..cubicTo(30, 98, 42, 92, 50, 88)
            ..cubicTo(58, 92, 70, 98, 82, 76)
            ..cubicTo(104, 44, 80, 10, 50, 30)
            ..close(),
          const Color(0xFFEB7D6B),
          grueso,
        );
        canvas.drawLine(const Offset(50, 30), const Offset(54, 10), trazo(grueso));
        pintarFigura(canvas, ovalo(68, 14, 24, 12), const Color(0xFF7BC88F), 4);
      case 'cofre':
        _cofre(canvas);
      case 'bolsa':
        _bolsa(canvas);
      case 'caja':
        _caja(canvas);
    }
    if (tachada) {
      canvas
        ..drawLine(const Offset(8, 92), const Offset(92, 8), trazo(16)..color = Pinturas.blanco)
        ..drawLine(const Offset(8, 92), const Offset(92, 8), trazo(8));
    }
  }

  void _bolsa(Canvas canvas) {
    const tela = Color(0xFFE9B872);
    // El cuello, atado con una cinta.
    pintarFigura(
      canvas,
      poligono([(34, 26), (26, 6), (42, 12), (50, 4), (58, 12), (74, 6), (66, 26)]),
      tela,
      4,
    );
    pintarFigura(
      canvas,
      Path()
        ..moveTo(36, 28)
        ..cubicTo(6, 44, -4, 94, 20, 95)
        ..lineTo(80, 95)
        ..cubicTo(104, 94, 94, 44, 64, 28)
        ..close(),
      tela,
      4,
    );
    pintarFigura(canvas, caja(30, 22, 40, 10, 5), const Color(0xFFD9694A), 4);
    _etiqueta(canvas, 46, 'x', Pinturas.azul);
  }

  /// Cuadrada y con tapa, para no confundirla con la bolsa aunque no se vean los colores.
  void _caja(Canvas canvas) {
    const carton = Color(0xFFBFA3E3);
    pintarFigura(canvas, caja(10, 26, 80, 69, 5), carton, 4);
    pintarFigura(canvas, caja(4, 10, 92, 20, 5), const Color(0xFFD9C6F2), 4);
    _etiqueta(canvas, 44, 'y', Pinturas.rosa);
  }

  /// El papel con lo que guarda: la letra si está cerrada, o el número.
  void _etiqueta(Canvas canvas, double y, String letra, Color color) {
    pintarFigura(canvas, caja(22, y, 56, 38, 12), Pinturas.blanco, 3);
    final dentro = contenido == null ? letra : '$contenido'.replaceAll('-', '−');
    pintarTexto(
      canvas,
      dentro,
      Offset(50, y + (contenido == null ? 16 : 19)),
      dentro.length > 2 ? 24 : 32,
      color: contenido == null ? color : Pinturas.marino,
    );
  }

  void _cofre(Canvas canvas) {
    const madera = Color(0xFFD9935F);
    if (contenido == null) {
      pintarFigura(
        canvas,
        Path()
          ..moveTo(6, 42)
          ..quadraticBezierTo(8, 14, 50, 14)
          ..quadraticBezierTo(92, 14, 94, 42)
          ..close(),
        madera,
        4,
      );
    } else {
      // Tapa levantada y el interior a la vista.
      pintarFigura(canvas, poligono([(10, 42), (18, 6), (82, 6), (90, 42)]), madera, 4);
      pintarFigura(canvas, ovalo(50, 42, 80, 16), Pinturas.amarillo, 4);
    }
    pintarFigura(canvas, caja(6, 42, 88, 48, 6), madera, 4);
    pintarFigura(canvas, caja(26, 48, 48, 36, 8), Pinturas.blanco, 3);
    pintarTexto(
      canvas,
      contenido == null ? 'x' : '$contenido',
      Offset(50, contenido == null ? 63 : 66),
      30,
      color: contenido == null ? Pinturas.azul : Pinturas.marino,
    );
  }

  @override
  bool shouldRepaint(PintorDePieza anterior) =>
      anterior.pieza != pieza || anterior.contenido != contenido || anterior.tachada != tachada;
}

/// Escala vertical de -20 a 20: metros sobre y bajo el agua, o grados.
/// Marca dónde empieza y hacia dónde va, pero no dónde termina: eso es el ejercicio.
class _PintorDeEscala extends CustomPainter {
  const _PintorDeEscala(this.medida, this.inicio, this.cambio);

  final String medida;
  final int inicio;
  final int cambio;

  @override
  void paint(Canvas canvas, Size size) {
    const margen = 12.0;
    final paso = (size.height - margen * 2) / 40;
    double altura(int numero) => margen + (20 - numero) * paso;
    const x = 64.0;

    // Bajo cero: el agua, o el frío.
    canvas.drawRect(
      Rect.fromLTRB(x, altura(0), size.width, size.height),
      Paint()..color = const Color(0xFFCDE4F6),
    );
    canvas
      ..drawLine(Offset(x, altura(0)), Offset(size.width, altura(0)), trazo(2.5))
      ..drawLine(Offset(x, altura(20)), Offset(x, altura(-20)), trazo(3));
    for (var n = -20; n <= 20; n++) {
      final largo = n % 5 == 0 ? 12.0 : 6.0;
      canvas.drawLine(Offset(x - largo, altura(n)), Offset(x, altura(n)), trazo(2));
      if (n % 5 == 0) pintarTexto(canvas, '$n', Offset(x - 34, altura(n)), 16);
    }

    final y = altura(inicio);
    pintarFigura(canvas, ovalo(x, y, 18, 18), Pinturas.amarillo, 3);
    pintarTexto(canvas, '$inicio', Offset(x + 34, y), 22);

    // La flecha solo dice el sentido: siempre mide lo mismo.
    final sube = cambio > 0;
    final flecha = size.width * 0.72;
    final centro = y.clamp(70.0, size.height - 70.0);
    final punta = centro + (sube ? -34 : 34);
    final cola = centro + (sube ? 34 : -34);
    final azul = trazo(6)..color = Pinturas.azul;
    canvas
      ..drawLine(Offset(flecha, cola), Offset(flecha, punta), azul)
      ..drawLine(Offset(flecha, punta), Offset(flecha - 12, punta + (sube ? 14 : -14)), azul)
      ..drawLine(Offset(flecha, punta), Offset(flecha + 12, punta + (sube ? 14 : -14)), azul);
    pintarTexto(
      canvas,
      tr(sube ? 'Sube {} {}' : 'Baja {} {}', [cambio.abs(), tr(medida)]),
      Offset(flecha, cola + (sube ? 18 : -18)),
      17,
    );
  }

  @override
  bool shouldRepaint(_PintorDeEscala anterior) =>
      anterior.medida != medida || anterior.inicio != inicio || anterior.cambio != cambio;
}
