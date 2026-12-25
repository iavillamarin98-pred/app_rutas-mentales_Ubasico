import 'package:material_ui/material_ui.dart';

import '../servicios/avance.dart';
import '../servicios/sesion.dart';
import '../widgets/islas.dart';
import 'aventura.dart';
import 'cursos.dart';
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
        Semantics(header: true, child: Text('Práctica', style: letras.headlineMedium)),
        const SizedBox(height: 20),
        Text('Te toca practicar', style: letras.titleLarge),
        const SizedBox(height: 12),
        conAvance(
          (avance) => switch (avance.siguiente) {
            null => const Text('Las islas de tu grado abren muy pronto.'),
            final isla => TarjetaDeIsla(isla, alTocar: () => alAbrirIsla(isla)),
          },
        ),
        const SizedBox(height: 16),
        Text('Aventura', style: letras.titleLarge),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => alAbrir(PantallaDeAventuras(sesion)),
          child: const Text('Vivir una historia'),
        ),
        const SizedBox(height: 28),
        Text('Con tu curso', style: letras.titleLarge),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => alAbrir(PantallaDeCursos(sesion)),
          child: const Text('Mis cursos'),
        ),
      ],
    );
  }
}
