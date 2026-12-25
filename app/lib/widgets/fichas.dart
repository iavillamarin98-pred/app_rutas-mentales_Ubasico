import 'package:material_ui/material_ui.dart';

import '../pantallas/reto.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';

/// Racha y dracmas. Cambian solas cuando cambia la cuenta.
class FichasDeSaldo extends StatelessWidget {
  const FichasDeSaldo(this.sesion, {super.key});

  final Sesion sesion;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: sesion,
    // Wrap: con letra muy grande, las fichas bajan a otra línea.
    builder: (context, _) => Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _Ficha(Icons.local_fire_department, tr('Racha'), sesion.cuenta['racha'], Colores.aviso),
        if (sesion.reto == null)
          _Ficha(Icons.paid, tr('Dracmas'), sesion.cuenta['dracmas'], Colores.amarillo)
        else
          // El total es la respuesta del reto: en su lugar va el botón para resolverlo.
          FilledButton.icon(
            onPressed: () => abrirReto(context, sesion),
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            icon: const Icon(Icons.paid),
            label: Text(tr('Reto de dracmas')),
          ),
      ],
    ),
  );
}

class _Ficha extends StatelessWidget {
  const _Ficha(this.icono, this.nombre, this.valor, this.color);

  final IconData icono;
  final String nombre;
  final Object? valor;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Colores.tinta, width: 2),
    ),
    child: MergeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 24, color: Colores.tinta),
          const SizedBox(width: 6),
          Flexible(child: Text('$nombre: $valor', style: Theme.of(context).textTheme.labelLarge)),
        ],
      ),
    ),
  );
}
