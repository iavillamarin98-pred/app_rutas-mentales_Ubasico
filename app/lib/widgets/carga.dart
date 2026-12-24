import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import 'formulario.dart';

/// Muestra datos del backend, y mientras tanto un mensaje de espera.
/// Si falla, explica qué pasó y ofrece volver a probar.
class Carga<T> extends StatelessWidget {
  const Carga({
    super.key,
    required this.pedido,
    required this.reintentar,
    required this.mostrar,
    this.espera = 'Un momento…',
  });

  final Future<T> pedido;
  final VoidCallback reintentar;
  final String espera;
  final Widget Function(T datos) mostrar;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: pedido,
    builder: (context, estado) {
      if (estado.connectionState != ConnectionState.done) {
        return Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Text(espera));
      }
      if (estado.hasError) {
        final error = estado.error;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Aviso(error is ErrorDeApi ? error.mensaje : 'Algo falló. Vuelve a probar.'),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: reintentar, child: const Text('Volver a probar')),
          ],
        );
      }
      return mostrar(estado.data as T);
    },
  );
}
