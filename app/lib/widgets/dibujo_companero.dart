import 'package:material_ui/material_ui.dart';

import '../tema.dart';
import 'articulos.dart';
import 'avatar_propio.dart';

/// Con quién viaja: uno de los compañeros o el avatar que creó.
abstract interface class Personaje {
  static Personaje? deCuenta(Map<String, dynamic> cuenta) =>
      Companero.values.asNameMap()[cuenta['companero']] ?? AvatarPropio.guardado(cuenta);
}

/// Los tres compañeros. El nombre de cada uno es el que espera el backend.
enum Companero implements Personaje {
  rutin('Rutín', 'Un robot de colores que ordena todo.'),
  sofia('Sofía', 'Una búha observadora. Le gustan los acertijos.'),
  pitagoras('Pitágoras', 'Un gato curioso. Busca patrones.');

  const Companero(this.nombre, this.frase);

  final String nombre;
  final String frase;
}

/// Dibujo del compañero o del avatar, hecho con figuras simples.
class DibujoCompanero extends StatelessWidget {
  const DibujoCompanero(this.companero, {super.key, this.tamano = 88, this.accesorio});

  final Personaje companero;
  final double tamano;

  /// Lo que lleva puesto de la tienda.
  final Articulo? accesorio;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(tamano), painter: _Pintor(companero, accesorio)),
  );
}

/// Pinta al compañero en una hoja de 100 x 100, para ponerlo dentro de otra escena.
void pintarCompanero(Canvas canvas, Personaje companero, Articulo? accesorio) =>
    _Pintor(companero, accesorio).paint(canvas, const Size.square(100));

class _Pintor extends CustomPainter {
  const _Pintor(this.companero, this.accesorio);

  final Personaje companero;
  final Articulo? accesorio;

  static const _lila = Color(0xFFA48BD8);
  static const _naranja = Color(0xFFF2B27A);
  static const _celeste = Color(0xFF9CC7EE);

  @override
  void paint(Canvas canvas, Size size) {
    // Se dibuja en una hoja de 100 x 100 y se ajusta al tamaño pedido.
    canvas.scale(size.width / 100);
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

    Path puntos(List<Offset> lista) => Path()..addPolygon(lista, true);
    Path ovalo(double x, double y, double ancho, double alto) =>
        Path()..addOval(Rect.fromCenter(center: Offset(x, y), width: ancho, height: alto));
    Path caja(double x, double y, double ancho, double alto, double radio) => Path()
      ..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, ancho, alto), Radius.circular(radio)));
    void punto(double x, double y, double radio) =>
        canvas.drawCircle(Offset(x, y), radio, Paint()..color = Pinturas.marino);

    switch (companero) {
      case Companero.rutin:
        canvas.drawLine(const Offset(50, 18), const Offset(50, 8), linea);
        figura(ovalo(50, 8, 8, 8), Pinturas.amarillo);
        figura(caja(36, 86, 10, 10, 2), Pinturas.azul);
        figura(caja(54, 86, 10, 10, 2), Pinturas.azul);
        figura(caja(12, 60, 14, 9, 4), Pinturas.coral);
        figura(caja(74, 60, 14, 9, 4), Pinturas.coral);
        // Cuerpo cuadriculado de cuatro colores.
        figura(caja(28, 54, 22, 16, 2), Pinturas.verde);
        figura(caja(50, 54, 22, 16, 2), Pinturas.amarillo);
        figura(caja(28, 70, 22, 16, 2), Pinturas.coral);
        figura(caja(50, 70, 22, 16, 2), _lila);
        figura(caja(24, 18, 52, 34, 8), _celeste);
        punto(39, 33, 4);
        punto(61, 33, 4);
        canvas.drawArc(const Rect.fromLTWH(42, 34, 16, 10), 0.3, 2.5, false, linea);
      case Companero.sofia:
        figura(
          Path()
            ..moveTo(20, 12)
            ..lineTo(40, 20)
            ..lineTo(60, 20)
            ..lineTo(80, 12)
            ..quadraticBezierTo(92, 60, 76, 84)
            ..quadraticBezierTo(50, 98, 24, 84)
            ..quadraticBezierTo(8, 60, 20, 12)
            ..close(),
          _lila,
        );
        figura(ovalo(50, 72, 38, 34), Pinturas.lila);
        figura(ovalo(35, 40, 28, 28), Pinturas.blanco);
        figura(ovalo(65, 40, 28, 28), Pinturas.blanco);
        punto(37, 40, 5);
        punto(63, 40, 5);
        figura(puntos(const [Offset(45, 50), Offset(55, 50), Offset(50, 58)]), Pinturas.amarillo);
      case Companero.pitagoras:
        figura(
          Path()
            ..moveTo(72, 88)
            ..quadraticBezierTo(98, 84, 88, 60)
            ..quadraticBezierTo(86, 74, 70, 74)
            ..close(),
          _naranja,
        );
        figura(ovalo(50, 78, 46, 38), _naranja);
        figura(ovalo(50, 82, 24, 24), Pinturas.blanco);
        figura(
          Path()
            ..moveTo(20, 8)
            ..lineTo(40, 20)
            ..lineTo(60, 20)
            ..lineTo(80, 8)
            ..quadraticBezierTo(90, 60, 50, 62)
            ..quadraticBezierTo(10, 60, 20, 8)
            ..close(),
          _naranja,
        );
        punto(36, 36, 4.5);
        punto(64, 36, 4.5);
        figura(puntos(const [Offset(46, 44), Offset(54, 44), Offset(50, 49)]), Pinturas.coral);
        for (final y in [44.0, 51.0]) {
          canvas.drawLine(Offset(30, y), Offset(14, y + 1), linea..strokeWidth = 2);
          canvas.drawLine(Offset(70, y), Offset(86, y + 1), linea);
        }
      case final AvatarPropio avatar:
        pintarAvatar(canvas, avatar);
    }
    if (accesorio case final accesorio?) pintarAccesorio(canvas, companero, accesorio);
  }

  @override
  bool shouldRepaint(_Pintor anterior) =>
      anterior.companero != companero || anterior.accesorio != accesorio;
}
