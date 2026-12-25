import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/idioma.dart';
import 'formulario.dart';

/// Muestra datos del backend, y mientras tanto un mensaje de espera.
/// Si falla, explica qué pasó y ofrece volver a probar.
class Carga<T> extends StatelessWidget {
  const Carga({
    super.key,
    required this.pedido,
    required this.reintentar,
    required this.mostrar,
    this.espera,
  });

  final Future<T> pedido;
  final VoidCallback reintentar;

  /// Lo que se lee mientras llega. null = "Un momento…".
  final String? espera;
  final Widget Function(T datos) mostrar;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: pedido,
    builder: (context, estado) {
      if (estado.connectionState != ConnectionState.done) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(espera ?? tr('Un momento…')),
        );
      }
      if (estado.hasError) {
        final error = estado.error;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Aviso(error is ErrorDeApi ? error.mensaje : tr('Algo falló. Vuelve a probar.')),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: reintentar, child: Text(tr('Volver a probar'))),
          ],
        );
      }
      return mostrar(estado.data as T);
    },
  );
}
