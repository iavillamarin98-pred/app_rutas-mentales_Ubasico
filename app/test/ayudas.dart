// Backend y celular de mentira para las pruebas.
import 'dart:convert';

import 'package:aristoteles/main.dart';
import 'package:aristoteles/servicios/api.dart';
import 'package:aristoteles/servicios/sesion.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

class AlmacenDeMentira implements Almacen {
  AlmacenDeMentira([this.token]);
  String? token;

  @override
  Future<String?> leer() async => token;
  @override
  Future<void> guardar(String nuevo) async => token = nuevo;
  @override
  Future<void> borrar() async => token = null;

  String? ajustes;
  @override
  Future<String?> leerAjustes() async => ajustes;
  @override
  Future<void> guardarAjustes(String texto) async => ajustes = texto;
}

http.Response responder(int codigo, Object cuerpo) =>
    http.Response.bytes(utf8.encode(jsonEncode(cuerpo)), codigo);

const cuentaDeAna = {
  'usuario': 'ana',
  'tipo': 'estudiante',
  'dracmas': 40,
  'racha': 2,
  'grado': '8egb',
  'companero': 'sofia',
  'avatar': <String, dynamic>{},
};

const temas = ['enteros', 'lenguaje_algebraico', 'terminos_semejantes', 'valores', 'balanza'];

/// Una isla como la envía el backend.
Map<String, dynamic> isla(
  String tema, {
  int resueltos = 0,
  int alPrimero = 0,
  bool abierta = true,
}) => {
  'tema': tema,
  'nombre': switch (tema) {
    'lenguaje_algebraico' => 'Lenguaje algebraico',
    'terminos_semejantes' => 'Términos semejantes',
    _ => tema[0].toUpperCase() + tema.substring(1),
  },
  'lugar': 'Un lugar',
  'simbolo': '( )²',
  'abierta': abierta,
  'resueltos': resueltos,
  'al_primer_intento': alPrimero,
};

late List<String> pedidos;
late AlmacenDeMentira almacen;

Future<void> abrir(
  WidgetTester tester,
  http.Response Function(http.Request) backend, {
  String? token,
}) async {
  pedidos = [];
  almacen = AlmacenDeMentira(token);
  final cliente = MockClient((pedido) async {
    pedidos.add('${pedido.method} ${pedido.url.path}');
    return backend(pedido);
  });
  final sesion = Sesion(Api(direccion: 'http://prueba', cliente: cliente), almacen);
  await tester.pumpWidget(AppAristoteles(sesion));
  await sesion.recuperar();
  await tester.pumpAndSettle();
}

/// Como find.text, pero acepta los espacios que no se cortan de las operaciones.
Finder conTexto(String texto) => find.byWidgetPredicate(
  (parte) =>
      parte is Text &&
      (parte.data ?? parte.textSpan!.toPlainText()).replaceAll('\u00A0', ' ') == texto,
);

Future<void> tocar(WidgetTester tester, String texto) async {
  await tester.ensureVisible(conTexto(texto));
  await tester.tap(conTexto(texto));
  await tester.pumpAndSettle();
}

/// La flecha de arriba. Su nombre cambia con el idioma, así que se busca por tipo.
Future<void> volver(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

Future<void> escribir(WidgetTester tester, List<String> textos) async {
  for (final (i, texto) in textos.indexed) {
    await tester.enterText(find.byType(TextFormField).at(i), texto);
  }
}

/// La misma respuesta con más datos.
http.Response agregar(http.Response respuesta, Map<String, dynamic> datos) => responder(
  respuesta.statusCode,
  {...jsonDecode(utf8.decode(respuesta.bodyBytes)) as Map<String, dynamic>, ...datos},
);

http.Response backendNormal(http.Request pedido) => switch (pedido.url.path) {
  '/yo' => responder(200, cuentaDeAna),
  '/yo/avance' => responder(200, [
    for (final tema in temas) isla(tema, resueltos: tema == 'enteros' ? 3 : 0),
  ]),
  '/grados' => responder(200, [
    {'id': '8egb', 'nombre': '8.º EGB'},
    {'id': '9egb', 'nombre': '9.º EGB'},
  ]),
  '/retos/pendiente' => responder(200, {'reto': null}),
  '/tienda' => responder(200, {'dracmas': 40, 'articulos': []}),
  '/recuperacion' || '/cuentas/codigo' => responder(202, {'mensaje': 'ok'}),
  '/sesiones/actual' => http.Response('', 204),
  _ => responder(201, {'token': 'abc', 'tipo': 'estudiante'}),
};
