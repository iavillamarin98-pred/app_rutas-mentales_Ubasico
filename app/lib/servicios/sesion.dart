import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'ajustes.dart';
import 'api.dart';

/// Lugar donde el celular recuerda el pase de sesión y la configuración.
abstract interface class Almacen {
  Future<String?> leer();
  Future<void> guardar(String token);
  Future<void> borrar();

  Future<String?> leerAjustes();
  Future<void> guardarAjustes(String texto);
}

/// Lo guarda cifrado con las herramientas del propio celular.
class AlmacenSeguro implements Almacen {
  static const _llave = 'token';
  static const _llaveDeAjustes = 'ajustes';
  final _guardado = const FlutterSecureStorage();

  @override
  Future<String?> leer() => _guardado.read(key: _llave);

  @override
  Future<void> guardar(String token) => _guardado.write(key: _llave, value: token);

  @override
  Future<void> borrar() => _guardado.delete(key: _llave);

  @override
  Future<String?> leerAjustes() => _guardado.read(key: _llaveDeAjustes);

  @override
  Future<void> guardarAjustes(String texto) => _guardado.write(key: _llaveDeAjustes, value: texto);
}

enum Estado { cargando, sinConexion, fuera, dentro }

/// Sabe si hay alguien dentro de la app y avisa a las pantallas cuando cambia.
class Sesion extends ChangeNotifier {
  Sesion(this.api, this._almacen) {
    // Si la sesión vence con la app abierta, se vuelve a la bienvenida.
    api.alVencer = _olvidar;
  }

  final Api api;
  final Almacen _almacen;

  /// Idioma, colores y letra que eligió la persona.
  late final ajustes = Ajustes(_almacen.guardarAjustes);

  Estado estado = Estado.cargando;

  /// Lo que responde GET /yo: usuario, tipo, dracmas, racha...
  Map<String, dynamic> cuenta = const {};

  /// Reto de dracmas sin responder: {id, cuenta, premio}. Mientras exista, las pantallas
  /// no muestran el total de dracmas, porque es la respuesta.
  Map<String, dynamic>? reto;

  Future<void> leerAjustes() async {
    try {
      ajustes.leer(await _almacen.leerAjustes());
    } on Exception {
      // Si el celular no puede leerlos, la app abre con lo normal.
    }
  }

  /// Guarda la configuración en la cuenta. Sin internet queda pendiente para la próxima vez.
  Future<void> enviarAjustes() async {
    if (cuenta['tipo'] != 'estudiante') return;
    final enviados = ajustes.valores;
    try {
      final perfil = await api.cambiarConfiguracion(enviados);
      cuenta = {...cuenta, ...perfil};
      if (mapEquals(enviados, ajustes.valores)) ajustes.enviados();
    } on ErrorDeApi {
      // En este celular ya se ve el cambio: no hace falta avisar.
    }
  }

  /// Al abrir la app: si había una sesión guardada, entra sin pedir la contraseña.
  Future<void> recuperar() async {
    _cambiar(Estado.cargando);
    try {
      api.token = await _almacen.leer();
    } on Exception {
      // Si el celular no puede leer lo guardado, se pide iniciar sesión otra vez.
      api.token = null;
    }
    if (api.token == null) return _cambiar(Estado.fuera);
    try {
      await _leerCuenta();
      _cambiar(Estado.dentro);
    } on ErrorDeApi catch (error) {
      // Sin internet no se borra la sesión: se ofrece volver a probar.
      // Si estaba vencida, alVencer ya la cerró.
      if (!error.sesionVencida) _cambiar(Estado.sinConexion);
    }
  }

  Future<void> registrar({
    required String apodo,
    required String correo,
    required String contrasena,
    required String codigo,
    required String grado,
  }) async => _entrar(
    await api.registrarEstudiante(
      apodo: apodo,
      correo: correo,
      contrasena: contrasena,
      codigo: codigo,
      grado: grado,
    ),
  );

  Future<void> registrarTutor({
    required String rol,
    required String correo,
    required String contrasena,
    required String codigo,
  }) async => _entrar(
    await api.registrarTutor(rol: rol, correo: correo, contrasena: contrasena, codigo: codigo),
  );

  Future<void> iniciar(String usuario, String contrasena) async =>
      _entrar(await api.iniciarSesion(usuario, contrasena));

  Future<void> cambiarContrasena(String correo, String codigo, String nueva) async =>
      _entrar(await api.cambiarContrasena(correo: correo, codigo: codigo, contrasenaNueva: nueva));

  /// Una cuenta nueva no tiene compañero ni avatar propio.
  bool get faltaElegirCompanero =>
      cuenta['companero'] == null && (cuenta['avatar'] as Map?)?['piel'] == null;

  Future<void> elegirCompanero(String companero) async {
    final perfil = await api.elegirCompanero(companero);
    cuenta = {...cuenta, ...perfil};
    notifyListeners();
  }

  /// partes = {piel, peinado, cabello, ropa}. Conserva lo que lleva puesto de la tienda.
  Future<void> usarAvatarPropio(Map<String, String> partes) async {
    final avatar = {...cuenta['avatar'] as Map<String, dynamic>? ?? const {}, ...partes};
    cuenta = {...cuenta, ...await api.usarAvatarPropio(avatar)};
    notifyListeners();
  }

  Future<void> cambiarGrado(String grado) async {
    cuenta = {...cuenta, ...await api.cambiarGrado(grado)};
    notifyListeners();
  }

  /// Responde y actualiza los dracmas y la racha en todas las pantallas.
  Future<Map<String, dynamic>> responder(int id, String respuesta, {int? segundos}) async {
    final resultado = await api.responder(id, respuesta, segundos: segundos);
    cuenta = {...cuenta, 'dracmas': resultado['dracmas'], 'racha': resultado['racha']};
    reto = resultado['reto'] ?? reto;
    notifyListeners();
    return resultado;
  }

  /// Solo hay un intento. El backend decide si acertó y cuánto cambia el saldo.
  Future<Map<String, dynamic>> responderReto(int total) async {
    final resultado = await api.responderReto(reto!['id'] as int, total);
    cuenta = {...cuenta, 'dracmas': resultado['dracmas']};
    reto = null;
    notifyListeners();
    return resultado;
  }

  Future<Map<String, dynamic>> terminarJuego(String juego, int id) async {
    final resultado = await api.terminarJuego(juego, id);
    cuenta = {...cuenta, 'dracmas': resultado['dracmas']};
    notifyListeners();
    return resultado;
  }

  Future<void> comprar(String articulo) async {
    final resultado = await api.comprar(articulo);
    cuenta = {...cuenta, 'dracmas': resultado['dracmas']};
    notifyListeners();
  }

  /// Se pone un artículo de la tienda. Con articulo = null, se quita el que tenía.
  Future<void> usar(String tipo, String? articulo) async {
    final avatar = {...cuenta['avatar'] as Map<String, dynamic>? ?? const <String, dynamic>{}}
      ..remove(tipo);
    if (articulo != null) avatar[tipo] = articulo;
    cuenta = {...cuenta, ...await api.cambiarAvatar(avatar)};
    notifyListeners();
  }

  /// Vuelve a leer la cuenta, sin mostrar la pantalla de carga.
  Future<void> refrescar() async {
    await _leerCuenta();
    notifyListeners();
  }

  Future<void> salir() async {
    try {
      await api.cerrarSesion();
    } on ErrorDeApi {
      // Aunque no haya internet, en este celular la sesión se cierra igual.
    }
    await _olvidar();
  }

  Future<void> _leerCuenta() async {
    final nueva = await api.miCuenta();
    // Un tutor no tiene retos.
    reto = nueva['tipo'] == 'estudiante' ? await api.retoPendiente() : null;
    cuenta = nueva;
    if (nueva['tipo'] != 'estudiante') return;
    final guardados = nueva['configuracion'] as Map<String, dynamic>? ?? const {};
    if (ajustes.pendiente || (guardados.isEmpty && ajustes.valores.isNotEmpty)) {
      // Lo último que se eligió en este celular.
      await enviarAjustes();
    } else if (!mapEquals(guardados, ajustes.valores)) {
      ajustes.traerDeLaCuenta(guardados);
    }
  }

  Future<void> _entrar(Map<String, dynamic> respuesta) async {
    final token = respuesta['token'] as String;
    api.token = token;
    await _almacen.guardar(token);
    // La cuenta ya existe: si falla este paso, se ofrece volver a probar.
    await recuperar();
  }

  Future<void> _olvidar() async {
    api.token = null;
    cuenta = const {};
    reto = null;
    await _almacen.borrar();
    _cambiar(Estado.fuera);
  }

  void _cambiar(Estado nuevo) {
    estado = nuevo;
    notifyListeners();
  }
}
