import 'package:material_ui/material_ui.dart';

import '../servicios/ajustes.dart';
import '../servicios/idioma.dart';
import '../servicios/voz.dart';
import '../tema.dart';

/// Lee un texto en voz alta. Si ya lo está leyendo, lo calla.
class BotonDeVoz extends StatefulWidget {
  const BotonDeVoz(this.texto, {super.key, required this.ajustes, this.idioma});

  final String texto;
  final Ajustes ajustes;

  /// El idioma del texto. null = el de la app.
  final Idioma? idioma;

  @override
  State<BotonDeVoz> createState() => _BotonDeVozState();
}

class _BotonDeVozState extends State<BotonDeVoz> {
  @override
  void dispose() {
    // Al salir de la pantalla no se queda hablando.
    if (Voz.leyendo.value == this) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Voz.leyendo.value == this) Voz.callar();
      });
    }
    super.dispose();
  }

  Future<void> _tocar() async {
    if (Voz.leyendo.value == this) return Voz.callar();
    final pudo = await Voz.leer(
      widget.texto,
      quien: this,
      idioma: widget.idioma,
      velocidad: widget.ajustes.lectura == Lectura.lenta ? 0.7 : 0.95,
    );
    if (pudo || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(tr('Tu celular no tiene voz para este idioma.'))));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ajustes.lectura == Lectura.apagada) return const SizedBox.shrink();
    return ValueListenableBuilder(
      valueListenable: Voz.leyendo,
      builder: (context, quien, _) => IconButton(
        onPressed: _tocar,
        tooltip: quien == this ? tr('Callar') : tr('Escuchar'),
        iconSize: 26,
        color: Colores.tinta,
        style: IconButton.styleFrom(
          backgroundColor: Colores.lila,
          minimumSize: const Size.square(50),
          side: BorderSide(color: Colores.tinta, width: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        icon: Icon(quien == this ? Icons.stop : Icons.volume_up_outlined),
      ),
    );
  }
}
