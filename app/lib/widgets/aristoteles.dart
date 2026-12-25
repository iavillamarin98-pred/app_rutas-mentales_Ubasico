import 'package:material_ui/material_ui.dart';

import '../servicios/ajustes.dart';
import '../servicios/idioma.dart';
import '../tema.dart';
import 'boton_de_voz.dart';
import 'tarjeta.dart';
import 'texto_con_x.dart';

/// Dibuja a Aristóteles de medio cuerpo en una hoja de 100 x 100.
/// Está aparte para poder ponerlo también dentro de otras escenas.
void pintarAristoteles(Canvas canvas) {
  const piel = Color(0xFFE0A878);
  const cabello = Color(0xFFFFF8E8);
  final linea = Paint()
    ..color = Pinturas.marino
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void figura(Path forma, Color color) {
    canvas.drawPath(forma, Paint()..color = color);
    canvas.drawPath(forma, linea);
  }

  Path ovalo(double x, double y, double ancho, double alto) =>
      Path()..addOval(Rect.fromCenter(center: Offset(x, y), width: ancho, height: alto));

  // Túnica blanca con manto.
  figura(
    Path()
      ..moveTo(14, 98)
      ..quadraticBezierTo(16, 70, 38, 66)
      ..lineTo(62, 66)
      ..quadraticBezierTo(84, 70, 86, 98)
      ..close(),
    Pinturas.blanco,
  );
  figura(
    Path()
      ..moveTo(28, 70)
      ..lineTo(44, 66)
      ..lineTo(80, 98)
      ..lineTo(48, 98)
      ..close(),
    const Color(0xFFD9694A),
  );
  // Cabello, orejas y cara.
  figura(ovalo(50, 32, 54, 50), cabello);
  figura(ovalo(25, 42, 9, 12), piel);
  figura(ovalo(75, 42, 9, 12), piel);
  figura(ovalo(50, 40, 44, 46), piel);
  // Barba y bigote.
  figura(
    Path()
      ..moveTo(28, 44)
      ..quadraticBezierTo(30, 78, 50, 80)
      ..quadraticBezierTo(70, 78, 72, 44)
      ..quadraticBezierTo(64, 56, 50, 52)
      ..quadraticBezierTo(36, 56, 28, 44)
      ..close(),
    cabello,
  );
  canvas.drawArc(const Rect.fromLTWH(43, 56, 14, 9), 0.2, 2.7, false, linea);
  // Ojos, cejas y nariz.
  for (final x in [41.0, 59.0]) {
    canvas.drawCircle(Offset(x, 38), 2.8, Paint()..color = Pinturas.marino);
    canvas.drawLine(Offset(x - 5, 31), Offset(x + 5, 31), linea);
  }
  canvas.drawLine(const Offset(50, 40), const Offset(48, 47), linea);
}

class DibujoAristoteles extends StatelessWidget {
  const DibujoAristoteles({super.key, this.tamano = 76});

  final double tamano;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(tamano), painter: _Pintor()),
  );
}

class _Pintor extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    pintarAristoteles(canvas);
  }

  @override
  bool shouldRepaint(_Pintor anterior) => false;
}

/// Aristóteles y lo que dice: saludos y pistas.
class AristotelesDice extends StatelessWidget {
  const AristotelesDice(this.texto, {super.key, this.ajustes});

  final String texto;

  /// Con ajustes, sale el botón para escucharlo.
  final Ajustes? ajustes;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: tr('Aristóteles dice:'),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            const DibujoAristoteles(),
            if (ajustes case final ajustes?) ...[
              const SizedBox(height: 8),
              BotonDeVoz(texto, ajustes: ajustes),
            ],
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Tarjeta(color: Colores.lila, child: TextoConX(texto)),
        ),
      ],
    ),
  );
}
