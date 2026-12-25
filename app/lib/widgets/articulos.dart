import 'package:material_ui/material_ui.dart';

import '../tema.dart';
import 'dibujo_companero.dart';
import 'trazos.dart';

/// Lo que se puede usar a la vez: uno de cada tipo.
enum TipoDeArticulo {
  accesorio('Accesorios'),
  fondo('Fondos'),
  barco('Barcos');

  const TipoDeArticulo(this.nombre);

  final String nombre;
}

/// Los artículos que la app sabe dibujar. El nombre y el precio los da el backend;
/// aquí el nombre de cada valor es el id que usa el backend.
enum Articulo {
  gafas(TipoDeArticulo.accesorio),
  broche(TipoDeArticulo.accesorio),
  bufanda(TipoDeArticulo.accesorio),
  playa(TipoDeArticulo.fondo),
  noche(TipoDeArticulo.fondo),
  templo(TipoDeArticulo.fondo),
  sol(TipoDeArticulo.barco),
  luna(TipoDeArticulo.barco),
  estrella(TipoDeArticulo.barco);

  const Articulo(this.tipo);

  final TipoDeArticulo tipo;

  /// null si la app todavía no sabe dibujarlo.
  static Articulo? deId(Object? id) => values.asNameMap()[id];

  /// El que lleva puesto. En la cuenta se guarda así: avatar = {"accesorio": "gafas"}.
  static Articulo? puesto(Map<String, dynamic> cuenta, TipoDeArticulo tipo) =>
      deId((cuenta['avatar'] as Map?)?[tipo.name]);
}

/// Dibujo del artículo para la tienda. Un accesorio se ve ya puesto.
class DibujoArticulo extends StatelessWidget {
  const DibujoArticulo(this.articulo, {super.key, required this.companero});

  final Articulo articulo;
  final Personaje companero;

  static const _tamano = 88.0;

  @override
  Widget build(BuildContext context) => switch (articulo.tipo) {
    TipoDeArticulo.accesorio => DibujoCompanero(companero, accesorio: articulo),
    TipoDeArticulo.fondo => const SizedBox.square(dimension: _tamano).conFondo(articulo),
    TipoDeArticulo.barco => ExcludeSemantics(
      child: CustomPaint(size: const Size.square(_tamano), painter: _PintorDeBarco(articulo)),
    ),
  };
}

extension ConFondo on Widget {
  /// Pone el paisaje detrás. Sin fondo, queda igual.
  Widget conFondo(Articulo? fondo) => fondo == null
      ? this
      : DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colores.tinta, width: 2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: CustomPaint(painter: _PintorDeFondo(fondo), child: this),
          ),
        );
}

/// Pinta el accesorio sobre el compañero, en la misma hoja de 100 x 100.
void pintarAccesorio(Canvas canvas, Personaje companero, Articulo accesorio) {
  // Dónde están los ojos, el cuello y el pecho de cada uno.
  final (ojos, separacion, lente, cuello, ancho, pecho) = switch (companero) {
    Companero.rutin => (33.0, 11.0, 9.0, 53.0, 56.0, 72.0),
    Companero.sofia => (40.0, 15.0, 14.0, 63.0, 72.0, 78.0),
    Companero.pitagoras => (36.0, 14.0, 10.0, 62.0, 48.0, 80.0),
    _ => (41.0, 10.0, 8.5, 66.0, 34.0, 79.0),
  };
  switch (accesorio) {
    case Articulo.gafas:
      final marco = trazo(4)..color = Pinturas.azul;
      for (final lado in [-1, 1]) {
        final centro = Offset(50 + separacion * lado, ojos);
        canvas
          ..drawCircle(centro, lente, Paint()..color = Pinturas.azul.withValues(alpha: 0.18))
          ..drawCircle(centro, lente, marco);
      }
      final borde = separacion - lente;
      if (borde > 0) {
        canvas.drawLine(Offset(50 - borde, ojos), Offset(50 + borde, ojos), marco);
      }
    case Articulo.bufanda:
      const rojo = Color(0xFFE0664F);
      pintarFigura(
        canvas,
        Path()..addRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(60, cuello, 11, 24), const Radius.circular(3)),
        ),
        rojo,
        2.5,
      );
      pintarFigura(
        canvas,
        Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(50, cuello), width: ancho, height: 11),
            const Radius.circular(5),
          ),
        ),
        rojo,
        2.5,
      );
    case Articulo.broche:
      pintarFigura(canvas, estrella(Offset(50, pecho), 11), Pinturas.amarillo, 2.5);
    default:
  }
}

/// Un barco pequeño en una hoja de 100 x 100. null = el barco con el que empiezan todos.
void pintarBarco(Canvas canvas, Articulo? barco) {
  final vela = switch (barco) {
    Articulo.sol => const Color(0xFFF6C8B8),
    Articulo.luna => const Color(0xFFA48BD8),
    Articulo.estrella => const Color(0xFF9CC7EE),
    _ => Pinturas.blanco,
  };
  canvas.drawLine(const Offset(48, 10), const Offset(48, 66), trazo(5));
  pintarFigura(
    canvas,
    Path()
      ..moveTo(52, 12)
      ..quadraticBezierTo(98, 32, 90, 60)
      ..lineTo(52, 60)
      ..close(),
    vela,
    4,
  );
  pintarFigura(
    canvas,
    Path()
      ..moveTo(42, 22)
      ..lineTo(42, 60)
      ..lineTo(14, 60)
      ..close(),
    Pinturas.blanco,
    4,
  );
  pintarFigura(
    canvas,
    Path()
      ..moveTo(8, 67)
      ..lineTo(94, 67)
      ..quadraticBezierTo(84, 92, 68, 92)
      ..lineTo(32, 92)
      ..quadraticBezierTo(14, 90, 8, 67)
      ..close(),
    const Color(0xFFC97B4A),
    4,
  );
  const dibujo = Offset(69, 44);
  switch (barco) {
    case Articulo.sol:
      pintarFigura(
        canvas,
        Path()..addOval(Rect.fromCircle(center: dibujo, radius: 9)),
        Pinturas.amarillo,
      );
    case Articulo.luna:
      pintarFigura(
        canvas,
        Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: dibujo, radius: 11)),
          Path()..addOval(Rect.fromCircle(center: dibujo + const Offset(6, -3), radius: 9)),
        ),
        Pinturas.amarillo,
      );
    case Articulo.estrella:
      pintarFigura(canvas, estrella(dibujo, 12), Pinturas.amarillo);
    default:
  }
}

class _PintorDeBarco extends CustomPainter {
  const _PintorDeBarco(this.barco);

  final Articulo barco;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    pintarBarco(canvas, barco);
  }

  @override
  bool shouldRepaint(_PintorDeBarco anterior) => anterior.barco != barco;
}

class _PintorDeFondo extends CustomPainter {
  const _PintorDeFondo(this.fondo);

  final Articulo fondo;

  @override
  void paint(Canvas canvas, Size size) {
    final ancho = size.width;
    final alto = size.height;
    // Medidas según la altura: el sol o el templo no se estiran en una tarjeta ancha.
    final u = alto / 100;
    void franja(double desde, Color color) =>
        canvas.drawRect(Rect.fromLTRB(0, desde * u, ancho, alto), Paint()..color = color);

    switch (fondo) {
      case Articulo.playa:
        franja(0, const Color(0xFFCDE8F7));
        franja(45, const Color(0xFF6FB3DD));
        franja(72, const Color(0xFFF6E2B3));
        pintarFigura(
          canvas,
          Path()..addOval(Rect.fromCircle(center: Offset(ancho - 20 * u, 20 * u), radius: 11 * u)),
          Pinturas.amarillo,
          2,
        );
      case Articulo.noche:
        franja(0, const Color(0xFF7F76BD));
        franja(75, const Color(0xFF5B8C74));
        for (final (x, y) in [(0.08, 18.0), (0.24, 40.0), (0.72, 14.0), (0.9, 46.0)]) {
          canvas.drawPath(
            estrella(Offset(ancho * x, y * u), 6 * u),
            Paint()..color = Pinturas.amarillo,
          );
        }
      case Articulo.templo:
        franja(0, const Color(0xFFF9E3C8));
        franja(78, const Color(0xFFBFDCC3));
        final x = ancho - 46 * u;
        for (var i = 0; i < 4; i++) {
          pintarFigura(
            canvas,
            Path()..addRect(Rect.fromLTWH(x + (4 + i * 10) * u, 38 * u, 5 * u, 38 * u)),
            Pinturas.blanco,
            2,
          );
        }
        pintarFigura(
          canvas,
          Path()..addPolygon([
            Offset(x, 38 * u),
            Offset(x + 21.5 * u, 20 * u),
            Offset(x + 43 * u, 38 * u),
          ], true),
          Pinturas.coral,
          2,
        );
        pintarFigura(
          canvas,
          Path()..addRect(Rect.fromLTWH(x, 76 * u, 43 * u, 5 * u)),
          Pinturas.blanco,
          2,
        );
      default:
    }
  }

  @override
  bool shouldRepaint(_PintorDeFondo anterior) => anterior.fondo != fondo;
}
