import 'package:flutter/foundation.dart';

/// Dirección escrita al ejecutar: flutter run --dart-define=API_URL=http://...
const _direccionElegida = String.fromEnvironment('API_URL');

/// Dirección del backend. La app solo habla con él, nunca con Ollama.
///
/// Dentro del emulador de Android, 10.0.2.2 significa "la laptop".
String get apiUrl {
  if (_direccionElegida.isNotEmpty) return _direccionElegida;
  final esAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  return esAndroid ? 'http://10.0.2.2:8000' : 'http://localhost:8000';
}
