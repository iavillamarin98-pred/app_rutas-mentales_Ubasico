import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../servicios/avance.dart';
import '../servicios/idioma.dart';
import '../tema.dart';
import 'articulos.dart';
import 'tarjeta.dart';

/// El mar con las islas, unidas por la ruta del barco.
class RutaDeIslas extends StatelessWidget {
  const RutaDeIslas(this.avance, {super.key, required this.alTocar, this.barco});

  final Avance avance;

  /// El barco comprado en la tienda. null = el que tienen todos.
  final Articulo? barco;
  final void Function(Isla isla) alTocar;

  @override
  Widget build(BuildContext context) {
    final siguiente = avance.siguiente;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colores.mar,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colores.tinta, width: 2),
      ),
      child: Column(
        children: [
          for (final (i, isla) in avance.islas.indexed)
            _Parada(
              simbolo: isla.simbolo,
              color: isla.abierta ? isla.color : const Color(0xFFDDD6C8),
              nombre: isla.nombre,
              detalle: isla.abierta ? _resueltos(isla.resueltos) : tr('Muy pronto'),
              alaIzquierda: i.isEven,
              primera: i == 0,
              ultima: i == avance.islas.length - 1,
              aqui: isla == siguiente,
              barco: barco,
              medalla: isla.tieneMedalla,
              alTocar: isla.abierta ? () => alTocar(isla) : null,
            ),
        ],
      ),
    );
  }

  static String _resueltos(int cuantos) => switch (cuantos) {
    0 => tr('Aún no empiezas'),
    1 => tr('1 ejercicio resuelto'),
    _ => tr('{} ejercicios resueltos', [cuantos]),
  };
}

class _Parada extends StatelessWidget {
  const _Parada({
    required this.simbolo,
    required this.color,
    required this.nombre,
    required this.detalle,
    required this.alaIzquierda,
    this.primera = false,
    this.ultima = false,
    this.aqui = false,
    this.barco,
    this.medalla = false,
    this.alTocar,
  });

  final String simbolo;
  final Color color;
  final String nombre;
  final String detalle;
  final bool alaIzquierda;
  final bool primera;
  final bool ultima;

  /// La isla donde conviene seguir.
  final bool aqui;
  final Articulo? barco;
  final bool medalla;

  /// null = isla cerrada.
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final letras = Theme.of(context).textTheme;
    final dibujo = ExcludeSemantics(
      // La tarjeta ya es un botón para el lector de pantalla; el dibujo también se puede tocar.
      child: GestureDetector(
        onTap: alTocar,
        child: CustomPaint(
          size: const Size(_ancho, 96),
          painter: _PintorDeIsla(simbolo, color, medalla: medalla, aqui: aqui, barco: barco),
        ),
      ),
    );
    final tarjeta = Expanded(
      child: MergeSemantics(
        child: Tarjeta(
          color: alTocar == null
              ? Colores.apagado
              : aqui
              ? Colores.amarillo
              : Colores.tarjeta,
          alTocar: alTocar,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (aqui) Text(tr('Sigue aquí'), style: letras.labelLarge),
              Text(nombre, style: letras.titleLarge),
              Text(detalle, style: letras.bodyMedium),
              if (medalla) Text(tr('Medalla ganada')),
            ],
          ),
        ),
      ),
    );
    const espacio = SizedBox(width: 10);
    return CustomPaint(
      painter: _PintorDeRuta(alaIzquierda: alaIzquierda, primera: primera, ultima: ultima),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: alaIzquierda ? [dibujo, espacio, tarjeta] : [tarjeta, espacio, dibujo],
        ),
      ),
    );
  }
}

const _ancho = 104.0;

/// La línea de puntos que pasa por la isla y sigue hacia la próxima.
class _PintorDeRuta extends CustomPainter {
  const _PintorDeRuta({required this.alaIzquierda, required this.primera, required this.ultima});

  final bool alaIzquierda;
  final bool primera;
  final bool ultima;

  @override
  void paint(Canvas canvas, Size size) {
    final isla = Offset(alaIzquierda ? _ancho / 2 : size.width - _ancho / 2, size.height / 2);
    final camino = Path();
    if (!primera) {
      camino
        ..moveTo(size.width / 2, 0)
        ..quadraticBezierTo(isla.dx, 0, isla.dx, isla.dy);
    }
    if (!ultima) {
      camino
        ..moveTo(isla.dx, isla.dy)
        ..quadraticBezierTo(isla.dx, size.height, size.width / 2, size.height);
    }
    final trazo = Paint()
      ..color = Pinturas.marino
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final tramo in camino.computeMetrics()) {
      for (var desde = 0.0; desde < tramo.length; desde += 14) {
        canvas.drawPath(tramo.extractPath(desde, desde + 5), trazo);
      }
    }
  }

  @override
  bool shouldRepaint(_PintorDeRuta anterior) =>
      anterior.alaIzquierda != alaIzquierda ||
      anterior.primera != primera ||
      anterior.ultima != ultima;
}

/// Una isla con arena, una colina del color del tema y su símbolo.
class _PintorDeIsla extends CustomPainter {
  const _PintorDeIsla(
    this.simbolo,
    this.color, {
    required this.medalla,
    required this.aqui,
    required this.barco,
  });

  final String simbolo;
  final Color color;
  final bool medalla;
  final bool aqui;
  final Articulo? barco;

  @override
  void paint(Canvas canvas, Size size) {
    final linea = Paint()
      ..color = Pinturas.marino
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    void figura(Path forma, Color relleno) {
      canvas
        ..drawPath(forma, Paint()..color = relleno)
        ..drawPath(forma, linea);
    }

    // Espuma, arena y colina.
    canvas.drawOval(
      const Rect.fromLTWH(0, 60, 104, 36),
      Paint()..color = Colors.white.withValues(alpha: 0.7),
    );
    figura(Path()..addOval(const Rect.fromLTWH(6, 60, 92, 28)), const Color(0xFFF6E2B3));
    figura(
      Path()
        ..moveTo(16, 74)
        ..cubicTo(18, 0, 86, 0, 88, 74)
        ..quadraticBezierTo(52, 84, 16, 74)
        ..close(),
      color,
    );
    // Palmera pequeña a un lado.
    final palmera = Paint()
      ..color = const Color(0xFF3F8F5B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(92, 74), const Offset(94, 52), linea);
    canvas
      ..drawArc(const Rect.fromLTWH(82, 48, 12, 12), 3.3, 2.2, false, palmera)
      ..drawArc(const Rect.fromLTWH(92, 48, 11, 12), 3.9, 2.2, false, palmera);

    // El símbolo es parte del dibujo: no crece con la letra del celular.
    final texto = TextPainter(
      text: TextSpan(
        text: simbolo,
        style: const TextStyle(
          fontFamily: 'Lexend',
          fontSize: 30,
          fontWeight: FontWeight.w800,
          color: Pinturas.marino,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    // Un símbolo largo, como ( )², se achica para que quepa en la colina.
    final escala = min(1.0, 56 / texto.width);
    canvas
      ..save()
      ..translate(52, 48)
      ..scale(escala);
    texto.paint(canvas, Offset(-texto.width / 2, -texto.height / 2));
    canvas.restore();
    texto.dispose();

    // El barco espera en la isla donde conviene seguir.
    if (aqui) {
      canvas
        ..save()
        ..translate(-4, 56)
        ..scale(0.4);
      pintarBarco(canvas, barco);
      canvas.restore();
    }

    if (medalla) {
      figura(
        Path()..addOval(Rect.fromCircle(center: const Offset(18, 18), radius: 14)),
        Pinturas.amarillo,
      );
      canvas.drawPath(
        Path()
          ..moveTo(11, 18)
          ..lineTo(16, 24)
          ..lineTo(25, 13),
        linea,
      );
    }
  }

  @override
  bool shouldRepaint(_PintorDeIsla anterior) =>
      anterior.simbolo != simbolo ||
      anterior.color != color ||
      anterior.medalla != medalla ||
      anterior.aqui != aqui ||
      anterior.barco != barco;
}
