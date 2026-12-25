// Prueba el panel del tutor con un backend de mentira: no necesita Docker ni la IA.
import 'dart:convert';

import 'package:aristoteles/servicios/reporte.dart';
import 'package:aristoteles/widgets/codigo_qr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

Map<String, Object> totales({int bien = 0, int primero = 0, int errores = 0, int segundos = 0}) => {
  'resueltos': bien,
  'al_primer_intento': primero,
  'intentos': bien + errores,
  'errores': errores,
  'pistas_usadas': 1,
  'segundos': segundos,
};

Map<String, Object> propuesta(String estado) => {
  'id': 5,
  'tema': 'balanza',
  'nombre_del_tema': 'Balanza',
  'tipo': 'ecuación de un paso',
  'maximo': 20,
  'ejercicios_posibles': 340,
  'ejemplos': [r'$x + 5 = 12$, así que $x = 7$'],
  'estado': estado,
};

/// Un tutor con un curso, dos estudiantes y lo que haya pasado hasta ahora.
class Aula {
  final cursos = <Map<String, Object>>[
    {'id': 1, 'nombre': '8.º A', 'codigo': 'ABC234', 'estudiantes': 2},
  ];
  String? estado;
  final historias = <Map<String, Object>>[];
  Map<String, dynamic>? adaptaciones;
  Map<String, dynamic>? registro;
  bool iaApagada = false;
  bool elegidas = true;
  bool soloProblemas = false;

  /// tema -> desbloqueada
  final islas = <String, bool>{};

  http.Response call(http.Request pedido) {
    dynamic cuerpo() => jsonDecode(pedido.body);
    final vacio = http.Response('', 204);
    final ruta = pedido.url.path;
    if (RegExp(r'^/cursos/\d/islas$').hasMatch(ruta)) {
      Map<String, Object?> fila(String tema, String nombre) => {
        'tema': tema,
        'nombre': nombre,
        'simbolo': 'x',
        'desbloqueada': islas[tema],
      };
      return responder(200, {
        'elegidas': elegidas,
        'grados': [
          {
            'nombre': '8.º EGB',
            'islas': [fila('enteros', 'Enteros'), fila('balanza', 'Balanza')],
          },
          {
            'nombre': '9.º EGB',
            'islas': [fila('polinomios', 'Polinomios')],
          },
        ],
      });
    }
    if (ruta.startsWith('/cursos/1/islas/')) {
      final tema = pedido.url.pathSegments.last;
      if (pedido.method == 'DELETE') {
        islas.remove(tema);
      } else {
        islas[tema] = cuerpo()['desbloqueada'];
        elegidas = true;
      }
      return vacio;
    }
    switch ('${pedido.method} ${pedido.url.path}') {
      case 'POST /cuentas/tutores':
        registro = cuerpo();
        return responder(201, {'token': 'abc', 'tipo': 'tutor'});
      case 'GET /yo':
        return responder(200, {
          'usuario': 'tutora@gmail.com',
          'correo': 'tutora@gmail.com',
          'tipo': 'tutor',
          'rol': 'docente',
        });
      case 'GET /cursos':
        return responder(200, cursos);
      case 'POST /cursos':
        final curso = {'id': 2, 'nombre': '${cuerpo()['nombre']}', 'codigo': 'XYZ789'};
        cursos.add({...curso, 'estudiantes': 0});
        return responder(201, curso);
      case 'POST /cursos/1/codigo':
        return responder(200, {'id': 1, 'nombre': '8.º A', 'codigo': 'NVE456'});
      case 'GET /cursos/2/reporte':
        return responder(200, []);
      case 'GET /cursos/1/reporte':
        return responder(200, [
          {'id': 7, 'apodo': 'Luna', ...totales(bien: 3, primero: 1, errores: 6)},
          {'id': 8, 'apodo': 'Sol', ...totales()},
        ]);
      case 'GET /cursos/1/estudiantes/7/reporte':
        final datos = {
          'tema': 'enteros',
          'nombre_del_tema': 'Enteros',
          ...totales(bien: 3, primero: 1, errores: 6, segundos: 125),
        };
        return responder(200, {
          'apodo': 'Luna',
          'adaptaciones': {'dificultad': 'normal', 'max_pistas': null, 'sin_tiempo': false},
          'por_tema': [datos],
          'por_tipo': [
            {...datos, 'tipo': 'suma'},
          ],
        });
      case 'PUT /cursos/1/estudiantes/7/adaptaciones':
        adaptaciones = cuerpo();
        return responder(200, adaptaciones!);
      case 'DELETE /cursos/1/estudiantes/7':
        return vacio;
      case 'GET /cursos/1/chat':
        return responder(200, []);
      case 'POST /cursos/1/chat':
        if (iaApagada) return responder(503, {'detail': 'La IA no pudo responder.'});
        estado = 'propuesta';
        return responder(201, {
          'mensaje': 'Preparé esto.',
          'propuestas': [
            {...propuesta('propuesta')..remove('estado'), if (soloProblemas) 'tipo': 'problema'},
          ],
        });
      case 'GET /cursos/1/plantillas':
        return responder(200, [if (estado != null) propuesta(estado!)]);
      case 'POST /cursos/1/plantillas/5/aprobacion':
        estado = 'activa';
        return responder(200, {'isla_a_la_vista': islas['balanza'] ?? false});
      case 'DELETE /cursos/1/plantillas/5':
        estado = null;
        return vacio;
      case 'GET /cursos/1/por-revisar':
        return responder(200, historias);
      case 'POST /cursos/1/ejercicios/9/revision':
        expect(cuerpo(), {'aprobado': true});
        historias.clear();
        return vacio;
      default:
        return backendNormal(pedido);
    }
  }
}

void main() {
  testWidgets('un tutor se registra con su rol y llega a su panel', (tester) async {
    final aula = Aula();
    await abrir(tester, aula.call);
    await tocar(tester, 'Soy docente o familiar');
    await tocar(tester, 'Crear una cuenta');
    await tocar(tester, 'Docente');
    await tester.tap(find.text('Familiar').last);
    await tester.pumpAndSettle();
    await escribir(tester, ['tutora@gmail.com', 'clave-segura']);
    await tocar(tester, 'Continuar');
    await escribir(tester, ['123456']);
    await tocar(tester, 'Crear mi cuenta');
    expect(aula.registro, {
      'rol': 'familiar',
      'correo': 'tutora@gmail.com',
      'contrasena': 'clave-segura',
      'codigo': '123456',
    });
    expect(find.text('Panel del tutor'), findsOneWidget);
    expect(find.text('2 estudiantes'), findsOneWidget);
  });

  testWidgets('un tutor con cuenta entra sin pedir código', (tester) async {
    await abrir(tester, Aula().call);
    await tocar(tester, 'Soy docente o familiar');
    await tocar(tester, 'Ya tengo cuenta');
    await escribir(tester, ['tutora@gmail.com', 'clave-segura']);
    await tocar(tester, 'Entrar');
    expect(find.text('Panel del tutor'), findsOneWidget);
    expect(pedidos, isNot(contains('POST /cuentas/codigo')));
  });

  testWidgets('si el correo ya tenía cuenta, entra desde la pantalla del código', (tester) async {
    await abrir(tester, Aula().call);
    await tocar(tester, 'Soy docente o familiar');
    await tocar(tester, 'Crear una cuenta');
    await escribir(tester, ['tutora@gmail.com', 'clave-segura']);
    await tocar(tester, 'Continuar');
    await tocar(tester, 'Entrar con mi contraseña');
    // No vuelve a escribir el correo.
    expect(find.text('tutora@gmail.com'), findsOneWidget);
    await escribir(tester, ['tutora@gmail.com', 'clave-segura']);
    await tocar(tester, 'Entrar');
    expect(find.text('Panel del tutor'), findsOneWidget);
  });

  testWidgets('crea un curso y ve el código para invitar', (tester) async {
    await abrir(tester, Aula().call, token: 'abc');
    await tocar(tester, 'Crear un curso');
    await tocar(tester, 'Crear curso');
    expect(find.text('Escribe un nombre.'), findsOneWidget);
    await escribir(tester, ['9.º B']);
    await tocar(tester, 'Crear curso');
    expect(find.text('XYZ789'), findsOneWidget);
    expect(find.textContaining('Todavía no hay nadie'), findsOneWidget);
    await tocar(tester, 'Mostrar el QR');
    expect(tester.widget<CodigoQr>(find.byType(CodigoQr)).texto, 'XYZ789');
    await volver(tester);
    expect(find.text('9.º B'), findsOneWidget);
  });

  testWidgets('cambiar el código pide confirmación', (tester) async {
    await abrir(tester, Aula().call, token: 'abc');
    await tocar(tester, '8.º A');
    await tocar(tester, 'Cambiar el código');
    await tocar(tester, 'No');
    expect(pedidos, isNot(contains('POST /cursos/1/codigo')));
    await tocar(tester, 'Cambiar el código');
    await tocar(tester, 'Cambiar');
    expect(find.text('NVE456'), findsOneWidget);
  });

  testWidgets('ve el progreso, adapta y saca a un estudiante', (tester) async {
    final aula = Aula();
    await abrir(tester, aula.call, token: 'abc');
    await tocar(tester, '8.º A');
    expect(find.text('Puede necesitar apoyo'), findsOneWidget);
    expect(find.text('Aún no practica en este curso'), findsOneWidget);

    await tocar(tester, 'Luna');
    expect(find.text('2 min'), findsOneWidget);
    await tocar(tester, 'Enteros');
    expect(find.text('Resueltos: 3 · Errores: 6 · Pistas: 1'), findsOneWidget);

    await tocar(tester, 'Todas');
    await tester.tap(find.text('Hasta 2').last);
    await tester.pumpAndSettle();
    await tocar(tester, 'Modo sin tiempo');
    expect(aula.adaptaciones, isNull);
    await tocar(tester, 'Guardar adaptaciones');
    expect(aula.adaptaciones, {'dificultad': 'normal', 'max_pistas': 2, 'sin_tiempo': true});
    expect(find.text('Guardado'), findsOneWidget);

    await tocar(tester, 'Sacar del curso');
    await tocar(tester, 'Sacar');
    expect(pedidos, contains('DELETE /cursos/1/estudiantes/7'));
    expect(find.text('Estudiantes'), findsOneWidget);
  });

  testWidgets('prepara las islas, abre una y quita otra', (tester) async {
    final aula = Aula();
    await abrir(tester, aula.call, token: 'abc');
    await tocar(tester, '8.º A');
    expect(find.textContaining('Este curso no tiene islas.'), findsOneWidget);
    await tocar(tester, 'Elegir las islas');
    await tocar(tester, 'Agregar todas');
    expect(aula.islas, {'enteros': false, 'balanza': false});

    await tester.ensureVisible(find.byType(Switch).first);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(aula.islas, {'enteros': true, 'balanza': false});

    await tester.ensureVisible(find.text('Quitar').last);
    await tester.tap(find.text('Quitar').last);
    await tester.pumpAndSettle();
    expect(find.text('¿Quitar Balanza?'), findsOneWidget);
    await tester.tap(find.text('Quitar').last);
    await tester.pumpAndSettle();
    expect(aula.islas, {'enteros': true});

    await volver(tester);
    expect(find.text('En el curso: 1 · Abiertas: 1'), findsOneWidget);
  });

  testWidgets('en un curso antiguo avisa antes de cambiar lo que ven', (tester) async {
    final aula = Aula()..elegidas = false;
    await abrir(tester, aula.call, token: 'abc');
    await tocar(tester, '8.º A');
    expect(find.text('Cada estudiante ve las islas de su grado.'), findsOneWidget);
    await tocar(tester, 'Elegir las islas');
    await tester.ensureVisible(find.byTooltip('Agregar Polinomios'));
    await tester.tap(find.byTooltip('Agregar Polinomios'));
    await tester.pumpAndSettle();
    await tocar(tester, 'No');
    expect(aula.islas, isEmpty);
    await tester.tap(find.byTooltip('Agregar Polinomios'));
    await tester.pumpAndSettle();
    await tocar(tester, 'Elegir');
    expect(aula.islas, {'polinomios': false});
  });

  testWidgets('el estudiante ve las islas abiertas, aunque sean de otro grado', (tester) async {
    var abiertas = [isla('polinomios')];
    http.Response backend(http.Request pedido) => pedido.url.path == '/inscripciones'
        ? responder(200, [
            {
              'id': 1,
              'curso': '8.º A',
              'tipo': 'privado',
              'temas': [for (final i in abiertas) i['tema']],
              'islas': abiertas,
            },
          ])
        : backendNormal(pedido);
    await abrir(tester, backend, token: 'abc');
    await tocar(tester, 'Práctica');
    await tocar(tester, 'Mis cursos');
    await tocar(tester, 'Practicar');
    expect(find.text('Polinomios'), findsOneWidget);
    expect(find.text('Enteros'), findsNothing);

    // El tutor la cierra: al entrar otra vez ya no está.
    abiertas = [];
    await volver(tester);
    await tocar(tester, 'Practicar');
    expect(find.textContaining('Todavía no hay islas abiertas.'), findsOneWidget);
  });

  testWidgets('la propuesta de la IA solo se usa si el tutor la aprueba', (tester) async {
    await abrir(tester, Aula().call, token: 'abc');
    await tocar(tester, '8.º A');
    await tocar(tester, 'Pedir ejercicios a la IA');
    await tocar(tester, 'Ecuaciones de un paso, fáciles');
    expect(find.text('Preparé esto.'), findsOneWidget);
    expect(find.text('Ecuación de un paso'), findsOneWidget);
    expect(pedidos, isNot(contains('POST /cursos/1/plantillas/5/aprobacion')));
    await tocar(tester, 'Aprobar');
    expect(find.textContaining('Aprobado.'), findsOneWidget);
    expect(find.textContaining('La isla Balanza está cerrada.'), findsOneWidget);

    await volver(tester);
    await tocar(tester, 'Ver los ejercicios del curso');
    expect(find.text('En uso'), findsOneWidget);
    await tocar(tester, 'Dejar de usar');
    await tester.tap(find.text('Dejar de usar').last);
    await tester.pumpAndSettle();
    expect(find.text('En uso'), findsNothing);
  });

  testWidgets('tras aprobar problemas se llega a las historias por leer', (tester) async {
    final aula = Aula()
      ..soloProblemas = true
      ..historias.add({'id': 9, 'enunciado': 'Ana tiene 3 goles.', 'respuesta': '5'});
    await abrir(tester, aula.call, token: 'abc');
    await tocar(tester, '8.º A');
    await tocar(tester, 'Pedir ejercicios a la IA');
    await tocar(tester, 'Problemas sobre fútbol');
    await tocar(tester, 'Aprobar');
    await tocar(tester, 'Leer las historias');
    expect(find.text('Ana tiene 3 goles.'), findsOneWidget);
  });

  testWidgets('si la IA falla, el pedido vuelve a la casilla', (tester) async {
    await abrir(tester, (Aula()..iaApagada = true).call, token: 'abc');
    await tocar(tester, '8.º A');
    await tocar(tester, 'Pedir ejercicios a la IA');
    await tester.enterText(find.byType(TextField), 'sumas');
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'sumas');
    expect(find.text('La IA no pudo responder.'), findsOneWidget);
  });

  testWidgets('el tutor lee una historia antes que sus estudiantes', (tester) async {
    final aula = Aula()
      ..historias.add({'id': 9, 'enunciado': 'Ana tiene 3 goles.', 'respuesta': '5'});
    await abrir(tester, aula.call, token: 'abc');
    await tocar(tester, '8.º A');
    await tocar(tester, 'Ver los ejercicios del curso');
    expect(find.text('Ana tiene 3 goles.'), findsOneWidget);
    await tocar(tester, 'Se entiende, usarla');
    expect(find.text('Historias por leer'), findsNothing);
  });

  testWidgets('todo cabe con letra muy grande', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrir(
      tester,
      (Aula()
            ..estado = 'propuesta'
            ..islas['enteros'] = true)
          .call,
      token: 'abc',
    );
    await tocar(tester, '8.º A');
    await tocar(tester, 'Mostrar el QR');
    await tocar(tester, 'Luna');
    await tocar(tester, 'Enteros');
    await volver(tester);
    await tocar(tester, 'Elegir las islas');
    await volver(tester);
    await tocar(tester, 'Pedir ejercicios a la IA');
    await volver(tester);
    await tocar(tester, 'Ver los ejercicios del curso');
    expect(tester.takeException(), isNull);
  });

  test('avisa solo si falló más de la mitad de 5 intentos o más', () {
    bool avisa(int bien, int mal) => Totales(totales(bien: bien, errores: mal)).necesitaApoyo;
    expect(avisa(1, 3), isFalse);
    expect(avisa(3, 3), isFalse);
    expect(avisa(2, 3), isTrue);
  });
}
