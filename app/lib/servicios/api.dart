import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'idioma.dart';

/// Un problema que se le puede explicar a la persona con palabras simples.
class ErrorDeApi implements Exception {
  const ErrorDeApi(this.mensaje, {this.codigo, this.campo});

  final String mensaje;

  /// Código HTTP, o null si no hubo respuesta del backend.
  final int? codigo;

  /// Nombre del dato que el backend no aceptó: "correo", "apodo"...
  final String? campo;

  bool get sesionVencida => codigo == 401;
}

/// Único lugar de la app que habla con el backend.
class Api {
  Api({required this.direccion, http.Client? cliente}) : _cliente = cliente ?? http.Client();

  final String direccion;
  final http.Client _cliente;

  /// Pase que entrega el backend al iniciar sesión. Se envía en cada pedido.
  String? token;

  /// Se llama cuando el backend dice que la sesión ya no vale.
  Future<void> Function()? alVencer;

  /// Envía un código a un correo que todavía no tiene cuenta.
  Future<void> pedirCodigoDeRegistro(String correo) =>
      _pedir('POST', '/cuentas/codigo', {'correo': correo});

  Future<Map<String, dynamic>> registrarEstudiante({
    required String apodo,
    required String correo,
    required String contrasena,
    required String codigo,
    required String grado,
  }) async => await _pedir('POST', '/cuentas/estudiantes', {
    'apodo': apodo,
    'correo': correo,
    'contrasena': contrasena,
    'codigo': codigo,
    'grado': grado,
  });

  /// rol: docente, familiar o especialista.
  Future<Map<String, dynamic>> registrarTutor({
    required String rol,
    required String correo,
    required String contrasena,
    required String codigo,
  }) async => await _pedir('POST', '/cuentas/tutores', {
    'rol': rol,
    'correo': correo,
    'contrasena': contrasena,
    'codigo': codigo,
  });

  Future<Map<String, dynamic>> iniciarSesion(String usuario, String contrasena) async =>
      await _pedir('POST', '/sesiones', {'usuario': usuario, 'contrasena': contrasena});

  Future<void> cerrarSesion() => _pedir('DELETE', '/sesiones/actual');

  Future<Map<String, dynamic>> miCuenta() async => await _pedir('GET', '/yo');

  Future<void> pedirCodigo(String correo) => _pedir('POST', '/recuperacion', {'correo': correo});

  Future<Map<String, dynamic>> cambiarContrasena({
    required String correo,
    required String codigo,
    required String contrasenaNueva,
  }) async => await _pedir('POST', '/recuperacion/confirmar', {
    'correo': correo,
    'codigo': codigo,
    'contrasena_nueva': contrasenaNueva,
  });

  /// Cambia solo el compañero; el avatar y la configuración quedan igual.
  Future<Map<String, dynamic>> elegirCompanero(String companero) async =>
      await _pedir('PATCH', '/yo/perfil', {'companero': companero});

  /// Deja de viajar con un compañero y usa su avatar. Hay que enviar todas sus partes.
  Future<Map<String, dynamic>> usarAvatarPropio(Map<String, dynamic> avatar) async =>
      await _pedir('PATCH', '/yo/perfil', {'companero': null, 'avatar': avatar});

  /// Los grados escolares. No necesita sesión: se usa antes de registrarse.
  Future<List<dynamic>> grados() async => await _pedir('GET', '/grados');

  Future<Map<String, dynamic>> cambiarGrado(String grado) async =>
      await _pedir('PATCH', '/yo/perfil', {'grado': grado});

  /// Las islas de su grado en el orden del mapa, con los ejercicios resueltos en cada una.
  Future<List<dynamic>> miAvance() async => await _pedir('GET', '/yo/avance');

  Future<List<dynamic>> misCursos() async => await _pedir('GET', '/inscripciones');

  /// Qué curso es y qué verá el tutor. Todavía no inscribe a nadie.
  Future<Map<String, dynamic>> verInvitacion(String codigo) async =>
      await _pedir('GET', '/invitaciones/${Uri.encodeComponent(codigo)}');

  /// Solo se llama después de que la persona acepta lo que verá el tutor.
  Future<void> unirseACurso(String codigo) =>
      _pedir('POST', '/inscripciones', {'codigo': codigo, 'acepto_permiso': true});

  /// {cursos: [{id, curso, inscrito}], que_veran_los_demas}.
  Future<Map<String, dynamic>> cursosAbiertos() async => await _pedir('GET', '/cursos-abiertos');

  /// Solo se llama después de que la persona acepta lo que verán los demás.
  Future<void> entrarACursoAbierto(int id) =>
      _pedir('POST', '/cursos-abiertos/$id/inscripcion', {'acepto_permiso': true});

  /// {tabla: [{puesto, apodo, respondidos_bien, soy_yo}], yo}. yo es null sin aciertos.
  Future<Map<String, dynamic>> posiciones(int id) async =>
      await _pedir('GET', '/cursos-abiertos/$id/posiciones');

  Future<void> salirDeCurso(int id) => _pedir('DELETE', '/inscripciones/$id');

  /// Entrega el ejercicio pendiente o uno nuevo. Sin curso, sale del banco general.
  Future<Map<String, dynamic>> pedirEjercicio(String tema, {int? cursoId}) async =>
      await _pedir('POST', '/ejercicios/siguiente', {'tema': tema, 'curso_id': cursoId});

  /// segundos es null en modo sin tiempo.
  Future<Map<String, dynamic>> responder(int id, String respuesta, {int? segundos}) async =>
      await _pedir('POST', '/ejercicios/$id/respuesta', {
        'respuesta': respuesta,
        'segundos': segundos,
      });

  Future<Map<String, dynamic>> pedirPista(int id) async =>
      await _pedir('POST', '/ejercicios/$id/pista');

  /// La historia que dejó sin terminar en esa isla, o una nueva. 404 si no hay.
  Future<Map<String, dynamic>> pedirHistoria(String tema) async =>
      await _pedir('POST', '/historias/siguiente', {'tema': tema});

  Future<Map<String, dynamic>> verHistoria(int id) async => await _pedir('GET', '/historias/$id');

  /// Una partida con todo ya comprobado. 404 si el tema no tiene ese juego.
  Future<Map<String, dynamic>> pedirJuego(String juego, String tema) async =>
      await _pedir('POST', '/juegos/$juego', {'tema': tema});

  /// Entrega el premio. 409 si esa partida ya lo dio.
  Future<Map<String, dynamic>> terminarJuego(String juego, int id) async =>
      await _pedir('POST', '/juegos/$juego/$id/terminado');

  /// La conversación guardada, de la más antigua a la más nueva.
  Future<List<dynamic>> verChat() async => await _pedir('GET', '/asistente');

  /// La IA puede tardar: se espera más que en los otros pedidos.
  Future<Map<String, dynamic>> preguntar(String mensaje, {int? ejercicioId}) async => await _pedir(
    'POST',
    '/asistente',
    {'mensaje': mensaje, 'ejercicio_id': ejercicioId},
    const Duration(seconds: 90),
  );

  Future<void> borrarChat() => _pedir('DELETE', '/asistente');

  /// El reto de dracmas sin responder, o null.
  Future<Map<String, dynamic>?> retoPendiente() async =>
      (await _pedir('GET', '/retos/pendiente'))['reto'];

  Future<Map<String, dynamic>> responderReto(int id, int total) async =>
      await _pedir('POST', '/retos/$id/respuesta', {'total': total});

  Future<List<dynamic>> verTienda() async => (await _pedir('GET', '/tienda'))['articulos'];

  Future<Map<String, dynamic>> comprar(String articulo) async =>
      await _pedir('POST', '/tienda/${Uri.encodeComponent(articulo)}/compra');

  /// Reemplaza el avatar completo: hay que enviar todas sus partes.
  Future<Map<String, dynamic>> cambiarAvatar(Map<String, dynamic> avatar) async =>
      await _pedir('PATCH', '/yo/perfil', {'avatar': avatar});

  /// Reemplaza la configuración completa.
  Future<Map<String, dynamic>> cambiarConfiguracion(Map<String, Object?> valores) async =>
      await _pedir('PATCH', '/yo/perfil', {'configuracion': valores});

  // ---------- Solo para el tutor. El backend revisa que el curso sea suyo. ----------

  /// [{id, nombre, codigo, estudiantes}]
  Future<List<dynamic>> cursosDelTutor() async => await _pedir('GET', '/cursos');

  Future<Map<String, dynamic>> crearCurso(String nombre) async =>
      await _pedir('POST', '/cursos', {'nombre': nombre});

  /// El código viejo deja de servir. Quienes ya entraron siguen en el curso.
  Future<Map<String, dynamic>> cambiarCodigoDeCurso(int curso) async =>
      await _pedir('POST', '/cursos/$curso/codigo');

  /// {elegidas, grados: [{nombre, islas: [{tema, nombre, simbolo, desbloqueada}]}]}.
  /// desbloqueada = null si la isla no está en el curso.
  Future<Map<String, dynamic>> islasDelCurso(int curso) async =>
      await _pedir('GET', '/cursos/$curso/islas');

  /// Agrega la isla, o la bloquea o desbloquea si ya estaba.
  Future<void> ponerIsla(int curso, String tema, {required bool desbloqueada}) =>
      _pedir('PUT', '/cursos/$curso/islas/$tema', {'desbloqueada': desbloqueada});

  Future<void> quitarIsla(int curso, String tema) => _pedir('DELETE', '/cursos/$curso/islas/$tema');

  /// Los totales de cada estudiante, solo de lo que hizo en este curso.
  Future<List<dynamic>> reporteDelCurso(int curso) async =>
      await _pedir('GET', '/cursos/$curso/reporte');

  /// {apodo, adaptaciones, por_tema, por_tipo}
  Future<Map<String, dynamic>> reporteDelEstudiante(int curso, int estudiante) async =>
      await _pedir('GET', '/cursos/$curso/estudiantes/$estudiante/reporte');

  /// maxPistas = null deja todas las pistas.
  Future<void> cambiarAdaptaciones(
    int curso,
    int estudiante, {
    required String dificultad,
    required int? maxPistas,
    required bool sinTiempo,
  }) => _pedir('PUT', '/cursos/$curso/estudiantes/$estudiante/adaptaciones', {
    'dificultad': dificultad,
    'max_pistas': maxPistas,
    'sin_tiempo': sinTiempo,
  });

  Future<void> sacarEstudiante(int curso, int estudiante) =>
      _pedir('DELETE', '/cursos/$curso/estudiantes/$estudiante');

  Future<List<dynamic>> chatDelCurso(int curso) async => await _pedir('GET', '/cursos/$curso/chat');

  /// {mensaje, propuestas}. La primera respuesta tarda más, porque la IA se está cargando.
  Future<Map<String, dynamic>> escribirEnElCurso(int curso, String mensaje) async =>
      await _pedir('POST', '/cursos/$curso/chat', {'mensaje': mensaje}, const Duration(minutes: 3));

  /// Los ejercicios que pidió para el curso: en uso ("activa") o sin aprobar ("propuesta").
  Future<List<dynamic>> plantillasDelCurso(int curso) async =>
      await _pedir('GET', '/cursos/$curso/plantillas');

  /// {isla_a_la_vista}: false si el tutor todavía no abrió la isla de ese tema.
  Future<Map<String, dynamic>> aprobarPlantilla(int curso, int plantilla) async =>
      await _pedir('POST', '/cursos/$curso/plantillas/$plantilla/aprobacion');

  Future<void> retirarPlantilla(int curso, int plantilla) =>
      _pedir('DELETE', '/cursos/$curso/plantillas/$plantilla');

  /// Historias con la cuenta ya comprobada. Falta que el tutor las lea.
  Future<List<dynamic>> historiasPorRevisar(int curso) async =>
      await _pedir('GET', '/cursos/$curso/por-revisar');

  Future<void> revisarHistoria(int curso, int ejercicio, {required bool aprobada}) =>
      _pedir('POST', '/cursos/$curso/ejercicios/$ejercicio/revision', {'aprobado': aprobada});

  Future<dynamic> _pedir(
    String metodo,
    String ruta, [
    Map<String, dynamic>? datos,
    Duration espera = const Duration(seconds: 20),
  ]) async {
    final pedido = http.Request(metodo, Uri.parse('$direccion$ruta'));
    // El backend responde en este idioma.
    pedido.headers['Accept-Language'] = Idioma.actual.name;
    if (token != null) pedido.headers['Authorization'] = 'Bearer $token';
    if (datos != null) {
      pedido.headers['Content-Type'] = 'application/json';
      pedido.body = jsonEncode(datos);
    }

    final int codigo;
    final Object? contenido;
    try {
      final respuesta = await _cliente.send(pedido).then(http.Response.fromStream).timeout(espera);
      codigo = respuesta.statusCode;
      // utf8.decode: así las tildes y la ñ llegan bien.
      final texto = utf8.decode(respuesta.bodyBytes);
      contenido = texto.isEmpty ? null : jsonDecode(texto);
    } on http.ClientException {
      throw ErrorDeApi(tr('No pudimos conectarnos. Revisa tu internet y vuelve a probar.'));
    } on TimeoutException {
      throw ErrorDeApi(tr('Está tardando mucho. Vuelve a probar en un momento.'));
    } on FormatException {
      throw ErrorDeApi(tr('Algo falló de nuestro lado. Vuelve a probar en un momento.'));
    }

    if (codigo >= 200 && codigo < 300) {
      return contenido;
    }
    if (codigo == 401 && token != null) await alVencer?.call();
    throw _explicar(codigo, contenido);
  }

  static ErrorDeApi _explicar(int codigo, Object? contenido) {
    final detalle = contenido is Map ? contenido['detail'] : null;
    // Nuestros errores traen una frase ya escrita para la persona. El 503 también es nuestro:
    // «Aristóteles está preparando más ejercicios».
    if (detalle is String && (codigo < 500 || codigo == 503)) {
      return ErrorDeApi(detalle, codigo: codigo);
    }

    // Un 422 de FastAPI trae una lista en inglés: solo usamos qué dato falló.
    if (codigo == 422 && detalle is List && detalle.isNotEmpty) {
      final primero = detalle.first;
      final lugar = primero is Map ? primero['loc'] : null;
      final campo = lugar is List && lugar.isNotEmpty ? '${lugar.last}' : null;
      final mensaje = switch (campo) {
        'correo' => tr('Usa un correo de Gmail. Ejemplo: nombre@gmail.com'),
        'apodo' => tr('Usa de 3 a 20 letras o números, sin espacios.'),
        'codigo' => tr('El código tiene 6 números.'),
        'contrasena' || 'contrasena_nueva' => tr('Usa 8 letras o números, o más.'),
        _ => tr('Revisa lo que escribiste y vuelve a probar.'),
      };
      return ErrorDeApi(mensaje, codigo: codigo, campo: campo);
    }
    return ErrorDeApi(
      tr('Algo falló de nuestro lado. Vuelve a probar en un momento.'),
      codigo: codigo,
    );
  }
}
