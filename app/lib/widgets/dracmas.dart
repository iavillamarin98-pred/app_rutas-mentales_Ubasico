import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Solo lo que se ganó o se perdió: "+15 dracmas". La cuenta completa va en el reto.
class CambioDeDracmas extends StatelessWidget {
  const CambioDeDracmas(this.cambio, {super.key});

  final int cambio;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(Icons.paid, size: 24, color: Colores.marino),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          '${cambio > 0 ? '+' : ''}$cambio dracmas',
          style: Theme.of(context).textTheme.labelLarge,
        ),
      ),
    ],
  );
}
