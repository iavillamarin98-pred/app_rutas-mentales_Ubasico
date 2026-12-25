import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../tema.dart';
import 'dibujo_companero.dart';
import 'trazos.dart';

/// Tonos de piel, del más claro al más oscuro.
enum Piel {
  tono1(Color(0xFFF9DCC4)),
  tono2(Color(0xFFF0C29E)),
  tono3(Color(0xFFD9A074)),
  tono4(Color(0xFFB97B4F)),
  tono5(Color(0xFF8A5636)),
  tono6(Color(0xFF5F3D2B));

  const Piel(this.color);

  final Color color;
}

enum Peinado {
  corto('Corto'),
  rizado('Rizado'),
  largo('Largo'),
  coletas('Coletas'),
  mono('Moño'),
  rapado('Rapado'),
  panuelo('Pañuelo');

  const Peinado(this.nombre);

  final String nombre;
}

enum ColorDeCabello {
  negro('Negro', Color(0xFF3A3340)),
  castano('Castaño', Color(0xFF7A4B2E)),
  rubio('Rubio', Color(0xFFE8BF62)),
  rojizo('Rojizo', Color(0xFFC8643C)),
  gris('Gris', Color(0xFFBDBAC4)),
  morado('Morado', Color(0xFFA48BD8));

  const ColorDeCabello(this.nombre, this.color);

  final String nombre;
  final Color color;
}

enum Ropa {
  azul('Azul', Color(0xFF6E9BD8)),
  verde('Verde', Pinturas.verde),
  amarillo('Amarillo', Pinturas.amarillo),
  rojo('Rojo', Color(0xFFE0664F)),
  morado('Morado', Color(0xFFA48BD8)),
  blanco('Blanco', Pinturas.blanco);

  const Ropa(this.nombre, this.color);

  final String nombre;
  final Color color;
}

/// El personaje que arma cada estudiante. Lo que lleva de la tienda va aparte.
class AvatarPropio implements Personaje {
  const AvatarPropio({
    this.piel = Piel.tono3,
    this.peinado = Peinado.corto,
    this.cabello = ColorDeCabello.castano,
    this.ropa = Ropa.azul,
  });

  AvatarPropio.alAzar()
    : this(
        piel: _uno(Piel.values),
        peinado: _uno(Peinado.values),
        cabello: _uno(ColorDeCabello.values),
        ropa: _uno(Ropa.values),
      );

  static T _uno<T>(List<T> opciones) => opciones[Random().nextInt(opciones.length)];

  /// El que creó, aunque ahora viaje con otro compañero. null = no ha creado ninguno.
  static AvatarPropio? guardado(Map<String, dynamic> cuenta) {
    final partes = cuenta['avatar'] as Map? ?? const {};
    if (partes['piel'] == null) return null;
    // Una parte que esta versión de la app no conoce queda como la de siempre.
    const base = AvatarPropio();
    return AvatarPropio(
      piel: Piel.values.asNameMap()[partes['piel']] ?? base.piel,
      peinado: Peinado.values.asNameMap()[partes['peinado']] ?? base.peinado,
      cabello: ColorDeCabello.values.asNameMap()[partes['cabello']] ?? base.cabello,
      ropa: Ropa.values.asNameMap()[partes['ropa']] ?? base.ropa,
    );
  }

  final Piel piel;
  final Peinado peinado;
  final ColorDeCabello cabello;
  final Ropa ropa;

  /// Como se guarda en el backend, junto a los artículos de la tienda.
  Map<String, String> get partes => {
    'piel': piel.name,
    'peinado': peinado.name,
    'cabello': cabello.name,
    'ropa': ropa.name,
  };

  AvatarPropio con({Piel? piel, Peinado? peinado, ColorDeCabello? cabello, Ropa? ropa}) =>
      AvatarPropio(
        piel: piel ?? this.piel,
        peinado: peinado ?? this.peinado,
        cabello: cabello ?? this.cabello,
        ropa: ropa ?? this.ropa,
      );

  // Dos avatares con las mismas partes son iguales: así no se vuelve a pintar sin necesidad.
  @override
  bool operator ==(Object other) =>
      other is AvatarPropio &&
      other.piel == piel &&
      other.peinado == peinado &&
      other.cabello == cabello &&
      other.ropa == ropa;

  @override
  int get hashCode => Object.hash(piel, peinado, cabello, ropa);
}

/// Pinta el avatar en una hoja de 100 x 100: primero lo de atrás y al final lo de adelante.
void pintarAvatar(Canvas canvas, AvatarPropio avatar) {
  final cabello = avatar.cabello.color;
  final piel = avatar.piel.color;

  switch (avatar.peinado) {
    case Peinado.largo:
      pintarFigura(canvas, caja(20, 12, 60, 64, 26), cabello);
    case Peinado.coletas:
      pintarFigura(canvas, ovalo(17, 50, 18, 34), cabello);
      pintarFigura(canvas, ovalo(83, 50, 18, 34), cabello);
    case Peinado.mono:
      pintarFigura(canvas, ovalo(50, 10, 22, 17), cabello);
    default:
  }

  // Piernas, brazos, cuerpo y cuello.
  pintarFigura(canvas, caja(37, 86, 11, 11, 3), Pinturas.azul);
  pintarFigura(canvas, caja(52, 86, 11, 11, 3), Pinturas.azul);
  pintarFigura(canvas, ovalo(25, 82, 10, 10), piel);
  pintarFigura(canvas, ovalo(75, 82, 10, 10), piel);
  pintarFigura(
    canvas,
    Path()
      ..moveTo(42, 64)
      ..quadraticBezierTo(24, 64, 20, 80)
      ..lineTo(32, 82)
      ..lineTo(33, 90)
      ..lineTo(67, 90)
      ..lineTo(68, 82)
      ..lineTo(80, 80)
      ..quadraticBezierTo(76, 64, 58, 64)
      ..close(),
    avatar.ropa.color,
  );
  pintarFigura(canvas, caja(43, 57, 14, 12, 5), piel);

  // Cabeza.
  pintarFigura(canvas, ovalo(26, 42, 9, 11), piel);
  pintarFigura(canvas, ovalo(74, 42, 9, 11), piel);
  pintarFigura(canvas, ovalo(50, 39, 48, 46), piel);
  // Con blanco alrededor, los ojos y la boca se ven en todos los tonos.
  for (final x in [41.0, 59.0]) {
    canvas
      ..drawOval(
        Rect.fromCenter(center: Offset(x, 41), width: 10, height: 11),
        Paint()..color = Pinturas.blanco,
      )
      ..drawCircle(Offset(x, 41.5), 3.2, Paint()..color = Pinturas.marino);
  }
  pintarFigura(
    canvas,
    Path()
      ..moveTo(43, 51)
      ..quadraticBezierTo(50, 60, 57, 51)
      ..close(),
    Pinturas.blanco,
    2,
  );

  switch (avatar.peinado) {
    case Peinado.rapado:
      pintarFigura(canvas, _gorro(31, 24), cabello);
    case Peinado.rizado:
      var rizos = _gorro(38, 28);
      for (var i = 0; i <= 6; i++) {
        final centro = const Offset(50, 36) + Offset.fromDirection(pi + i * pi / 6, 24);
        rizos = Path.combine(PathOperation.union, rizos, ovalo(centro.dx, centro.dy, 18, 18));
      }
      pintarFigura(canvas, rizos, cabello);
    case Peinado.panuelo:
      pintarFigura(
        canvas,
        Path.combine(PathOperation.difference, ovalo(50, 42, 64, 68), ovalo(50, 42, 40, 42)),
        cabello,
      );
    case Peinado.corto:
      // Con el flequillo de lado.
      pintarFigura(
        canvas,
        Path()
          ..moveTo(25, 42)
          ..quadraticBezierTo(20, 10, 52, 10)
          ..quadraticBezierTo(80, 11, 75, 42)
          ..quadraticBezierTo(70, 36, 69, 27)
          ..quadraticBezierTo(50, 32, 38, 23)
          ..quadraticBezierTo(33, 34, 25, 42)
          ..close(),
        cabello,
      );
    default:
      pintarFigura(canvas, _gorro(40, 22), cabello);
  }
}

/// Cabello pegado a la cabeza. lados: hasta dónde baja; frente: dónde empieza la cara.
Path _gorro(double lados, double frente) => Path()
  ..moveTo(26, lados)
  ..quadraticBezierTo(24, 13, 50, 13)
  ..quadraticBezierTo(76, 13, 74, lados)
  ..quadraticBezierTo(68, frente, 50, frente)
  ..quadraticBezierTo(32, frente, 26, lados)
  ..close();
