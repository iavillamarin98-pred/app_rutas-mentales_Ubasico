import 'package:material_ui/material_ui.dart';

import '../servicios/avance.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/articulos.dart';
import '../widgets/dibujo_companero.dart';
import '../widgets/tarjeta.dart';
import 'companero.dart';
import 'grado.dart';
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
              if (companero != null)
                Center(
                  child: DibujoCompanero(
                    companero,
                    tamano: 150,
                    accesorio: Articulo.puesto(sesion.cuenta, TipoDeArticulo.accesorio),
                  ),
                ).conFondo(Articulo.puesto(sesion.cuenta, TipoDeArticulo.fondo)),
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
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => alAbrir(
            Builder(
              builder: (context) => PantallaDeGrado(
                sesion,
                actual: sesion.cuenta['grado'] as String?,
                alElegir: (grado) async {
                  await sesion.cambiarGrado(grado);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ),
          ),
          child: const Text('Cambiar mi grado'),
        ),
        const SizedBox(height: 28),
        Semantics(header: true, child: Text('Tus logros', style: letras.headlineMedium)),
        const SizedBox(height: 8),
        const Text('Gana una medalla en cada isla. Resuelve ${Isla.paraMedalla} ejercicios.'),
        const SizedBox(height: 16),
        conAvance(
          (avance) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final isla in avance.islas) ...[_Logro(isla), const SizedBox(height: 16)],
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
  const _Logro(this.isla);

  final Isla isla;

  @override
  Widget build(BuildContext context) {
    final ganada = isla.tieneMedalla;
    final resueltos = isla.resueltos;
    final alPrimero = isla.alPrimerIntento;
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
                        : '$resueltos de ${Isla.paraMedalla} resueltos',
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
