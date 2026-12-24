import 'package:material_ui/material_ui.dart';

/// Colores del diseño de Figma.
abstract final class Colores {
  static const crema = Color(0xFFF7F3EA);
  static const tarjeta = Color(0xFFFFFBF3);
  static const marino = Color(0xFF1E2A4A);
  static const azul = Color(0xFF2F5BD3);
  static const amarillo = Color(0xFFF5D36B);
  static const verde = Color(0xFF7BC88F);
  static const lila = Color(0xFFE8DDF8);
  // Para avisos de "inténtalo otra vez". No usamos rojo: un error no es un castigo.
  static const coral = Color(0xFFFBD9CC);
}

/// Letra de toda la app. Los archivos están en assets/fuentes.
const _letra = 'Lexend';

const _borde = BorderRadius.all(Radius.circular(16));

OutlineInputBorder _bordeDeCampo(Color color, double ancho) => OutlineInputBorder(
  borderRadius: _borde,
  borderSide: BorderSide(color: color, width: ancho),
);

/// Aspecto común de toda la app: letra grande, contraste alto y botones altos.
ThemeData crearTema() {
  final colores = ColorScheme.fromSeed(seedColor: Colores.azul).copyWith(
    primary: Colores.azul,
    onPrimary: Colors.white,
    surface: Colores.crema,
    onSurface: Colores.marino,
    // Texto de ayuda bajo un campo con un dato por corregir.
    error: const Color(0xFF9A3B16),
  );
  return ThemeData(
    fontFamily: _letra,
    colorScheme: colores,
    scaffoldBackgroundColor: Colores.crema,
    appBarTheme: const AppBarTheme(backgroundColor: Colores.crema, foregroundColor: Colores.marino),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.2),
      titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      bodyLarge: TextStyle(fontSize: 18, height: 1.45),
      bodyMedium: TextStyle(fontSize: 18, height: 1.45),
      labelLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
    ).apply(bodyColor: Colores.marino, displayColor: Colores.marino),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colores.tarjeta,
      contentPadding: const EdgeInsets.all(18),
      helperMaxLines: 3,
      errorMaxLines: 3,
      helperStyle: const TextStyle(fontFamily: _letra, fontSize: 16, color: Colores.marino),
      errorStyle: const TextStyle(fontFamily: _letra, fontSize: 16, color: Color(0xFF9A3B16)),
      enabledBorder: _bordeDeCampo(Colores.marino, 2),
      focusedBorder: _bordeDeCampo(Colores.azul, 3),
      errorBorder: _bordeDeCampo(const Color(0xFF9A3B16), 2),
      focusedErrorBorder: _bordeDeCampo(const Color(0xFF9A3B16), 3),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colores.tarjeta,
      indicatorColor: const Color(0xFFD5E0FA),
      height: 76,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (estados) => TextStyle(
          fontFamily: _letra,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: estados.contains(WidgetState.selected) ? Colores.azul : Colores.marino,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (estados) => IconThemeData(
          size: 28,
          color: estados.contains(WidgetState.selected) ? Colores.azul : Colores.marino,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        side: const BorderSide(color: Colores.marino, width: 2),
        shape: const RoundedRectangleBorder(borderRadius: _borde),
        textStyle: const TextStyle(fontFamily: _letra, fontSize: 20, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        foregroundColor: Colores.marino,
        side: const BorderSide(color: Colores.marino, width: 2),
        shape: const RoundedRectangleBorder(borderRadius: _borde),
        textStyle: const TextStyle(fontFamily: _letra, fontSize: 20, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 52),
        textStyle: const TextStyle(fontFamily: _letra, fontSize: 18, fontWeight: FontWeight.w700),
      ),
    ),
  );
}
