import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/articulos.dart';
import '../widgets/boton_de_voz.dart';
import '../widgets/dibujo_companero.dart';
import '../widgets/tarjeta.dart';
import '../widgets/texto_con_x.dart';
import '../widgets/trazos.dart';
import 'juegos.dart';

/// Tres cruces. En cada uno, solo un camino vale lo mismo que la operación.
class TableroDeLaberinto extends StatefulWidget {
  const TableroDeLaberinto(this.sesion, this.partida, {super.key, required this.fin});

  final Sesion sesion;

  /// {id, cruces: [{pregunta, caminos: [3 textos], correcto}]}, comprobado con SymPy.
  final Map<String, dynamic> partida;

  /// Lo que se muestra al terminar.
  final Widget fin;

  @override
  State<TableroDeLaberinto> createState() => _TableroDeLaberintoState();
}

class _TableroDeLaberintoState extends State<TableroDeLaberinto> {
  late final List<Map<String, dynamic>> _cruces = (widget.partida['cruces'] as List).cast();
  int _cruce = 0;

  /// Caminos de este cruce que no eran, o que cerró una pista.
  final Set<int> _cerrados = {};
  bool _paso = false;
  bool _fallo = false;
  int _pistas = BotonDePista.porPartida;

  int get _correcto => _cruces[_cruce]['correcto'] as int;
  bool get _esElUltimo => _cruce == _cruces.length - 1;

  void _tomar(int camino) => setState(() {
    _paso = camino == _correcto;
    _fallo = !_paso;
    if (_fallo) _cerrados.add(camino);
  });

  /// Cierra un camino que no es.
  void _pedirPista() => setState(() {
    _cerrados.add([0, 1, 2].firstWhere((c) => c != _correcto && !_cerrados.contains(c)));
    _fallo = false;
    _pistas--;
  });

  void _seguir() => setState(() {
    _cruce++;
    _cerrados.clear();
    _paso = _fallo = false;
  });

  @override
  Widget build(BuildContext context) {
    final cruce = _cruces[_cruce];
    final caminos = [for (final camino in cruce['caminos'] as List) '$camino'];
    final pregunta = tr('¿Qué camino vale lo mismo que {}?', [cruce['pregunta']]);
    final letras = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(tr('Cruce {} de {}', [_cruce + 1, _cruces.length]), style: letras.labelLarge),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextoConX(
                pregunta,
                estilo: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.35),
              ),
            ),
            const SizedBox(width: 12),
            BotonDeVoz(
              '$pregunta ${[
                for (final (i, c) in caminos.indexed) '${tr('Camino {}', [i + 1])}: $c',
              ].join('. ')}',
              ajustes: widget.sesion.ajustes,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _Caminos(
          // En cada cruce vuelve a empezar desde la entrada.
          key: ValueKey(_cruce),
          cuenta: widget.sesion.cuenta,
          cerrados: {..._cerrados},
          tomado: _paso ? _correcto : null,
          llegaASalida: _esElUltimo,
        ),
        const SizedBox(height: 16),
        for (final (i, camino) in caminos.indexed) _camino(i, camino),
        if (_paso && _esElUltimo)
          widget.fin
        else if (_paso) ...[
          Semantics(
            liveRegion: true,
            child: Tarjeta(
              color: Colores.acierto,
              child: Text(tr('¡Muy bien! Ese es el camino.'), style: letras.titleLarge),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _seguir, child: Text(tr('Ir al siguiente cruce'))),
        ] else ...[
          if (_fallo) ...[
            Semantics(
              liveRegion: true,
              child: Tarjeta(
                color: Colores.aviso,
                child: Text(tr('Por ahí no se puede pasar. Prueba otro camino.')),
              ),
            ),
            const SizedBox(height: 16),
          ],
          // Con un solo camino abierto, la pista ya no ayuda.
          if (_cerrados.length < 2) BotonDePista(_pistas, alPedir: _pedirPista),
        ],
      ],
    );
  }

  Widget _camino(int i, String texto) {
    final cerrado = _cerrados.contains(i);
    final tomado = _paso && i == _correcto;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Tarjeta(
        color: tomado
            ? Colores.acierto
            : cerrado
            ? Colores.apagado
            : Colores.tarjeta,
        alTocar: cerrado || _paso ? null : () => _tomar(i),
        child: Row(
          children: [
            // El mismo número que en el dibujo.
            Semantics(
              label: tr('Camino {}', [i + 1]),
              excludeSemantics: true,
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Pinturas.amarillo,
                child: Text(
                  '${i + 1}',
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Pinturas.marino,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: TextoConX(
                // Así el menos se ve igual que en la operación.
                texto.startsWith('-') ? '\$$texto\$' : texto,
                estilo: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
            ),
            if (tomado) const Icon(Icons.check_circle, size: 26),
            if (cerrado) Icon(Icons.block, size: 26, semanticLabel: tr('Cerrado')),
          ],
        ),
      ),
    );
  }
}

/// El cruce visto desde arriba. Su personaje camina cuando acierta.
class _Caminos extends StatelessWidget {
  const _Caminos({
    super.key,
    required this.cuenta,
    required this.cerrados,
    required this.tomado,
    required this.llegaASalida,
  });

  final Map<String, dynamic> cuenta;
  final Set<int> cerrados;
  final int? tomado;
  final bool llegaASalida;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colores.tinta, width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: AspectRatio(
          aspectRatio: 1.8,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: tomado == null ? 0 : 1),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 900),
            curve: Curves.easeInOut,
            builder: (_, avance, _) => CustomPaint(
              painter: _PintorDeCaminos(
                Personaje.deCuenta(cuenta) ?? Companero.sofia,
                Articulo.puesto(cuenta, TipoDeArticulo.accesorio),
                cerrados,
                tomado,
                llegaASalida,
                avance,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _PintorDeCaminos extends CustomPainter {
  const _PintorDeCaminos(
    this.personaje,
    this.accesorio,
    this.cerrados,
    this.tomado,
    this.llegaASalida,
    this.avance,
  );

  final Personaje personaje;
  final Articulo? accesorio;
  final Set<int> cerrados;
  final int? tomado;
  final bool llegaASalida;

  /// De 0, en la entrada, a 1, al final del camino.
  final double avance;

  static const _alturas = [17.0, 50.0, 83.0];

  // Todo se dibuja en una hoja de 180 x 100.
  static Path _ruta(int camino) => Path()
    ..moveTo(-10, 50)
    ..lineTo(58, 50)
    ..lineTo(88, _alturas[camino])
    ..lineTo(190, _alturas[camino]);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 180, size.height / 100);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 180, 100), Paint()..color = const Color(0xFF9CCB9F));
    for (final (x, y) in [(24.0, 18.0), (48.0, 86.0), (18.0, 84.0), (118.0, 34.0), (150.0, 67.0)]) {
      pintarFigura(canvas, ovalo(x, y, 15, 11), const Color(0xFF6FAE7C), 1.2);
    }
    // Primero todos los bordes y luego la tierra: así los caminos se unen sin líneas.
    for (final (ancho, color) in [(23.0, Pinturas.marino), (20.0, const Color(0xFFF6E2B3))]) {
      for (var i = 0; i < 3; i++) {
        canvas.drawPath(
          _ruta(i),
          trazo(ancho)
            ..color = color
            ..strokeCap = StrokeCap.butt,
        );
      }
    }
    for (final (i, alto) in _alturas.indexed) {
      pintarFigura(canvas, ovalo(104, alto, 15, 15), Pinturas.amarillo, 1.5);
      pintarTexto(canvas, '${i + 1}', Offset(104, alto), 10);
      if (cerrados.contains(i)) {
        // Un tronco cruzado.
        pintarFigura(canvas, caja(130, alto - 14, 8, 28, 4), const Color(0xFFC97B4A), 1.5);
      }
    }
    if (llegaASalida && tomado != null) {
      final alto = _alturas[tomado!];
      canvas.drawLine(Offset(168, alto + 8), Offset(168, alto - 14), trazo(2));
      pintarFigura(
        canvas,
        poligono([(168, alto - 14), (156, alto - 9), (168, alto - 4)]),
        Pinturas.azul,
        1.2,
      );
    }
    final medida = _ruta(tomado ?? 1).computeMetrics().first;
    final lugar = medida.getTangentForOffset(34 + avance * (medida.length - 34 - 52))!.position;
    colocar(
      canvas,
      lugar - const Offset(16, 24),
      32,
      () => pintarCompanero(canvas, personaje, accesorio),
    );
  }

  @override
  bool shouldRepaint(_PintorDeCaminos anterior) =>
      anterior.avance != avance ||
      anterior.tomado != tomado ||
      anterior.cerrados.length != cerrados.length ||
      anterior.personaje != personaje ||
      anterior.accesorio != accesorio;
}
