import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/aristoteles.dart';
import '../widgets/carga.dart';
import '../widgets/casilla_de_mensaje.dart';
import '../widgets/formulario.dart';
import '../widgets/pagina.dart';
import '../widgets/propuesta.dart';
import 'ejercicios_del_curso.dart';

/// El chat de UN curso. La IA entiende el pedido; el backend arma y comprueba los ejercicios.
/// Nada llega a los estudiantes hasta que el tutor aprueba.
class PantallaDelChatDelTutor extends StatefulWidget {
  const PantallaDelChatDelTutor(this.sesion, this.cursoId, this.curso, {super.key});

  final Sesion sesion;
  final int cursoId;
  final String curso;

  @override
  State<PantallaDelChatDelTutor> createState() => _PantallaDelChatDelTutorState();
}

class _PantallaDelChatDelTutorState extends State<PantallaDelChatDelTutor> with ConAcciones {
  static List<String> get _ejemplos => [
    tr('Sumas y restas con números hasta el 20'),
    tr('Ecuaciones de un paso, fáciles'),
    tr('Problemas sobre fútbol'),
  ];

  Api get _api => widget.sesion.api;

  late Future<void> _conversacion = _leer();
  final List<({bool mio, String texto})> _mensajes = [];

  /// Las que esperan respuesta y las que acaba de aprobar.
  final List<Map<String, dynamic>> _propuestas = [];
  final _aprobadas = <int>{};

  /// De las aprobadas, las que todavía no se ven porque su isla está cerrada.
  final _conIslaCerrada = <int>{};
  final _texto = TextEditingController();

  /// El pedido que la IA está leyendo.
  String? _enviado;

  Future<void> _leer() async {
    final mensajes = await _api.chatDelCurso(widget.cursoId);
    final plantillas = await _api.plantillasDelCurso(widget.cursoId);
    _mensajes
      ..clear()
      ..addAll([for (final m in mensajes) (mio: m['autor'] == 'tutor', texto: '${m['texto']}')]);
    _propuestas
      ..clear()
      ..addAll([
        for (final p in plantillas)
          if (p['estado'] == 'propuesta') p as Map<String, dynamic>,
      ]);
  }

  Future<void> _pedir(String texto) async {
    final pedido = texto.trim();
    if (pedido.isEmpty || ocupada) return;
    _enviado = pedido;
    _texto.clear();
    final bien = await hacer(() async {
      final respuesta = await _api.escribirEnElCurso(widget.cursoId, pedido);
      _mensajes
        ..add((mio: true, texto: pedido))
        ..add((mio: false, texto: '${respuesta['mensaje']}'));
      // Lo aprobado ya está en "Ejercicios del curso".
      _propuestas
        ..removeWhere((p) => _aprobadas.contains(p['id']))
        ..addAll((respuesta['propuestas'] as List).cast<Map<String, dynamic>>());
    });
    if (!mounted) return;
    setState(() => _enviado = null);
    // Vuelve a la casilla, para no tener que escribirlo otra vez.
    if (!bien) _texto.text = pedido;
  }

  Future<void> _aprobar(int id) => hacer(() async {
    final respuesta = await _api.aprobarPlantilla(widget.cursoId, id);
    if (respuesta['isla_a_la_vista'] == false) _conIslaCerrada.add(id);
    _aprobadas.add(id);
  });

  Future<void> _rechazar(int id) => hacer(() async {
    await _api.retirarPlantilla(widget.cursoId, id);
    _propuestas.removeWhere((p) => p['id'] == id);
  });

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.curso)),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              // Empieza por el final: siempre se ve lo último.
              reverse: true,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Carga(
                pedido: _conversacion,
                reintentar: () => setState(() {
                  _conversacion = _leer();
                }),
                mostrar: (_) => _lista(),
              ),
            ),
          ),
          CasillaDeMensaje(
            control: _texto,
            nombre: tr('¿Qué ejercicios necesitas?'),
            largo: 500,
            alEnviar: ocupada ? null : _pedir,
          ),
        ],
      ),
    ),
  );

  Widget _lista() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AristotelesDice(tr('Dime qué ejercicios quieres para este curso. Tú decides cuáles usar.')),
      const SizedBox(height: 16),
      if (_mensajes.isEmpty && _enviado == null)
        for (final ejemplo in _ejemplos) ...[
          OutlinedButton(onPressed: () => _pedir(ejemplo), child: Text(ejemplo)),
          const SizedBox(height: 12),
        ],
      for (final mensaje in _mensajes) ...[
        mensaje.mio ? MensajeMio(mensaje.texto) : AristotelesDice(mensaje.texto),
        const SizedBox(height: 16),
      ],
      for (final propuesta in _propuestas) ...[_propuesta(propuesta), const SizedBox(height: 16)],
      if (_enviado != null) ...[
        MensajeMio(_enviado!),
        const SizedBox(height: 16),
        AristotelesDice(tr('Estoy preparando ejercicios. Puede tardar un minuto.')),
        const SizedBox(height: 16),
      ],
      if (aviso != null) Aviso(aviso!),
    ],
  );

  Widget _propuesta(Map<String, dynamic> propuesta) {
    final id = propuesta['id'] as int;
    final aprobada = _aprobadas.contains(id);
    return TarjetaDePropuesta(
      propuesta,
      color: aprobada ? Colores.acierto : null,
      botones: aprobada
          ? [
              Text(
                propuesta['tipo'] == 'problema'
                    ? tr(
                        'Aprobado. Lee las historias en «Ejercicios del curso»: tus estudiantes las reciben solo después de que las aceptes.',
                      )
                    : tr('Aprobado. Tus estudiantes los recibirán en este tema.'),
              ),
              if (propuesta['tipo'] == 'problema')
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          PantallaDeEjerciciosDelCurso(widget.sesion, widget.cursoId, widget.curso),
                    ),
                  ),
                  child: Text(tr('Leer las historias')),
                ),
              if (_conIslaCerrada.contains(id))
                Text(
                  tr('La isla {} está cerrada. Ábrela en «Islas del curso».', [
                    propuesta['nombre_del_tema'],
                  ]),
                ),
            ]
          : [
              FilledButton(
                onPressed: ocupada ? null : () => _aprobar(id),
                child: Text(tr('Aprobar')),
              ),
              OutlinedButton(
                onPressed: ocupada ? null : () => _rechazar(id),
                child: Text(tr('No usar')),
              ),
            ],
    );
  }
}
