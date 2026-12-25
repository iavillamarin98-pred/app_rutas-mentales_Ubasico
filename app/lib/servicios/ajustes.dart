import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'idioma.dart';

enum Tema { claro, oscuro, celular }

/// Los colores que a la persona le cuesta distinguir.
enum Daltonismo { ninguno, rojoVerde, azulAmarillo }

enum Letra { lexend, celular }

/// Los botones que leen en voz alta.
enum Lectura { normal, lenta, apagada }

enum Tamano {
  normal(1),
  grande(1.2),
  muyGrande(1.4);

  const Tamano(this.veces);

  final double veces;
}

/// Cómo quiere ver y usar la app cada persona. Se cambia en la pantalla Configuración.
///
/// Se guarda en el celular, para tenerlo antes de entrar, y en la cuenta del estudiante,
/// para recuperarlo en otro celular.
class Ajustes extends ChangeNotifier {
  Ajustes([this._guardar]);

  final Future<void> Function(String texto)? _guardar;

  Map<String, Object?> _valores = {};

  /// Hay cambios que todavía no llegaron a la cuenta.
  bool pendiente = false;

  Idioma get idioma => _opcion(Idioma.values, 'idioma');
  Tema get tema => _opcion(Tema.values, 'tema');
  Daltonismo get daltonismo => _opcion(Daltonismo.values, 'daltonismo');
  Letra get letra => _opcion(Letra.values, 'letra');
  Tamano get tamano => _opcion(Tamano.values, 'tamano_letra');
  Lectura get lectura => _opcion(Lectura.values, 'voz');
  bool get contraste => _valores['alto_contraste'] == true;
  bool get dislexia => _valores['modo_dislexia'] == true;
  bool get menosMovimiento => _valores['reducir_movimiento'] == true;
  bool get sinTiempo => _valores['sin_tiempo'] == true;

  /// Lo guardado. Un valor que esta versión no conoce cuenta como el normal.
  T _opcion<T extends Enum>(List<T> opciones, String llave) =>
      opciones.asNameMap()[_valores[llave]] ?? opciones.first;

  /// Lo que se guarda en la cuenta. Solo tiene lo que se cambió.
  Map<String, Object?> get valores => Map.unmodifiable(_valores);

  /// valor: true, false o una opción, como Tema.oscuro.
  void cambiar(String llave, Object valor) =>
      _usar({..._valores, llave: valor is Enum ? valor.name : valor}, porEnviar: true);

  void restablecer() => _usar({}, porEnviar: true);

  /// Los que estaban en la cuenta.
  void traerDeLaCuenta(Map<String, dynamic> guardados) => _usar({...guardados}, porEnviar: false);

  void enviados() {
    pendiente = false;
    _escribir();
  }

  /// Al abrir la app. Si lo guardado está dañado, empieza con lo normal.
  void leer(String? texto) {
    if (texto == null) return;
    try {
      final datos = jsonDecode(texto) as Map<String, dynamic>;
      _valores = {...datos['valores'] as Map<String, dynamic>};
      pendiente = datos['pendiente'] == true;
    } on Object {
      return;
    }
    _avisar();
  }

  void _usar(Map<String, Object?> nuevos, {required bool porEnviar}) {
    _valores = nuevos;
    pendiente = porEnviar;
    _escribir();
    _avisar();
  }

  void _escribir() => _guardar?.call(jsonEncode({'valores': _valores, 'pendiente': pendiente}));

  void _avisar() {
    Idioma.actual = idioma;
    notifyListeners();
  }
}
