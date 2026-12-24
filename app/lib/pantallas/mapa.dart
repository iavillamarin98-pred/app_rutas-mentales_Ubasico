import 'package:material_ui/material_ui.dart';

import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/aristoteles.dart';
import '../widgets/dibujo_companero.dart';
import '../widgets/islas.dart';
import '../widgets/ruta_de_islas.dart';
import '../widgets/tarjeta.dart';
import 'menu.dart';

/// Saludo, avance y el mar con las islas.
class Mapa extends StatelessWidget {
  const Mapa(this.sesion, {super.key, required this.conAvance, required this.alAbrirIsla});

  final Sesion sesion;
  final ConAvance conAvance;
  final void Function(Isla isla) alAbrirIsla;

  @override
  Widget build(BuildContext context) {
    final companero = Companero.deCuenta(sesion.cuenta);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (companero != null) ...[DibujoCompanero(companero), const SizedBox(width: 16)],
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  '¡Hola, ${sesion.cuenta['usuario']}!',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const AristotelesDice('¿Qué misterio resolvemos hoy? Elige una isla.'),
        const SizedBox(height: 16),
        conAvance(
          (avance) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Ruta(avance.visitadas),
              const SizedBox(height: 20),
              RutaDeIslas(avance, alTocar: alAbrirIsla),
            ],
          ),
        ),
      ],
    );
  }
}

/// Cuántas islas ya empezó. Es solo su progreso: no se compara con nadie.
class _Ruta extends StatelessWidget {
  const _Ruta(this.empezadas);

  final int empezadas;

  @override
  Widget build(BuildContext context) => Tarjeta(
    color: Colores.lila,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tu ruta: $empezadas de ${Isla.values.length} islas visitadas',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 10),
        ExcludeSemantics(
          child: Container(
            height: 16,
            decoration: BoxDecoration(
              color: Colores.tarjeta,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colores.marino, width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: empezadas / Isla.values.length,
              child: const ColoredBox(color: Colores.azul, child: SizedBox.expand()),
            ),
          ),
        ),
      ],
    ),
  );
}
