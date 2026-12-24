import '../widgets/islas.dart';

/// Lo que el estudiante lleva resuelto en cada isla, según el backend.
class Avance {
  Avance(List<dynamic> filas) : _porTema = {for (final fila in filas) fila['tema'] as String: fila};

  /// Ejercicios resueltos para ganar la medalla de una isla.
  static const paraMedalla = 5;

  final Map<String, dynamic> _porTema;

  int resueltos(Isla isla) => _porTema[isla.tema]?['resueltos'] as int? ?? 0;

  int alPrimerIntento(Isla isla) => _porTema[isla.tema]?['al_primer_intento'] as int? ?? 0;

  bool tieneMedalla(Isla isla) => resueltos(isla) >= paraMedalla;

  int get visitadas => Isla.values.where((isla) => resueltos(isla) > 0).length;

  /// Dónde conviene seguir: la primera isla sin medalla. Con todas, la menos practicada.
  Isla get siguiente => Isla.values.firstWhere(
    (isla) => !tieneMedalla(isla),
    orElse: () => Isla.values.reduce((a, b) => resueltos(b) < resueltos(a) ? b : a),
  );
}
