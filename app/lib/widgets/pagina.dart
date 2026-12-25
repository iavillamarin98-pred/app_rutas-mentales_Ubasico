import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/idioma.dart';

/// Pantalla con título y contenido que se desliza. La usa el panel del tutor.
class Pagina extends StatelessWidget {
  const Pagina({
    super.key,
    required this.titulo,
    required this.hijos,
    this.detalle,
    this.acciones = const [],
  });

  final String titulo;
  final String? detalle;
  final List<Widget> acciones;
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(actions: acciones),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(titulo, style: Theme.of(context).textTheme.headlineMedium),
            ),
            if (detalle != null) ...[const SizedBox(height: 8), Text(detalle!)],
            const SizedBox(height: 20),
            ...hijos,
          ],
        ),
      ),
    ),
  );
}

/// Título de una parte de la pantalla.
class Subtitulo extends StatelessWidget {
  const Subtitulo(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 12),
    child: Semantics(
      header: true,
      child: Text(texto, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}

/// Para los botones que hablan con el backend: evita el doble toque y guarda el aviso.
mixin ConAcciones<T extends StatefulWidget> on State<T> {
  bool ocupada = false;
  String? aviso;

  /// Devuelve true si salió bien. Si no, deja en "aviso" lo que pasó.
  Future<bool> hacer(Future<void> Function() accion) async {
    if (ocupada) return false;
    setState(() {
      ocupada = true;
      aviso = null;
    });
    try {
      await accion();
      return true;
    } on ErrorDeApi catch (error) {
      aviso = error.mensaje;
      return false;
    } finally {
      if (mounted) setState(() => ocupada = false);
    }
  }
}

/// Pregunta antes de algo importante. true = la persona aceptó.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String texto,
  required String si,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo),
        content: Text(texto),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(si)),
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('No'))),
        ],
      ),
    ) ??
    false;
