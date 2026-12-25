import 'package:material_ui/material_ui.dart';

import '../servicios/avance.dart';
import '../tema.dart';
import 'tarjeta.dart';

/// Una isla que se puede tocar.
class TarjetaDeIsla extends StatelessWidget {
  const TarjetaDeIsla(this.isla, {super.key, required this.alTocar});

  final Isla isla;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Tarjeta(
      alTocar: alTocar,
      child: _Contenido(
        nombre: isla.nombre,
        detalle: isla.lugar,
        simbolo: isla.simbolo,
        color: isla.color,
        icono: Icons.arrow_forward,
      ),
    ),
  );
}

class _Contenido extends StatelessWidget {
  const _Contenido({
    required this.nombre,
    required this.detalle,
    required this.simbolo,
    required this.color,
    required this.icono,
  });

  final String nombre;
  final String detalle;
  final String simbolo;
  final Color color;
  final IconData icono;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colores.tinta, width: 2),
            ),
            // El símbolo es un dibujo: no crece con la letra del celular.
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  simbolo,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Pinturas.marino,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nombre, style: Theme.of(context).textTheme.titleLarge),
              Text(detalle),
            ],
          ),
        ),
        Icon(icono),
      ],
    ),
  );
}
