import 'dart:ui' show Color;

/// Una isla del mapa. El tema, los nombres y el avance vienen del backend; el color, de la app.
class Isla {
  Isla(Map<String, dynamic> fila, this.color)
    : tema = fila['tema'],
      nombre = fila['nombre'],
      lugar = fila['lugar'],
      simbolo = fila['simbolo'],
      abierta = fila['abierta'],
      resueltos = fila['resueltos'],
      alPrimerIntento = fila['al_primer_intento'],
      juegos = {...?(fila['juegos'] as List?)?.cast<String>()};

  /// Ejercicios resueltos para ganar la medalla.
  static const paraMedalla = 5;

  /// Nombre que usa el backend.
  final String tema;
  final String nombre;
  final String lugar;
  final String simbolo;
  final Color color;

  /// false = todavía no tiene ejercicios.
  final bool abierta;
  final int resueltos;
  final int alPrimerIntento;

  /// Los juegos que el backend ofrece con este tema: "memoria".
  final Set<String> juegos;

  bool get tieneMedalla => resueltos >= paraMedalla;
}

/// Las islas del grado del estudiante, en el orden del mapa. Cada grado tiene las suyas.
class Avance {
  Avance(List<dynamic> filas)
    : islas = [for (final (i, fila) in filas.indexed) Isla(fila, _colores[i % _colores.length])];

  static const _colores = [
    Color(0xFFBFDCC3),
    Color(0xFFD9CCF3),
    Color(0xFFF7DE9A),
    Color(0xFFF6C8B8),
    Color(0xFFBBD8F0),
  ];

  final List<Isla> islas;

  Iterable<Isla> get abiertas => islas.where((isla) => isla.abierta);

  int get visitadas => islas.where((isla) => isla.resueltos > 0).length;

  /// Dónde conviene seguir: la primera isla sin medalla. Con todas, la menos practicada.
  /// null si todavía no hay islas abiertas.
  Isla? get siguiente {
    if (abiertas.isEmpty) return null;
    return abiertas.firstWhere(
      (isla) => !isla.tieneMedalla,
      orElse: () => abiertas.reduce((a, b) => b.resueltos < a.resueltos ? b : a),
    );
  }
}
