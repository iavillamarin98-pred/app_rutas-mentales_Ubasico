import 'package:material_ui/material_ui.dart';

import 'servicios/ajustes.dart';

/// Colores fijos de los dibujos: Aristóteles se ve igual en cualquier tema.
abstract final class Pinturas {
  static const marino = Color(0xFF1E2A4A);
  static const blanco = Color(0xFFFFFBF3);
  static const azul = Color(0xFF2F5BD3);
  static const rosa = Color(0xFFA6307C);
  static const amarillo = Color(0xFFF5D36B);
  static const verde = Color(0xFF7BC88F);
  static const lila = Color(0xFFE8DDF8);
  static const coral = Color(0xFFFBD9CC);
}

/// Colores de las pantallas. Cambian con el tema, el contraste y el modo daltónico.
abstract final class Colores {
  static Paleta _en = Paleta.claro;

  static Color get fondo => _en.fondo;
  static Color get tarjeta => _en.tarjeta;

  /// Letras, bordes e íconos.
  static Color get tinta => _en.tinta;

  /// Lo que se puede tocar o está elegido, y la variable x.
  static Color get azul => _en.azul;
  static Color get sobreAzul => _en.sobreAzul;

  /// La variable y. También se distingue del azul con los modos daltónicos.
  static Color get rosa => _en.rosa;
  static Color get amarillo => _en.amarillo;

  /// Respuesta correcta.
  static Color get acierto => _en.acierto;

  /// "Inténtalo otra vez". No usamos rojo: un error no es un castigo.
  static Color get aviso => _en.aviso;
  static Color get lila => _en.lila;

  /// Lo que todavía no se puede usar.
  static Color get apagado => _en.apagado;

  /// Texto de ayuda bajo un campo con un dato por corregir.
  static Color get corregir => _en.corregir;

  /// De noche es menos brillante, pero la ruta de puntos se sigue viendo.
  static Color get mar => _en.oscuro ? const Color(0xFF6C93BA) : const Color(0xFFA9D3EE);

  /// El color de una isla, listo para escribir encima.
  static Color deIsla(Color color) => _en.oscuro ? Color.lerp(color, _en.fondo, 0.72)! : color;
}

class Paleta {
  const Paleta({
    this.oscuro = false,
    required this.fondo,
    required this.tarjeta,
    required this.tinta,
    required this.azul,
    required this.rosa,
    required this.sobreAzul,
    required this.amarillo,
    required this.acierto,
    required this.aviso,
    required this.lila,
    required this.apagado,
    required this.corregir,
  });

  /// Los colores del diseño de Figma.
  static const claro = Paleta(
    fondo: Color(0xFFF7F3EA),
    tarjeta: Pinturas.blanco,
    tinta: Pinturas.marino,
    azul: Pinturas.azul,
    rosa: Pinturas.rosa,
    sobreAzul: Colors.white,
    amarillo: Pinturas.amarillo,
    acierto: Pinturas.verde,
    aviso: Pinturas.coral,
    lila: Pinturas.lila,
    apagado: Color(0xFFEDE8DC),
    corregir: Color(0xFF9A3B16),
  );

  static const noche = Paleta(
    oscuro: true,
    fondo: Color(0xFF121A2E),
    tarjeta: Color(0xFF1E2942),
    tinta: Color(0xFFF3EEE2),
    azul: Color(0xFF9DBBFF),
    rosa: Color(0xFFFFA6D6),
    sobreAzul: Color(0xFF121A2E),
    amarillo: Color(0xFF5C4A14),
    acierto: Color(0xFF1F5A3A),
    aviso: Color(0xFF6A3B2E),
    lila: Color(0xFF3C3363),
    apagado: Color(0xFF2A3040),
    corregir: Color(0xFFFFB59A),
  );

  factory Paleta.de({
    required bool oscuro,
    bool contraste = false,
    Daltonismo daltonismo = Daltonismo.ninguno,
  }) {
    final base = oscuro ? noche : claro;
    // Acierto y aviso son la pareja que más se confunde: cada modo usa otra.
    final (acierto, aviso) = switch ((daltonismo, oscuro)) {
      (Daltonismo.ninguno, _) => (base.acierto, base.aviso),
      (Daltonismo.rojoVerde, false) => (const Color(0xFF8FC1F0), const Color(0xFFFBE3A6)),
      (Daltonismo.rojoVerde, true) => (const Color(0xFF1D4F86), const Color(0xFF66500F)),
      (Daltonismo.azulAmarillo, false) => (const Color(0xFF6CCBC4), const Color(0xFFF9C6C6)),
      (Daltonismo.azulAmarillo, true) => (const Color(0xFF12575A), const Color(0xFF75303C)),
    };
    return Paleta(
      oscuro: oscuro,
      fondo: !contraste ? base.fondo : (oscuro ? Colors.black : Colors.white),
      tarjeta: !contraste ? base.tarjeta : (oscuro ? Colors.black : Colors.white),
      tinta: !contraste ? base.tinta : (oscuro ? Colors.white : Colors.black),
      azul: !contraste ? base.azul : (oscuro ? const Color(0xFFBFD3FF) : const Color(0xFF123A9E)),
      rosa: !contraste ? base.rosa : (oscuro ? const Color(0xFFFFC4E4) : const Color(0xFF7D1A59)),
      sobreAzul: !contraste ? base.sobreAzul : (oscuro ? Colors.black : Colors.white),
      amarillo: base.amarillo,
      acierto: acierto,
      aviso: aviso,
      lila: base.lila,
      apagado: base.apagado,
      corregir: !contraste
          ? base.corregir
          : (oscuro ? const Color(0xFFFFCDB8) : const Color(0xFF7A2606)),
    );
  }

  final bool oscuro;
  final Color fondo;
  final Color tarjeta;
  final Color tinta;
  final Color azul;
  final Color rosa;
  final Color sobreAzul;
  final Color amarillo;
  final Color acierto;
  final Color aviso;
  final Color lila;
  final Color apagado;
  final Color corregir;
}

const _borde = BorderRadius.all(Radius.circular(16));

/// Botón con relieve: la sombra plana del diseño, igual que la de las tarjetas.
class _ConRelieve extends RoundedRectangleBorder {
  const _ConRelieve(this.sombra, {super.side}) : super(borderRadius: _borde);

  final Color sombra;

  @override
  _ConRelieve copyWith({BorderSide? side, BorderRadiusGeometry? borderRadius}) =>
      _ConRelieve(sombra, side: side ?? this.side);

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => this;

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final boton = getOuterPath(rect, textDirection: textDirection);
    // Solo lo que sobresale por abajo, para no tapar el botón.
    canvas.drawPath(
      Path.combine(PathOperation.difference, boton.shift(const Offset(0, 4)), boton),
      Paint()..color = sombra,
    );
    super.paint(canvas, rect, textDirection: textDirection);
  }

  @override
  bool operator ==(Object other) =>
      other is _ConRelieve && other.sombra == sombra && other.side == side;

  @override
  int get hashCode => Object.hash(sombra, side);
}

/// Un botón apagado se ve plano: así se nota que todavía no se puede tocar.
WidgetStateProperty<OutlinedBorder> _formaDeBoton() => WidgetStateProperty.resolveWith(
  (estados) => estados.contains(WidgetState.disabled)
      ? const RoundedRectangleBorder(borderRadius: _borde)
      : _ConRelieve(Colores.tinta),
);

OutlineInputBorder _bordeDeCampo(Color color, double ancho) => OutlineInputBorder(
  borderRadius: _borde,
  borderSide: BorderSide(color: color, width: ancho),
);

/// Aspecto común de toda la app: letra grande, contraste alto y botones altos.
///
/// También cambia los Colores que usan las pantallas.
ThemeData crearTema([Ajustes? elegidos, bool celularOscuro = false]) {
  final ajustes = elegidos ?? Ajustes();
  final oscuro = switch (ajustes.tema) {
    Tema.claro => false,
    Tema.oscuro => true,
    Tema.celular => celularOscuro,
  };
  Colores._en = Paleta.de(
    oscuro: oscuro,
    contraste: ajustes.contraste,
    daltonismo: ajustes.daltonismo,
  );
  // Lexend está en assets/fuentes. null = la letra del celular.
  final letra = ajustes.letra == Letra.lexend || ajustes.dislexia ? 'Lexend' : null;
  // Modo dislexia: más aire entre letras, palabras y líneas.
  final entreLetras = ajustes.dislexia ? 0.8 : null;
  final entrePalabras = ajustes.dislexia ? 3.0 : null;
  final entreLineas = ajustes.dislexia ? 1.75 : 1.45;

  TextStyle estilo(double tamano, [FontWeight peso = FontWeight.w400, double? alto]) => TextStyle(
    fontFamily: letra,
    fontSize: tamano,
    fontWeight: peso,
    height: alto,
    letterSpacing: entreLetras,
    wordSpacing: entrePalabras,
    color: Colores.tinta,
  );
  final deBoton = estilo(20, FontWeight.w700).copyWith(color: null);

  final colores =
      ColorScheme.fromSeed(
        seedColor: Pinturas.azul,
        brightness: oscuro ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: Colores.azul,
        onPrimary: Colores.sobreAzul,
        surface: Colores.fondo,
        onSurface: Colores.tinta,
        error: Colores.corregir,
      );
  Color deParte(Set<WidgetState> estados) =>
      estados.contains(WidgetState.selected) ? Colores.azul : Colores.tinta;

  return ThemeData(
    fontFamily: letra,
    colorScheme: colores,
    scaffoldBackgroundColor: Colores.fondo,
    pageTransitionsTheme: ajustes.menosMovimiento
        ? PageTransitionsTheme(
            builders: {for (final p in TargetPlatform.values) p: const _SinMovimiento()},
          )
        : null,
    appBarTheme: AppBarTheme(backgroundColor: Colores.fondo, foregroundColor: Colores.tinta),
    dialogTheme: DialogThemeData(backgroundColor: Colores.tarjeta),
    iconTheme: IconThemeData(color: Colores.tinta),
    textTheme: TextTheme(
      headlineMedium: estilo(30, FontWeight.w800, 1.2),
      titleLarge: estilo(22, FontWeight.w700),
      bodyLarge: estilo(18, FontWeight.w400, entreLineas),
      bodyMedium: estilo(18, FontWeight.w400, entreLineas),
      labelLarge: estilo(18, FontWeight.w700),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colores.tarjeta,
      contentPadding: const EdgeInsets.all(18),
      helperMaxLines: 3,
      errorMaxLines: 3,
      helperStyle: estilo(16),
      errorStyle: estilo(16).copyWith(color: Colores.corregir),
      enabledBorder: _bordeDeCampo(Colores.tinta, 2),
      focusedBorder: _bordeDeCampo(Colores.azul, 3),
      errorBorder: _bordeDeCampo(Colores.corregir, 2),
      focusedErrorBorder: _bordeDeCampo(Colores.corregir, 3),
    ),
    // Apagado también se ve: borde y punto del color de las letras.
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (estados) => estados.contains(WidgetState.selected) ? Colores.sobreAzul : Colores.tinta,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (estados) => estados.contains(WidgetState.selected) ? Colores.azul : Colores.fondo,
      ),
      trackOutlineColor: WidgetStatePropertyAll(Colores.tinta),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colores.tarjeta,
      indicatorColor: Color.lerp(Colores.tarjeta, Colores.azul, 0.2),
      height: 76,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (estados) => estilo(15, FontWeight.w700).copyWith(color: deParte(estados)),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (estados) => IconThemeData(size: 28, color: deParte(estados)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        side: BorderSide(color: Colores.tinta, width: 2),
        textStyle: deBoton,
      ).copyWith(shape: _formaDeBoton()),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        foregroundColor: Colores.tinta,
        side: BorderSide(color: Colores.tinta, width: 2),
        backgroundColor: Colores.tarjeta,
        textStyle: deBoton,
      ).copyWith(shape: _formaDeBoton()),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 52),
        textStyle: deBoton.copyWith(fontSize: 18),
      ),
    ),
  );
}

/// Cambia de pantalla sin deslizar ni desvanecer.
class _SinMovimiento extends PageTransitionsBuilder {
  const _SinMovimiento();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
