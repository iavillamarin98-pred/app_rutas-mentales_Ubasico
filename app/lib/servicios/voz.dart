import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'idioma.dart';

/// Lee textos en voz alta con la voz que ya trae el celular.
/// La parte de Android está en android/app/src/main/kotlin/…/MainActivity.kt.
abstract final class Voz {
  static const _canal = MethodChannel('aristoteles/voz');

  /// Quién está leyendo ahora. null = nadie.
  static final leyendo = ValueNotifier<Object?>(null);

  /// idioma: el del texto. null = el de la app.
  /// Devuelve false si el celular no tiene voz para ese idioma.
  static Future<bool> leer(
    String texto, {
    required Object quien,
    double velocidad = 1,
    Idioma? idioma,
  }) async {
    _canal.setMethodCallHandler((aviso) async {
      if (aviso.method == 'termino') leyendo.value = null;
    });
    leyendo.value = quien;
    var pudo = false;
    try {
      pudo =
          await _canal.invokeMethod<bool>('leer', {
            'texto': paraLeer(texto),
            'idioma': switch (idioma ?? Idioma.actual) {
              Idioma.es => 'es-US',
              Idioma.en => 'en-US',
              Idioma.pt => 'pt-BR',
            },
            'velocidad': velocidad,
          }) ??
          false;
    } on MissingPluginException {
      // En la web o en las pruebas no hay voz.
    } on PlatformException {
      // El celular no pudo: se avisa igual que si no tuviera voz.
    }
    if (!pudo && leyendo.value == quien) leyendo.value = null;
    return pudo;
  }

  static Future<void> callar() async {
    leyendo.value = null;
    try {
      await _canal.invokeMethod<void>('callar');
    } on MissingPluginException {
      // No hay nada que callar.
    }
  }

  static final _exponente = RegExp(r'\^(?:([\da-z])|\{([^}]*)\})');
  static final _logaritmo = RegExp(r'\\log_\{?(\d+)\}?\(([^)]*)\)');
  static final _matriz = RegExp(r'\\begin\{pmatrix\}(.*?)\\end\{pmatrix\}', dotAll: true);

  /// Cambia los signos por palabras: "-3x + 5" -> "menos 3 x más 5".
  static String paraLeer(String texto) => texto
      .replaceAll(r'$', '')
      .replaceAllMapped(
        _matriz,
        (m) => tr('matriz con filas: {}', [m[1]!.replaceAll(r'\\', ';').replaceAll('&', ',')]),
      )
      .replaceAllMapped(_logaritmo, (l) => tr('logaritmo en base {} de {}', [l[1], l[2]]))
      .replaceAll(RegExp(r'\\ge|>=|≥'), ' ${tr('mayor o igual que')} ')
      .replaceAll(RegExp(r'\\le|<=|≤'), ' ${tr('menor o igual que')} ')
      .replaceAll('>', ' ${tr('mayor que')} ')
      .replaceAll('<', ' ${tr('menor que')} ')
      // f(x) se lee "f de x".
      .replaceAllMapped(
        RegExp(r'(?<!\p{L})f\(([^)]*)\)', unicode: true),
        (f) => tr('f de {}', [f[1]]),
      )
      .replaceAllMapped(
        _exponente,
        (e) => switch (e[1] ?? e[2]) {
          '2' => ' ${tr('al cuadrado')}',
          '3' => ' ${tr('al cubo')}',
          final numero => ' ${tr('elevado a {}', [numero])}',
        },
      )
      // Un guion entre palabras no es un menos.
      .replaceAll(
        RegExp(
          r'(?<!\p{L})[-−]\s?(?=[\dx(]|y(?!\p{L}))|(?<=[\dx)]|(?<!\p{L})y)\s?[-−]\s?',
          unicode: true,
        ),
        ' ${tr('menos')} ',
      )
      .replaceAll('+', ' ${tr('más')} ')
      .replaceAll('=', ' ${tr('es igual a')} ')
      .replaceAll('×', ' ${tr('por')} ')
      .replaceAll('÷', ' ${tr('entre')} ')
      .replaceAll('(', ' ${tr('abre paréntesis')} ')
      .replaceAll(')', ' ${tr('cierra paréntesis')} ')
      .replaceAllMapped(RegExp(r'(\d)([xy])(?!\p{L})', unicode: true), (n) => '${n[1]} ${n[2]}')
      .replaceAll(RegExp('[«»“”]'), '')
      .replaceAll(RegExp(' +'), ' ')
      .replaceAll(RegExp(r' (?=[,;])'), '')
      .trim();
}
