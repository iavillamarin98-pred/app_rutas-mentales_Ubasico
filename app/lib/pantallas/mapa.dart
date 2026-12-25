import 'package:material_ui/material_ui.dart';

import '../servicios/avance.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/aristoteles.dart';
import '../widgets/articulos.dart';
import '../widgets/dibujo_companero.dart';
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
            if (companero != null) ...[
              DibujoCompanero(
                companero,
                accesorio: Articulo.puesto(sesion.cuenta, TipoDeArticulo.accesorio),
              ),
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  tr('¡Hola, {}!', [sesion.cuenta['usuario']]),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        conAvance(
          (avance) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AristotelesDice(
                avance.siguiente == null
                    ? tr(
                        'Las islas de tu grado abren muy pronto. Puedes cambiar de grado en Perfil.',
                      )
                    : tr('¿Qué misterio resolvemos hoy? Elige una isla.'),
                ajustes: sesion.ajustes,
              ),
              const SizedBox(height: 16),
              _Ruta(avance),
              const SizedBox(height: 20),
              RutaDeIslas(
                avance,
                barco: Articulo.puesto(sesion.cuenta, TipoDeArticulo.barco),
                alTocar: alAbrirIsla,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Cuántas islas ya empezó. Es solo su progreso: no se compara con nadie.
class _Ruta extends StatelessWidget {
  const _Ruta(this.avance);

  final Avance avance;

  @override
  Widget build(BuildContext context) => Tarjeta(
    color: Colores.lila,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          avance.islas.length == 1
              ? tr('Tu ruta: {} de 1 isla visitada', [avance.visitadas])
              : tr('Tu ruta: {} de {} islas visitadas', [avance.visitadas, avance.islas.length]),
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 10),
        ExcludeSemantics(
          child: Container(
            height: 16,
            decoration: BoxDecoration(
              color: Colores.tarjeta,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colores.tinta, width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: avance.visitadas / avance.islas.length,
              child: ColoredBox(color: Colores.azul, child: SizedBox.expand()),
            ),
          ),
        ),
      ],
    ),
  );
}
