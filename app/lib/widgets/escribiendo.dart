import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../tema.dart';
import 'aristoteles.dart';
import 'tarjeta.dart';
import 'trazos.dart';

/// Aristóteles escribe la historia mientras el estudiante espera.
class Escribiendo extends StatefulWidget {
  const Escribiendo({super.key, required this.primera});

  /// true = la historia recién empieza. false = falta la escena que sigue.
  final bool primera;

  @override
  State<Escribiendo> createState() => _EscribiendoState();
}

class _EscribiendoState extends State<Escribiendo> with SingleTickerProviderStateMixin {
  late final _reloj = AnimationController(vsync: this, duration: const Duration(seconds: 3));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      // Quieto, con la hoja ya escrita.
      _reloj.value = 1;
    } else if (!_reloj.isAnimating) {
      _reloj.repeat();
    }
  }

  @override
  void dispose() {
    _reloj.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Tarjeta(
      color: Colores.lila,
      child: Column(
        children: [
          ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const DibujoAristoteles(tamano: 110),
                const SizedBox(width: 12),
                AnimatedBuilder(
                  animation: _reloj,
                  builder: (_, _) => CustomPaint(
                    size: const Size.square(110),
                    painter: _PintorDeHoja(_reloj.value),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.primera
                ? tr('Aristóteles está escribiendo tu historia')
                : tr('Aristóteles está escribiendo lo que sigue'),
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(tr('Es solo para ti. Tarda unos segundos.'), textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

/// Una hoja donde aparecen renglones, con la pluma en el último.
class _PintorDeHoja extends CustomPainter {
  const _PintorDeHoja(this.avance);

  final double avance;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    pintarFigura(canvas, caja(14, 8, 66, 84, 6), Pinturas.blanco, 3);
    const largos = [44.0, 50.0, 38.0, 48.0, 26.0];
    final escrito = avance * largos.length;
    var pluma = const Offset(24, 24);
    for (final (i, largo) in largos.indexed) {
      final parte = min(1.0, escrito - i);
      if (parte <= 0) break;
      final y = 24.0 + i * 14;
      pluma = Offset(24 + largo * parte, y);
      canvas.drawLine(Offset(24, y), pluma, trazo(4)..color = Pinturas.azul);
    }
    pintarFigura(
      canvas,
      Path()
        ..moveTo(pluma.dx, pluma.dy)
        ..lineTo(pluma.dx + 6, pluma.dy - 14)
        ..quadraticBezierTo(pluma.dx + 14, pluma.dy - 30, pluma.dx + 26, pluma.dy - 34)
        ..quadraticBezierTo(pluma.dx + 26, pluma.dy - 14, pluma.dx + 10, pluma.dy - 9)
        ..close(),
      Pinturas.amarillo,
      2.5,
    );
  }

  @override
  bool shouldRepaint(_PintorDeHoja anterior) => anterior.avance != avance;
}
