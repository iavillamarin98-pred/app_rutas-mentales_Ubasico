import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../tema.dart';
import 'tarjeta.dart';

/// La casilla de abajo de un chat, con su botón para enviar.
class CasillaDeMensaje extends StatelessWidget {
  const CasillaDeMensaje({
    super.key,
    required this.control,
    required this.nombre,
    required this.largo,
    required this.alEnviar,
  });

  final TextEditingController control;
  final String nombre;

  /// Cuántas letras acepta el backend.
  final int largo;

  /// null mientras se espera la respuesta.
  final void Function(String texto)? alEnviar;

  @override
  Widget build(BuildContext context) => Container(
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
            label: nombre,
            child: TextField(
              controller: control,
              minLines: 1,
              maxLines: 3,
              maxLength: largo,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(fontSize: 18, color: Colores.tinta),
              decoration: InputDecoration(hintText: nombre, counterText: ''),
            ),
          ),
        ),
        const SizedBox(width: 10),
        IconButton.filled(
          onPressed: alEnviar == null ? null : () => alEnviar!(control.text),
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

/// Lo que escribió la persona, a la derecha.
class MensajeMio extends StatelessWidget {
  const MensajeMio(this.texto, {super.key});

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
