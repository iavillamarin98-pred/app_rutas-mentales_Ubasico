import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/avance.dart';
import '../tema.dart';
import 'trazos.dart';

/// Lluvia corta de papelitos al acertar. No sale si la persona pidió menos movimiento.
void celebrar(BuildContext context) {
  if (MediaQuery.disableAnimationsOf(context)) return;
  late final OverlayEntry lluvia;
  lluvia = OverlayEntry(
    builder: (_) => Positioned.fill(
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1800),
            onEnd: lluvia.remove,
            builder: (_, avance, _) => CustomPaint(painter: _PintorDePapelitos(avance)),
          ),
        ),
      ),
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(lluvia);
}

class _PintorDePapelitos extends CustomPainter {
  const _PintorDePapelitos(this.avance);

  final double avance;

  static const _colores = [
    Pinturas.amarillo,
    Pinturas.verde,
    Pinturas.azul,
    Color(0xFFB79CEB),
    Color(0xFFEB7D6B),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // La misma semilla en cada cuadro: cada papelito sigue su camino.
    final azar = Random(7);
    for (var i = 0; i < 46; i++) {
      final x = azar.nextDouble() * size.width;
      final demora = azar.nextDouble() * 0.35;
      final vaiven = azar.nextDouble() * 2 * pi;
      final t = ((avance - demora) / (1 - demora)).clamp(0.0, 1.0);
      if (t == 0) continue;
      final color = _colores[i % _colores.length].withValues(alpha: 1 - max(0, t - 0.75) * 4);
      canvas
        ..save()
        ..translate(x + sin(vaiven + t * 7) * 18, -20 + t * size.height * 0.85)
        ..rotate(vaiven + t * 6);
      if (i % 4 == 0) {
        canvas.drawPath(estrella(Offset.zero, 11), Paint()..color = color);
      } else {
        canvas.drawPath(caja(-6, -4, 12, 8, 2), Paint()..color = color);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PintorDePapelitos anterior) => anterior.avance != avance;
}

/// Hace aparecer algo con un pequeño salto.
class ConSalto extends StatelessWidget {
  const ConSalto({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? child
      : TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.4, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.elasticOut,
          builder: (_, escala, dibujo) => Transform.scale(scale: escala, child: dibujo),
          child: child,
        );
}

/// Cinco estrellas: cuánto falta para la medalla de la isla.
class CaminoALaMedalla extends StatelessWidget {
  const CaminoALaMedalla(this.resueltos, {super.key});

  final int resueltos;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < Isla.paraMedalla; i++)
                CustomPaint(size: const Size.square(26), painter: _PintorDeEstrella(i < resueltos)),
            ],
          ),
        ),
        Text(
          resueltos >= Isla.paraMedalla
              ? tr('¡Medalla ganada! {} resueltos', [resueltos])
              : tr('{} de {} para tu medalla', [resueltos, Isla.paraMedalla]),
          style: Theme.of(context).textTheme.labelLarge,
        ),
      ],
    ),
  );
}

class _PintorDeEstrella extends CustomPainter {
  _PintorDeEstrella(this.llena);

  final bool llena;
  // Se guarda para volver a pintar si cambia el tema.
  final _tinta = Colores.tinta;

  @override
  void paint(Canvas canvas, Size size) {
    final forma = estrella(size.center(const Offset(0, 1)), size.width * 0.45);
    if (llena) canvas.drawPath(forma, Paint()..color = Pinturas.amarillo);
    canvas.drawPath(forma, trazo(2)..color = _tinta);
  }

  @override
  bool shouldRepaint(_PintorDeEstrella anterior) =>
      anterior.llena != llena || anterior._tinta != _tinta;
}
