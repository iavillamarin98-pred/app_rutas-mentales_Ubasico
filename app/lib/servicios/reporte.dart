import 'idioma.dart';

/// Lo que hizo un estudiante EN UN CURSO: en total, en un tema o en un tipo de ejercicio.
class Totales {
  Totales(Map<String, dynamic> fila)
    : resueltos = fila['resueltos'],
      alPrimerIntento = fila['al_primer_intento'],
      intentos = fila['intentos'],
      errores = fila['errores'],
      pistas = fila['pistas_usadas'],
      segundos = fila['segundos'];

  /// La suma de varios, por ejemplo de todos los temas.
  Totales.suma(Iterable<Totales> partes)
    : resueltos = partes.fold(0, (n, t) => n + t.resueltos),
      alPrimerIntento = partes.fold(0, (n, t) => n + t.alPrimerIntento),
      intentos = partes.fold(0, (n, t) => n + t.intentos),
      errores = partes.fold(0, (n, t) => n + t.errores),
      pistas = partes.fold(0, (n, t) => n + t.pistas),
      segundos = partes.fold(0, (n, t) => n + t.segundos);

  final int resueltos;
  final int alPrimerIntento;
  final int intentos;
  final int errores;
  final int pistas;

  /// 0 si practica en modo sin tiempo.
  final int segundos;

  bool get sinPractica => intentos == 0;

  /// PROVISIONAL: con 5 intentos o más, falló más de la mitad.
  bool get necesitaApoyo => intentos >= 5 && errores * 2 > intentos;

  /// De lo resuelto, qué parte salió bien a la primera: de 0 a 1.
  double get parteAlPrimero => resueltos == 0 ? 0 : alPrimerIntento / resueltos;

  String get tiempo => switch (segundos) {
    0 => tr('Sin medir'),
    < 60 => tr('{} s', [segundos]),
    < 3600 => tr('{} min', [segundos ~/ 60]),
    _ => tr('{} h {} min', [segundos ~/ 3600, segundos % 3600 ~/ 60]),
  };
}

/// "suma" -> "Suma". Los nombres de los tipos llegan en minúscula.
String conMayuscula(String texto) =>
    texto.isEmpty ? texto : texto[0].toUpperCase() + texto.substring(1);
