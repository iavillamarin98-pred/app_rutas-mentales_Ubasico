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
}

http.Response responder(int codigo, Object cuerpo) =>
    http.Response.bytes(utf8.encode(jsonEncode(cuerpo)), codigo);

const cuentaDeAna = {
  'usuario': 'ana',
  'tipo': 'estudiante',
  'dracmas': 40,
  'racha': 2,
  'companero': 'sofia',
  'avatar': <String, dynamic>{},
};

const temas = ['enteros', 'lenguaje_algebraico', 'terminos_semejantes', 'valores', 'balanza'];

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

Future<void> tocar(WidgetTester tester, String texto) async {
  await tester.ensureVisible(find.text(texto));
  await tester.tap(find.text(texto));
  await tester.pumpAndSettle();
}

Future<void> escribir(WidgetTester tester, List<String> textos) async {
  for (final (i, texto) in textos.indexed) {
    await tester.enterText(find.byType(TextFormField).at(i), texto);
  }
}

http.Response backendNormal(http.Request pedido) => switch (pedido.url.path) {
  '/yo' => responder(200, cuentaDeAna),
  '/yo/avance' => responder(200, [
    for (final tema in temas)
      {'tema': tema, 'resueltos': tema == 'enteros' ? 3 : 0, 'al_primer_intento': 0},
  ]),
  '/recuperacion' || '/cuentas/codigo' => responder(202, {'mensaje': 'ok'}),
  '/sesiones/actual' => http.Response('', 204),
  _ => responder(201, {'token': 'abc', 'tipo': 'estudiante'}),
};
