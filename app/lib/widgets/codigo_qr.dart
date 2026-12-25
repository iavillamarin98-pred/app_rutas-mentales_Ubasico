import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../servicios/idioma.dart';

/// Dibuja un texto corto como código QR. Siempre negro sobre blanco: así lo leen las cámaras.
class CodigoQr extends StatelessWidget {
  const CodigoQr(this.texto, {super.key, this.tamano = 220});

  final String texto;
  final double tamano;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: tr('Código QR del curso'),
    child: Container(
      width: tamano,
      height: tamano,
      // El margen blanco es parte del código: sin él, algunas cámaras no lo encuentran.
      padding: EdgeInsets.all(tamano * 0.1),
      color: const Color(0xFFFFFFFF),
      child: CustomPaint(painter: _Pintor(texto)),
    ),
  );
}

class _Pintor extends CustomPainter {
  _Pintor(this.texto)
    : _imagen = QrImage(
        QrCode(payload: QrPayload.fromString(texto), errorCorrectLevel: QrErrorCorrectLevel.medium),
      );

  final String texto;
  final QrImage _imagen;

  @override
  void paint(Canvas canvas, Size size) {
    final lado = size.width / _imagen.moduleCount;
    final negro = Paint()
      ..color = const Color(0xFF000000)
      ..isAntiAlias = false;
    for (var fila = 0; fila < _imagen.moduleCount; fila++) {
      for (var columna = 0; columna < _imagen.moduleCount; columna++) {
        if (_imagen.isDark(fila, columna)) {
          canvas.drawRect(Rect.fromLTWH(columna * lado, fila * lado, lado, lado), negro);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_Pintor anterior) => anterior.texto != texto;
}
