import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../tema.dart';
import 'aristoteles.dart';

/// Dibujo provisional de la bienvenida: un barco rumbo a la isla.
class EscenaBarco extends StatelessWidget {
  const EscenaBarco({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: tr('Aristóteles navega en su barco hacia una isla con un templo griego.'),
    child: Container(
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colores.tinta, width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: AspectRatio(aspectRatio: 1.3, child: CustomPaint(painter: _PintorDelBarco())),
      ),
    ),
  );
}

class _PintorDelBarco extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Se dibuja en una hoja de 130 x 100 y se estira al tamaño real.
    canvas.scale(size.width / 130, size.height / 100);
    final linea = Paint()
      ..color = Pinturas.marino
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeJoin = StrokeJoin.round;

    void figura(Path forma, Color color) {
      canvas.drawPath(forma, Paint()..color = color);
      canvas.drawPath(forma, linea);
    }

    Path puntos(List<Offset> lista) => Path()..addPolygon(lista, true);

    canvas.drawRect(const Rect.fromLTWH(0, 0, 130, 100), Paint()..color = const Color(0xFFF3DFC1));
    figura(Path()..addOval(const Rect.fromLTWH(70, 10, 38, 38)), Pinturas.amarillo);
    canvas.drawRect(const Rect.fromLTWH(0, 58, 130, 42), Paint()..color = const Color(0xFF7FA6E0));

    // Montañas a lo lejos.
    figura(
      Path()
        ..moveTo(-2, 58)
        ..quadraticBezierTo(16, 38, 34, 50)
        ..quadraticBezierTo(52, 36, 76, 58)
        ..close(),
      const Color(0xFFC3B2E6),
    );

    // Isla y templo.
    figura(
      Path()
        ..moveTo(76, 62)
        ..quadraticBezierTo(100, 38, 134, 52)
        ..lineTo(134, 62)
        ..close(),
      Pinturas.verde,
    );
    figura(puntos(const [Offset(92, 32), Offset(105, 24), Offset(118, 32)]), Pinturas.blanco);
    for (var x = 94.0; x <= 113; x += 6) {
      figura(Path()..addRect(Rect.fromLTWH(x, 32, 3, 14)), Pinturas.blanco);
    }
    figura(Path()..addRect(const Rect.fromLTWH(91, 46, 28, 3)), Pinturas.blanco);

    // Barco.
    figura(Path()..addRect(const Rect.fromLTWH(41, 20, 2, 50)), const Color(0xFFB9714F));
    figura(puntos(const [Offset(39, 24), Offset(39, 62), Offset(14, 62)]), Pinturas.blanco);
    // Aristóteles va sentado: el casco le tapa la parte de abajo.
    canvas
      ..save()
      ..translate(44, 40)
      ..scale(0.32);
    pintarAristoteles(canvas);
    canvas.restore();
    figura(puntos(const [Offset(43, 14), Offset(56, 18), Offset(43, 22)]), Pinturas.azul);
    figura(
      Path()
        ..moveTo(10, 68)
        ..lineTo(74, 68)
        ..quadraticBezierTo(68, 86, 54, 86)
        ..lineTo(28, 86)
        ..quadraticBezierTo(14, 86, 10, 68)
        ..close(),
      const Color(0xFFC97B55),
    );

    // Olas.
    for (final (x, y) in [(84.0, 72.0), (104.0, 82.0), (80.0, 92.0), (18.0, 93.0)]) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x + 10, y),
        Paint()
          ..color = Pinturas.blanco
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_PintorDelBarco anterior) => false;
}
