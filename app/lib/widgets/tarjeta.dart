import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Tarjeta del diseño: borde marino grueso y sombra plana. Si tiene alTocar, es un botón.
class Tarjeta extends StatelessWidget {
  const Tarjeta({super.key, required this.child, this.color, this.alTocar, this.elegida});

  final Widget child;

  /// null = el color normal de las tarjetas.
  final Color? color;
  final VoidCallback? alTocar;

  /// Solo para tarjetas que se eligen: true si es la elegida.
  final bool? elegida;

  @override
  Widget build(BuildContext context) {
    final borde = BorderRadius.circular(18);
    return Semantics(
      button: alTocar != null,
      selected: elegida,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borde,
          boxShadow: [BoxShadow(color: Colores.tinta, offset: Offset(0, 4))],
        ),
        child: Material(
          color: color ?? Colores.tarjeta,
          shape: RoundedRectangleBorder(
            borderRadius: borde,
            side: BorderSide(
              color: elegida == true ? Colores.azul : Colores.tinta,
              width: elegida == true ? 4 : 2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: alTocar,
            child: Padding(padding: const EdgeInsets.all(16), child: child),
          ),
        ),
      ),
    );
  }
}
