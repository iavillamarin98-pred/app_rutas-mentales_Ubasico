import 'package:material_ui/material_ui.dart';

import '../servicios/sesion.dart';
import 'companero.dart';
import 'menu.dart';

/// Decide qué ve cada persona al entrar.
class PantallaDeInicio extends StatelessWidget {
  const PantallaDeInicio(this.sesion, {super.key});

  final Sesion sesion;

  @override
  Widget build(BuildContext context) {
    if (sesion.cuenta['tipo'] == 'tutor') return _InicioDelTutor(sesion);
    if (sesion.faltaElegirCompanero) return PantallaDeCompanero(sesion);
    return PantallaDelMenu(sesion);
  }
}

/// Provisional: el panel del tutor es la fase 5.
class _InicioDelTutor extends StatelessWidget {
  const _InicioDelTutor(this.sesion);

  final Sesion sesion;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('¡Hola!', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            const Text('Muy pronto verás aquí el panel del tutor.'),
            const SizedBox(height: 24),
            OutlinedButton(onPressed: sesion.salir, child: const Text('Cerrar sesión')),
          ],
        ),
      ),
    ),
  );
}
