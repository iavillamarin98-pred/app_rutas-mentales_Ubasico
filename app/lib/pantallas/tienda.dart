import 'package:material_ui/material_ui.dart';

import '../widgets/aristoteles.dart';

/// Provisional: el backend todavía no tiene los artículos.
class Tienda extends StatelessWidget {
  const Tienda({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text('Tienda', style: Theme.of(context).textTheme.headlineMedium),
      ),
      const SizedBox(height: 20),
      const AristotelesDice('La tienda abre muy pronto. Guarda tus dracmas.'),
    ],
  );
}
