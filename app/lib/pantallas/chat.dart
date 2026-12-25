import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/aristoteles.dart';
import '../widgets/carga.dart';
import '../widgets/formulario.dart';
import '../widgets/tarjeta.dart';

/// Pregúntale a Aristóteles. Responde la IA a través del backend, que revisa lo que dice.
class PantallaDeChat extends StatefulWidget {
  const PantallaDeChat(this.sesion, {super.key, this.ejercicioId});

  final Sesion sesion;

  /// El ejercicio abierto, si pregunta desde uno.
  final int? ejercicioId;

  @override
  State<PantallaDeChat> createState() => _PantallaDeChatState();
}

class _PantallaDeChatState extends State<PantallaDeChat> {
  static List<String> get _ejemplos => [
    tr('¿Qué es una variable?'),
    tr('¿Para qué sirve la balanza?'),
    tr('¿Cómo gano dracmas?'),
  ];

  late Future<void> _conversacion = _leer();
  final List<({bool mio, String texto})> _mensajes = [];
  final _texto = TextEditingController();

  /// La pregunta que Aristóteles está pensando.
  String? _enviada;
  String? _aviso;

  /// Mensaje de apoyo si alguien cuenta que está mal. Queda fijo hasta cerrar el chat.
  String? _apoyo;

  Future<void> _leer() async {
    final guardados = await widget.sesion.api.verChat();
    _mensajes
      ..clear()
      ..addAll([
        for (final m in guardados) (mio: m['autor'] == 'estudiante', texto: '${m['texto']}'),
      ]);
    // Redibuja también la barra de arriba: con mensajes aparece el basurero.
    if (mounted) setState(() {});
  }

  Future<void> _preguntar(String texto) async {
    final pregunta = texto.trim();
    if (pregunta.isEmpty || _enviada != null) return;
    setState(() {
      _enviada = pregunta;
      _aviso = null;
      _texto.clear();
    });
    try {
      final respuesta = await widget.sesion.api.preguntar(
        pregunta,
        ejercicioId: widget.ejercicioId,
      );
      final mensaje = '${respuesta['mensaje']}';
      switch (respuesta['tipo']) {
        case 'malestar':
          _apoyo = mensaje;
        // Lo que escribió tenía datos personales: tampoco se deja en la pantalla.
        case 'datos_personales':
          _mensajes.add((mio: false, texto: mensaje));
        default:
          _mensajes
            ..add((mio: true, texto: pregunta))
            ..add((mio: false, texto: mensaje));
      }
    } on ErrorDeApi catch (error) {
      _aviso = error.mensaje;
      // Vuelve a la casilla, para no tener que escribirla otra vez.
      if (mounted) _texto.text = pregunta;
    } finally {
      if (mounted) setState(() => _enviada = null);
    }
  }

  Future<void> _borrar() async {
    final acepta = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('¿Borrar la conversación?')),
        content: Text(tr('No podrás volver a leerla.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Borrar'))),
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('No'))),
        ],
      ),
    );
    if (acepta != true || !mounted) return;
    try {
      await widget.sesion.api.borrarChat();
      if (mounted) setState(_mensajes.clear);
    } on ErrorDeApi catch (error) {
      if (mounted) setState(() => _aviso = error.mensaje);
    }
  }

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr('Aristóteles')),
      actions: [
        if (_mensajes.isNotEmpty && _enviada == null)
          IconButton(
            onPressed: _borrar,
            tooltip: tr('Borrar la conversación'),
            icon: const Icon(Icons.delete_outline),
          ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              // Empieza por el final: siempre se ve el último mensaje.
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
          _casilla(),
        ],
      ),
    ),
  );

  Widget _lista() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AristotelesDice(
        tr('Pregúntame lo que no entiendas. La respuesta del ejercicio la descubres tú.'),
      ),
      const SizedBox(height: 16),
      if (_mensajes.isEmpty && _enviada == null && _apoyo == null)
        for (final ejemplo in _ejemplos) ...[
          OutlinedButton(onPressed: () => _preguntar(ejemplo), child: Text(ejemplo)),
          const SizedBox(height: 12),
        ],
      for (final mensaje in _mensajes) ...[
        mensaje.mio
            ? _Mio(mensaje.texto)
            : AristotelesDice(mensaje.texto, ajustes: widget.sesion.ajustes),
        const SizedBox(height: 16),
      ],
      if (_enviada != null) ...[
        _Mio(_enviada!),
        const SizedBox(height: 16),
        AristotelesDice(tr('Estoy pensando…')),
        const SizedBox(height: 16),
      ],
      if (_apoyo != null) ...[_Apoyo(_apoyo!), const SizedBox(height: 16)],
      if (_aviso != null) Aviso(_aviso!),
    ],
  );

  Widget _casilla() => Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    decoration: BoxDecoration(
      color: Colores.tarjeta,
      border: Border(top: BorderSide(color: Colores.tinta, width: 2)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Semantics(
            label: tr('Tu pregunta'),
            child: TextField(
              controller: _texto,
              minLines: 1,
              maxLines: 3,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(fontSize: 18, color: Colores.tinta),
              decoration: InputDecoration(hintText: tr('Tu pregunta'), counterText: ''),
            ),
          ),
        ),
        const SizedBox(width: 10),
        IconButton.filled(
          onPressed: _enviada == null ? () => _preguntar(_texto.text) : null,
          tooltip: tr('Enviar'),
          iconSize: 28,
          color: Colores.sobreAzul,
          constraints: const BoxConstraints(minWidth: 58, minHeight: 58),
          icon: const Icon(Icons.send),
        ),
      ],
    ),
  );
}

/// Lo que escribió el estudiante, a la derecha.
class _Mio extends StatelessWidget {
  const _Mio(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Semantics(
    label: tr('Tú:'),
    child: Padding(
      padding: const EdgeInsets.only(left: 48),
      child: Tarjeta(child: Text(texto)),
    ),
  );
}

/// Mensaje de apoyo, destacado y con el número de emergencias a la vista.
class _Apoyo extends StatelessWidget {
  const _Apoyo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Tarjeta(
      color: Colores.amarillo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.favorite, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr('Pide ayuda a alguien'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(texto),
          const SizedBox(height: 12),
          Text(tr('Emergencias: 911'), style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    ),
  );
}
