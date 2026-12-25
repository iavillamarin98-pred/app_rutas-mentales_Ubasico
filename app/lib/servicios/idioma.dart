import 'textos.dart';

/// Los idiomas de la app. El nombre corto es el que espera el backend.
enum Idioma {
  es('Español'),
  en('English'),
  pt('Português');

  const Idioma(this.nombre);

  final String nombre;

  /// El que está en uso. Solo lo cambia Ajustes.
  static Idioma actual = es;
}

/// Traduce un texto fijo de la app. Cada {} se cambia por un dato, en orden.
///
/// En el código se escribe siempre en español: tr('¡Hola, {}!', [apodo]).
/// Las traducciones están en textos.dart. Si falta una, se ve en español.
String tr(String texto, [List<Object?> datos = const []]) {
  final traducido = switch (Idioma.actual) {
    Idioma.es => texto,
    Idioma.en => textos[texto]?.$1 ?? texto,
    Idioma.pt => textos[texto]?.$2 ?? texto,
  };
  var i = 0;
  return traducido.replaceAllMapped('{}', (_) => '${datos[i++]}');
}
