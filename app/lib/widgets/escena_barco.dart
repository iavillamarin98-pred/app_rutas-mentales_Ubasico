import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Dibujo provisional de la bienvenida: un barco rumbo a la isla.
class EscenaBarco extends StatelessWidget {
  const EscenaBarco({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Un barco navega hacia una isla con un templo griego.',
    child: Container(
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colores.marino, width: 2),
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
      ..color = Colores.marino
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeJoin = StrokeJoin.round;

    void figura(Path forma, Color color) {
      canvas.drawPath(forma, Paint()..color = color);
      canvas.drawPath(forma, linea);
    }

    Path puntos(List<Offset> lista) => Path()..addPolygon(lista, true);

    canvas.drawRect(const Rect.fromLTWH(0, 0, 130, 100), Paint()..color = const Color(0xFFF3DFC1));
    figura(Path()..addOval(const Rect.fromLTWH(70, 10, 38, 38)), Colores.amarillo);
    canvas.drawRect(const Rect.fromLTWH(0, 58, 130, 42), Paint()..color = const Color(0xFF7FA6E0));

    // Isla y templo.
    figura(
      Path()
        ..moveTo(76, 62)
        ..quadraticBezierTo(100, 38, 134, 52)
        ..lineTo(134, 62)
        ..close(),
      Colores.verde,
    );
    figura(puntos(const [Offset(92, 32), Offset(105, 24), Offset(118, 32)]), Colores.tarjeta);
    for (var x = 94.0; x <= 113; x += 6) {
      figura(Path()..addRect(Rect.fromLTWH(x, 32, 3, 14)), Colores.tarjeta);
    }
    figura(Path()..addRect(const Rect.fromLTWH(91, 46, 28, 3)), Colores.tarjeta);

    // Barco.
    figura(Path()..addRect(const Rect.fromLTWH(41, 20, 2, 50)), const Color(0xFFB9714F));
    figura(puntos(const [Offset(39, 24), Offset(39, 62), Offset(14, 62)]), Colores.tarjeta);
    figura(puntos(const [Offset(45, 30), Offset(45, 62), Offset(66, 62)]), Colores.lila);
    figura(puntos(const [Offset(43, 14), Offset(56, 18), Offset(43, 22)]), Colores.azul);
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
  }

  @override
  bool shouldRepaint(_PintorDelBarco anterior) => false;
}
