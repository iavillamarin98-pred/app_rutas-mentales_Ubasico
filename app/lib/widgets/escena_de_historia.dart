import 'package:material_ui/material_ui.dart';

import '../tema.dart';
import 'aristoteles.dart';
import 'articulos.dart';
import 'dibujo_companero.dart';
import 'trazos.dart';

/// Dibuja una escena con las piezas que eligió la IA: lugar, momento, personajes y decorado.
/// La IA solo elige de una lista cerrada; todos los dibujos están aquí.
class EscenaDeHistoria extends StatelessWidget {
  const EscenaDeHistoria(this.dibujo, {super.key, required this.cuenta});

  final Map<String, dynamic> dibujo;

  /// Para dibujar a su compañero con lo que lleva puesto.
  final Map<String, dynamic> cuenta;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: '${dibujo['descripcion']}',
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colores.tinta, width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: AspectRatio(
          aspectRatio: 1.5,
          child: CustomPaint(
            painter: _PintorDeEscena(
              dibujo,
              Companero.deCuenta(cuenta) ?? Companero.sofia,
              Articulo.puesto(cuenta, TipoDeArticulo.accesorio),
              Articulo.puesto(cuenta, TipoDeArticulo.barco),
            ),
          ),
        ),
      ),
    ),
  );
}

class _PintorDeEscena extends CustomPainter {
  const _PintorDeEscena(this.dibujo, this.companero, this.accesorio, this.barco);

  final Map<String, dynamic> dibujo;
  final Companero companero;
  final Articulo? accesorio;
  final Articulo? barco;

  static const _agua = Color(0xFF7FB5E0);
  static const _arena = Color(0xFFF6E2B3);
  static const _pasto = Color(0xFF9CCB9F);
  static const _madera = Color(0xFFC97B4A);
  static const _piedra = Color(0xFFEDE3CF);

  // Todo se dibuja en una hoja de 150 x 100.
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 150, size.height / 100);
    final lugar = dibujo['lugar'];
    final noche = dibujo['momento'] == 'noche';
    _cielo(canvas);
    _lugar(canvas, lugar);

    // El decorado del cielo tiene su sitio; el del suelo ocupa los lados y luego el centro.
    final decorado = [for (final pieza in dibujo['decorado'] as List) '$pieza'];
    const sitios = [4.0, 108.0, 57.0];
    var ocupados = 0;
    for (final pieza in decorado) {
      switch (pieza) {
        case 'nube':
          colocar(canvas, const Offset(18, 2), 30, () => _nube(canvas));
        case 'gaviota':
          colocar(canvas, const Offset(64, 6), 20, () => _gaviota(canvas));
        default:
          final sitio = Offset(sitios[ocupados++ % sitios.length], 26);
          colocar(canvas, sitio, 38, () => _delSuelo(canvas, pieza));
      }
    }
    if (noche) {
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 150, 100),
        Paint()..color = Pinturas.marino.withValues(alpha: 0.22),
      );
    }

    final personajes = [for (final quien in dibujo['personajes'] as List) '$quien'];
    final centros = switch (personajes.length) {
      1 => [75.0],
      2 => [50.0, 100.0],
      _ => [33.0, 75.0, 117.0],
    };
    final enBarco = lugar == 'mar';
    for (final (i, quien) in personajes.take(3).indexed) {
      final esquina = Offset(centros[i] - 21, enBarco ? 46 : 55);
      colocar(canvas, esquina, 42, () => _personaje(canvas, quien));
    }
    if (enBarco) {
      // Van sentados: el casco les tapa la parte de abajo.
      pintarFigura(
        canvas,
        Path()
          ..moveTo(4, 80)
          ..lineTo(146, 80)
          ..quadraticBezierTo(136, 97, 118, 97)
          ..lineTo(32, 97)
          ..quadraticBezierTo(14, 97, 4, 80)
          ..close(),
        _madera,
        1.2,
      );
    }
  }

  void _cielo(Canvas canvas) {
    final (cielo, astro) = switch (dibujo['momento']) {
      'noche' => (const Color(0xFF7F86C4), const Color(0xFFFFF6D6)),
      'atardecer' => (const Color(0xFFF8D3B0), const Color(0xFFF2A65A)),
      _ => (const Color(0xFFCDE8F7), Pinturas.amarillo),
    };
    canvas.drawRect(const Rect.fromLTWH(0, 0, 150, 100), Paint()..color = cielo);
    if (dibujo['momento'] == 'noche') {
      for (final (x, y) in [(12.0, 12.0), (52.0, 8.0), (96.0, 20.0), (142.0, 34.0)]) {
        canvas.drawPath(estrella(Offset(x, y), 3), Paint()..color = Pinturas.amarillo);
      }
    }
    // Al atardecer, el sol está más bajo.
    pintarFigura(
      canvas,
      ovalo(122, dibujo['momento'] == 'atardecer' ? 32 : 16, 20, 20),
      astro,
      1.2,
    );
  }

  void _lugar(Canvas canvas, Object? lugar) {
    void franja(double desde, Color color) => canvas
      ..drawRect(Rect.fromLTRB(0, desde, 150, 100), Paint()..color = color)
      ..drawLine(Offset(0, desde), Offset(150, desde), trazo(1.2));

    void olas(List<(double, double)> lugares) {
      final espuma = trazo(1.6)..color = Pinturas.blanco;
      for (final (x, y) in lugares) {
        canvas.drawLine(Offset(x, y), Offset(x + 10, y), espuma);
      }
    }

    switch (lugar) {
      case 'mar':
        franja(52, _agua);
        olas([(8, 60), (60, 58), (122, 64)]);
      case 'playa':
        franja(48, _agua);
        olas([(20, 55), (70, 58), (118, 54)]);
        franja(64, _arena);
      case 'puerto':
        franja(48, _agua);
        olas([(48, 55), (84, 60)]);
        franja(68, _madera);
        for (var x = 15.0; x < 150; x += 20) {
          canvas.drawLine(Offset(x, 68), Offset(x - 6, 100), trazo(0.8));
        }
      case 'templo':
        franja(62, _piedra);
        colocar(canvas, const Offset(38, 0), 74, () => _templo(canvas));
      case 'bosque':
        for (var x = -8.0; x < 150; x += 22) {
          colocar(canvas, Offset(x, 22), 42, () => _arbol(canvas, const Color(0xFF6FA97C)));
        }
        franja(62, _pasto);
      case 'montana':
        pintarFigura(canvas, poligono([(-10, 66), (38, 12), (86, 66)]), Pinturas.lila, 1.2);
        pintarFigura(
          canvas,
          poligono([(28, 23), (38, 12), (48, 23), (42, 27), (37, 23), (32, 27)]),
          Pinturas.blanco,
          1.2,
        );
        pintarFigura(
          canvas,
          poligono([(58, 66), (104, 26), (160, 66)]),
          const Color(0xFFC3B2E6),
          1.2,
        );
        franja(62, _pasto);
      default:
        franja(62, _pasto);
    }
  }

  void _delSuelo(Canvas canvas, String pieza) {
    switch (pieza) {
      case 'barco':
        pintarBarco(canvas, barco);
      case 'templo':
        _templo(canvas);
      case 'arbol':
        _arbol(canvas, const Color(0xFF7BC88F));
      case 'palmera':
        pintarFigura(
          canvas,
          Path()
            ..moveTo(42, 100)
            ..quadraticBezierTo(46, 62, 58, 32)
            ..lineTo(66, 34)
            ..quadraticBezierTo(58, 64, 58, 100)
            ..close(),
          _madera,
        );
        for (final (x, y) in [(18.0, 34.0), (30.0, 8.0), (94.0, 10.0), (100.0, 38.0)]) {
          pintarFigura(
            canvas,
            Path()
              ..moveTo(62, 32)
              ..quadraticBezierTo((62 + x) / 2, y - 14, x, y)
              ..quadraticBezierTo((62 + x) / 2, y + 6, 62, 32)
              ..close(),
            const Color(0xFF5FAE74),
          );
        }
      case 'faro':
        pintarFigura(canvas, poligono([(34, 100), (40, 34), (60, 34), (66, 100)]), Pinturas.blanco);
        pintarFigura(
          canvas,
          poligono([(37, 72), (39, 52), (61, 52), (63, 72)]),
          const Color(0xFFE0664F),
        );
        pintarFigura(canvas, caja(38, 18, 24, 16), Pinturas.amarillo);
        pintarFigura(canvas, poligono([(34, 18), (50, 4), (66, 18)]), const Color(0xFFE0664F));
    }
  }

  void _templo(Canvas canvas) {
    for (var x = 16.0; x <= 76; x += 20) {
      pintarFigura(canvas, caja(x, 40, 9, 44), Pinturas.blanco, 2);
    }
    pintarFigura(canvas, poligono([(6, 40), (50, 14), (94, 40)]), Pinturas.coral, 2);
    pintarFigura(canvas, caja(8, 84, 84, 8), Pinturas.blanco, 2);
  }

  void _arbol(Canvas canvas, Color copa) {
    pintarFigura(canvas, caja(43, 60, 14, 40), _madera);
    pintarFigura(canvas, ovalo(50, 38, 60, 66), copa);
  }

  void _nube(Canvas canvas) => pintarFigura(
    canvas,
    Path()
      ..moveTo(20, 70)
      ..cubicTo(-4, 70, 0, 38, 26, 44)
      ..cubicTo(30, 16, 70, 16, 72, 42)
      ..cubicTo(102, 36, 104, 70, 80, 70)
      ..close(),
    Pinturas.blanco,
  );

  void _gaviota(Canvas canvas) => canvas.drawPath(
    Path()
      ..moveTo(6, 40)
      ..quadraticBezierTo(30, 14, 50, 44)
      ..quadraticBezierTo(70, 14, 94, 40),
    trazo(7),
  );

  void _personaje(Canvas canvas, String quien) {
    switch (quien) {
      case 'aristoteles':
        pintarAristoteles(canvas);
      case 'companero':
        pintarCompanero(canvas, companero, accesorio);
      case 'pescador':
        _cuerpo(canvas, const Color(0xFF6E9BD8));
        _cara(canvas, const Color(0xFFC98A5E));
        // Sombrero de paja.
        pintarFigura(canvas, ovalo(50, 24, 76, 16), const Color(0xFFF0CF85));
        pintarFigura(
          canvas,
          Path()
            ..moveTo(30, 22)
            ..quadraticBezierTo(50, -12, 70, 22)
            ..close(),
          const Color(0xFFF0CF85),
        );
        // Caña de pescar.
        canvas
          ..drawLine(const Offset(80, 96), const Offset(94, 12), trazo(4))
          ..drawLine(const Offset(94, 12), const Offset(98, 54), trazo(1.5));
      case 'buzo':
        _cuerpo(canvas, const Color(0xFF3E5C8A));
        pintarFigura(canvas, ovalo(50, 38, 56, 58), const Color(0xFF3E5C8A));
        _cara(canvas, const Color(0xFFE0A878));
        // Visor y tubo.
        pintarFigura(canvas, caja(28, 24, 44, 24, 10), const Color(0xFFBFE3F5));
        _ojos(canvas);
        pintarFigura(canvas, caja(78, 4, 7, 48, 3), const Color(0xFFE0664F));
    }
  }

  void _cuerpo(Canvas canvas, Color ropa) => pintarFigura(
    canvas,
    Path()
      ..moveTo(14, 98)
      ..quadraticBezierTo(16, 70, 38, 66)
      ..lineTo(62, 66)
      ..quadraticBezierTo(84, 70, 86, 98)
      ..close(),
    ropa,
  );

  void _cara(Canvas canvas, Color piel) {
    pintarFigura(canvas, ovalo(50, 42, 44, 48), piel);
    _ojos(canvas);
    canvas.drawArc(const Rect.fromLTWH(42, 48, 16, 10), 0.2, 2.7, false, trazo());
  }

  void _ojos(Canvas canvas) {
    for (final x in [41.0, 59.0]) {
      canvas.drawCircle(Offset(x, 38), 3, Paint()..color = Pinturas.marino);
    }
  }

  @override
  bool shouldRepaint(_PintorDeEscena anterior) =>
      anterior.dibujo != dibujo ||
      anterior.companero != companero ||
      anterior.accesorio != accesorio ||
      anterior.barco != barco;
}
