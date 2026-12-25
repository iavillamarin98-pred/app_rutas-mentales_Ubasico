import 'package:material_ui/material_ui.dart';

import '../servicios/avance.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/escena_barco.dart';
import '../widgets/islas.dart';
import '../widgets/tarjeta.dart';
import 'aventura.dart';
import 'cursos.dart';
import 'memoria.dart';
import 'menu.dart';

/// Para practicar sin pensar mucho qué elegir, o con el curso de su tutor.
class Practica extends StatelessWidget {
  const Practica(
    this.sesion, {
    super.key,
    required this.conAvance,
    required this.alAbrirIsla,
    required this.alAbrir,
  });

  final Sesion sesion;
  final ConAvance conAvance;
  final void Function(Isla isla) alAbrirIsla;
  final void Function(Widget pantalla) alAbrir;

  @override
  Widget build(BuildContext context) {
    final letras = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(tr('Práctica'), style: letras.headlineMedium)),
        const SizedBox(height: 20),
        Text(tr('Te toca practicar'), style: letras.titleLarge),
        const SizedBox(height: 12),
        conAvance(
          (avance) => switch (avance.siguiente) {
            null => Text(tr('Las islas de tu grado abren muy pronto.')),
            final isla => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TarjetaDeIsla(isla, alTocar: () => alAbrirIsla(isla)),
                ..._juegos(context, [
                  for (final otra in avance.abiertas)
                    if (otra.juegos.contains('memoria')) otra,
                ]),
              ],
            ),
          },
        ),
        const SizedBox(height: 16),
        Text(tr('Aventura'), style: letras.titleLarge),
        const SizedBox(height: 12),
        Tarjeta(
          alTocar: () => alAbrir(PantallaDeAventuras(sesion)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ExcludeSemantics(child: EscenaBarco()),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: Text(tr('Vivir una historia'), style: letras.titleLarge)),
                  const Icon(Icons.arrow_forward),
                ],
              ),
              Text(tr('Ayuda a Aristóteles en cinco escenas.')),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Text(tr('Con tu curso'), style: letras.titleLarge),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => alAbrir(PantallaDeCursos(sesion)),
          child: Text(tr('Mis cursos')),
        ),
      ],
    );
  }

  List<Widget> _juegos(BuildContext context, List<Isla> conMemoria) {
    if (conMemoria.isEmpty) return const [];
    final letras = Theme.of(context).textTheme;
    return [
      const SizedBox(height: 16),
      Text(tr('Juegos'), style: letras.titleLarge),
      const SizedBox(height: 12),
      Tarjeta(
        alTocar: () => alAbrir(IslasConMemoria(sesion, conMemoria)),
        child: Row(
          children: [
            const ExcludeSemantics(child: _DosCartas()),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('Memoria'), style: letras.titleLarge),
                  Text(tr('Une cada operación con su resultado.')),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward),
          ],
        ),
      ),
      const SizedBox(height: 12),
    ];
  }
}

/// Dos cartas tapadas, una sobre otra.
class _DosCartas extends StatelessWidget {
  const _DosCartas();

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 60,
    child: Stack(
      children: [
        for (final (giro, color, lado) in [
          (-0.14, Pinturas.lila, Alignment.centerLeft),
          (0.12, Pinturas.amarillo, Alignment.centerRight),
        ])
          Align(
            alignment: lado,
            child: Transform.rotate(
              angle: giro,
              child: Container(
                width: 36,
                height: 50,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Pinturas.marino, width: 2),
                ),
                child: const Icon(Icons.diamond_outlined, size: 18, color: Pinturas.marino),
              ),
            ),
          ),
      ],
    ),
  );
}
