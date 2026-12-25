import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../tema.dart';

// Trazos que comparten los dibujos de la app: borde marino y relleno plano.

Paint trazo([double ancho = 3]) => Paint()
  ..color = Pinturas.marino
  ..style = PaintingStyle.stroke
  ..strokeWidth = ancho
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void pintarFigura(Canvas canvas, Path forma, Color color, [double ancho = 3]) => canvas
  ..drawPath(forma, Paint()..color = color)
  ..drawPath(forma, trazo(ancho));

Path estrella(Offset centro, double radio) => Path()
  ..addPolygon([
    for (var i = 0; i < 10; i++)
      centro + Offset.fromDirection(-pi / 2 + i * pi / 5, i.isEven ? radio : radio * 0.45),
  ], true);

Path ovalo(double x, double y, double ancho, double alto) =>
    Path()..addOval(Rect.fromCenter(center: Offset(x, y), width: ancho, height: alto));

Path caja(double x, double y, double ancho, double alto, [double radio = 0]) =>
    Path()
      ..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, ancho, alto), Radius.circular(radio)));

Path poligono(List<(double, double)> puntos) =>
    Path()..addPolygon([for (final (x, y) in puntos) Offset(x, y)], true);

/// Texto que es parte de un dibujo: no crece con la letra del celular.
void pintarTexto(
  Canvas canvas,
  String texto,
  Offset centro,
  double tamano, {
  Color color = Pinturas.marino,
}) {
  final pintor = TextPainter(
    text: TextSpan(
      text: texto,
      style: TextStyle(
        fontFamily: 'Lexend',
        fontSize: tamano,
        fontWeight: FontWeight.w800,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  pintor
    ..paint(canvas, centro - Offset(pintor.width / 2, pintor.height / 2))
    ..dispose();
}

/// Dibuja algo hecho en una hoja de 100 x 100 en otro lugar y tamaño.
void colocar(Canvas canvas, Offset esquina, double tamano, void Function() pintar) {
  canvas
    ..save()
    ..translate(esquina.dx, esquina.dy)
    ..scale(tamano / 100);
  pintar();
  canvas.restore();
}
