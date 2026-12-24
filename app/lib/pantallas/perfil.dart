import 'package:material_ui/material_ui.dart';

import '../servicios/avance.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/dibujo_companero.dart';
import '../widgets/islas.dart';
import '../widgets/tarjeta.dart';
import 'companero.dart';
import 'menu.dart';

/// Quién es, sus logros y su cuenta.
class Perfil extends StatelessWidget {
  const Perfil(this.sesion, {super.key, required this.conAvance, required this.alAbrir});

  final Sesion sesion;
  final ConAvance conAvance;
  final void Function(Widget pantalla) alAbrir;

  @override
  Widget build(BuildContext context) {
    final letras = Theme.of(context).textTheme;
    final companero = Companero.deCuenta(sesion.cuenta);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Tarjeta(
          color: Colores.lila,
          child: Column(
            children: [
              if (companero != null) DibujoCompanero(companero, tamano: 150),
              const SizedBox(height: 12),
              Semantics(
                header: true,
                child: Text(
                  '${sesion.cuenta['usuario']}',
                  style: letras.headlineMedium,
                  textAlign: TextAlign.center,
                ),
              ),
              if (companero != null)
                Text('Viajas con ${companero.nombre}', textAlign: TextAlign.center),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () => alAbrir(PantallaDeCompanero(sesion)),
          child: const Text('Cambiar compañero'),
        ),
        const SizedBox(height: 28),
        Semantics(header: true, child: Text('Tus logros', style: letras.headlineMedium)),
        const SizedBox(height: 8),
        const Text('Gana una medalla en cada isla. Resuelve ${Avance.paraMedalla} ejercicios.'),
        const SizedBox(height: 16),
        conAvance(
          (avance) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final isla in Isla.values) ...[_Logro(isla, avance), const SizedBox(height: 16)],
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextButton(onPressed: sesion.salir, child: const Text('Cerrar sesión')),
      ],
    );
  }
}

class _Logro extends StatelessWidget {
  const _Logro(this.isla, this.avance);

  final Isla isla;
  final Avance avance;

  @override
  Widget build(BuildContext context) {
    final ganada = avance.tieneMedalla(isla);
    final resueltos = avance.resueltos(isla);
    final alPrimero = avance.alPrimerIntento(isla);
    return MergeSemantics(
      child: Tarjeta(
        color: ganada ? isla.color : Colores.tarjeta,
        child: Row(
          children: [
            Icon(ganada ? Icons.emoji_events : Icons.emoji_events_outlined, size: 40),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(isla.nombre, style: Theme.of(context).textTheme.titleLarge),
                  Text(
                    ganada
                        ? '¡Medalla ganada! $resueltos resueltos'
                        : '$resueltos de ${Avance.paraMedalla} resueltos',
                  ),
                  if (alPrimero > 0) Text('Al primer intento: $alPrimero'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
