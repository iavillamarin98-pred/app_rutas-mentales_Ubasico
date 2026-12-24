// Prueba compañero, menú, mapa y cursos con un backend de mentira: no necesita Docker.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

void main() {
  testWidgets('una cuenta nueva elige compañero y llega al mapa', (tester) async {
    Object? enviado;
    await abrir(tester, (pedido) {
      if (pedido.url.path == '/yo') {
        return responder(200, {...cuentaDeAna, 'companero': null});
      }
      if (pedido.url.path == '/yo/perfil') {
        enviado = jsonDecode(pedido.body);
        return responder(200, {'companero': 'rutin', 'avatar': {}, 'configuracion': {}});
      }
      return backendNormal(pedido);
    }, token: 'abc');
    expect(find.text('¿Quién viajará contigo?'), findsOneWidget);

    await tocar(tester, 'Rutín');
    await tocar(tester, 'Continuar');
    // Solo se envía el compañero: el avatar y la configuración no se tocan.
    expect(enviado, {'companero': 'rutin'});
    expect(find.textContaining('Elige una isla'), findsOneWidget);
  });

  testWidgets('el mapa muestra las cinco islas y el avance', (tester) async {
    await abrir(tester, backendNormal, token: 'abc');
    expect(find.textContaining('3 ejercicios resueltos'), findsOneWidget);
    expect(find.textContaining('Aún no empiezas'), findsNWidgets(4));
    expect(find.text('Tu ruta: 1 de 5 islas visitadas'), findsOneWidget);
  });

  testWidgets('si falla el avance, se puede volver a probar', (tester) async {
    var falla = true;
    await abrir(tester, (pedido) {
      if (falla && pedido.url.path == '/yo/avance') return http.Response('error', 500);
      return backendNormal(pedido);
    }, token: 'abc');
    expect(find.text('Enteros'), findsNothing);

    falla = false;
    await tocar(tester, 'Volver a probar');
    expect(find.text('Enteros'), findsOneWidget);
  });

  testWidgets('el perfil muestra los logros y el menú no tiene Logros', (tester) async {
    await abrir(tester, (pedido) {
      if (pedido.url.path == '/yo/avance') {
        return responder(200, [
          isla('enteros', resueltos: 5, alPrimero: 4),
          isla('valores', resueltos: 2),
        ]);
      }
      return backendNormal(pedido);
    }, token: 'abc');
    expect(find.text('Logros'), findsNothing);
    expect(find.text('Medalla ganada'), findsOneWidget);

    await tocar(tester, 'Perfil');
    expect(find.text('Viajas con Sofía'), findsOneWidget);
    expect(find.text('¡Medalla ganada! 5 resueltos'), findsOneWidget);
    expect(find.text('Al primer intento: 4'), findsOneWidget);
    expect(find.text('2 de 5 resueltos'), findsOneWidget);
  });

  testWidgets('Práctica propone la primera isla sin medalla', (tester) async {
    await abrir(tester, (pedido) {
      if (pedido.url.path == '/yo/avance') {
        return responder(200, [
          isla('enteros', resueltos: 5, alPrimero: 4),
          isla('lenguaje_algebraico'),
        ]);
      }
      return backendNormal(pedido);
    }, token: 'abc');
    await tocar(tester, 'Práctica');
    expect(find.text('Lenguaje algebraico'), findsOneWidget);
    expect(find.text('Enteros'), findsNothing);
  });

  testWidgets('el botón atrás del celular vuelve primero al mapa', (tester) async {
    await abrir(tester, backendNormal, token: 'abc');
    await tocar(tester, 'Tienda');
    expect(find.textContaining('Elige una isla'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.textContaining('Elige una isla'), findsOneWidget);
  });

  testWidgets('cambiar de grado trae otras islas, cerradas si aún no tienen ejercicios', (
    tester,
  ) async {
    var grado = '8egb';
    await abrir(tester, (pedido) {
      if (pedido.method == 'PATCH') {
        expect(jsonDecode(pedido.body), {'grado': '9egb'});
        grado = '9egb';
        return responder(200, {'grado': grado});
      }
      if (grado == '9egb' && pedido.url.path == '/yo/avance') {
        return responder(200, [isla('polinomios', abierta: false)]);
      }
      return backendNormal(pedido);
    }, token: 'abc');
    await tocar(tester, 'Perfil');
    await tocar(tester, 'Cambiar mi grado');
    await tocar(tester, '9.º EGB');
    await tocar(tester, 'Mapa');
    expect(find.text('Muy pronto'), findsOneWidget);
    expect(find.text('Tu ruta: 0 de 1 isla visitada'), findsOneWidget);
    expect(find.textContaining('abren muy pronto'), findsOneWidget);

    // Una isla cerrada no abre nada.
    await tocar(tester, 'Polinomios');
    expect(find.text('Muy pronto'), findsOneWidget);
    await tocar(tester, 'Práctica');
    expect(find.textContaining('abren muy pronto'), findsOneWidget);
  });

  // Un tutor con un curso de código ABC234.
  http.Response Function(http.Request) backendConCurso() {
    final inscritos = <Map<String, Object>>[];
    return (pedido) {
      switch ('${pedido.method} ${pedido.url.path}') {
        case 'GET /inscripciones':
          return responder(200, inscritos);
        case 'GET /invitaciones/ABC234':
          return responder(200, {
            'curso': '8.º A',
            'rol_del_tutor': 'docente',
            'que_vera_el_tutor': ['Tu apodo', 'Tus aciertos y errores'],
          });
        case 'POST /inscripciones':
          expect(jsonDecode(pedido.body), {'codigo': 'ABC234', 'acepto_permiso': true});
          inscritos.add({'id': 7, 'curso': '8.º A', 'tipo': 'privado'});
          return responder(201, {'id': 7, 'curso': '8.º A'});
        case 'DELETE /inscripciones/7':
          inscritos.clear();
          return http.Response('', 204);
        case final otra when otra.startsWith('GET /invitaciones/'):
          return responder(404, {'detail': 'No encontramos ese código. Revísalo con tu tutor.'});
        default:
          return backendNormal(pedido);
      }
    };
  }

  testWidgets('entrar a un curso muestra antes qué verá el tutor', (tester) async {
    await abrir(tester, backendConCurso(), token: 'abc');
    await tocar(tester, 'Práctica');
    await tocar(tester, 'Mis cursos');
    expect(find.textContaining('No estás en un curso'), findsOneWidget);
    await tocar(tester, 'Tengo un código');
    await escribir(tester, ['abc-234']);
    await tocar(tester, 'Buscar curso');
    expect(find.text('Tus aciertos y errores'), findsOneWidget);
    expect(pedidos, isNot(contains('POST /inscripciones')));

    await tocar(tester, 'Acepto y entro');
    expect(find.text('8.º A'), findsOneWidget);

    await tocar(tester, 'Salir del curso');
    await tocar(tester, 'Salir');
    expect(find.textContaining('No estás en un curso'), findsOneWidget);
  });

  testWidgets('decir que no, no inscribe a nadie', (tester) async {
    await abrir(tester, backendConCurso(), token: 'abc');
    await tocar(tester, 'Práctica');
    await tocar(tester, 'Mis cursos');
    await tocar(tester, 'Tengo un código');
    await escribir(tester, ['ABC234']);
    await tocar(tester, 'Buscar curso');
    await tocar(tester, 'No, gracias');
    expect(find.text('Buscar curso'), findsOneWidget);
    expect(pedidos, isNot(contains('POST /inscripciones')));
  });

  testWidgets('un código equivocado se explica', (tester) async {
    await abrir(tester, backendConCurso(), token: 'abc');
    await tocar(tester, 'Práctica');
    await tocar(tester, 'Mis cursos');
    await tocar(tester, 'Tengo un código');
    await escribir(tester, ['ZZZ999']);
    await tocar(tester, 'Buscar curso');
    expect(find.textContaining('No encontramos ese código'), findsOneWidget);
  });

  testWidgets('si la sesión vence con la app abierta, vuelve a la bienvenida', (tester) async {
    var vencida = false;
    await abrir(
      tester,
      (pedido) => vencida ? responder(401, {'detail': 'Inicia sesión.'}) : backendNormal(pedido),
      token: 'abc',
    );
    vencida = true;
    await tocar(tester, 'Práctica');
    await tocar(tester, 'Mis cursos');
    expect(find.text('Empezar'), findsOneWidget);
    expect(almacen.token, isNull);
  });

  testWidgets('con letra muy grande nada se sale de la pantalla', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrir(tester, backendConCurso(), token: 'abc');
    await tocar(tester, 'Tienda');
    await tocar(tester, 'Perfil');
    await tocar(tester, 'Cambiar compañero');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tocar(tester, 'Práctica');
    await tocar(tester, 'Mis cursos');
    await tocar(tester, 'Tengo un código');
    await escribir(tester, ['ABC234']);
    await tocar(tester, 'Buscar curso');
    expect(tester.takeException(), isNull);
  });
}
