import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/boton_de_voz.dart';
import '../widgets/escena_de_historia.dart';
import '../widgets/tarjeta.dart';
import '../widgets/texto_con_x.dart';
import 'juegos.dart';

/// Un dibujo tapado por cuatro resultados. Cada operación bien puesta descubre su parte.
class TableroDeRompecabezas extends StatefulWidget {
  const TableroDeRompecabezas(this.sesion, this.partida, {super.key, required this.fin});

  final Sesion sesion;

  /// {id, parejas: [{pregunta, respuesta}]}. El backend ya comprobó cada pareja con SymPy.
  final Map<String, dynamic> partida;

  /// Lo que se muestra al terminar.
  final Widget fin;

  @override
  State<TableroDeRompecabezas> createState() => _TableroDeRompecabezasState();
}

class _TableroDeRompecabezasState extends State<TableroDeRompecabezas> {
  late final List<Map<String, dynamic>> _parejas = (widget.partida['parejas'] as List).cast();

  /// Qué pareja está en cada hueco y en cada pieza.
  late final List<int> _huecos = _mezclar();
  late final List<int> _piezas = _mezclar();

  final Set<int> _puestas = {};
  int? _pieza;

  /// El hueco que señala la pista.
  int? _senalado;
  int _pistas = BotonDePista.porPartida;
  String? _aviso;

  late final Map<String, dynamic> _dibujo = _alAzar();

  /// El dibujo sale de las mismas piezas que las historias, con su propio personaje.
  static Map<String, dynamic> _alAzar() {
    final azar = Random();
    T uno<T>(List<T> opciones) => opciones[azar.nextInt(opciones.length)];
    return {
      'descripcion': tr('El dibujo del rompecabezas.'),
      'lugar': uno(['mar', 'playa', 'puerto', 'templo', 'bosque', 'montana']),
      'momento': uno(['dia', 'atardecer', 'noche']),
      'personajes': ['aristoteles', 'companero'],
      'decorado': [
        uno(['nube', 'gaviota']),
      ],
    };
  }

  List<int> _mezclar() => [for (var i = 0; i < _parejas.length; i++) i]..shuffle();

  bool get _terminado => _puestas.length == _parejas.length;

  void _elegir(int pieza) => setState(() {
    _pieza = pieza;
    _senalado = null;
    _aviso = null;
  });

  void _poner(int hueco) => setState(() {
    if (_pieza == null) {
      _aviso = tr('Primero toca una pieza.');
    } else if (_pieza == hueco) {
      _puestas.add(hueco);
      _pieza = _senalado = _aviso = null;
    } else {
      // La pieza sigue elegida: puede probar en otro hueco.
      _aviso = tr('Ese no es su hueco. Prueba en otro.');
    }
  });

  /// Elige una pieza, si no hay ninguna, y señala su hueco.
  void _pedirPista() => setState(() {
    _pieza ??= _piezas.firstWhere((pieza) => !_puestas.contains(pieza));
    _senalado = _pieza;
    _aviso = null;
    _pistas--;
  });

  @override
  Widget build(BuildContext context) {
    final instruccion = tr('Toca una pieza y luego su hueco.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(instruccion)),
            const SizedBox(width: 12),
            BotonDeVoz(instruccion, ajustes: widget.sesion.ajustes),
          ],
        ),
        const SizedBox(height: 16),
        Stack(
          children: [
            // Tapado no se describe: se descubre al terminar.
            ExcludeSemantics(
              excluding: !_terminado,
              child: EscenaDeHistoria(_dibujo, cuenta: widget.sesion.cuenta),
            ),
            if (!_terminado)
              Positioned.fill(
                child: Column(
                  children: [
                    for (var fila = 0; fila < _huecos.length; fila += 2)
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final hueco in _huecos.skip(fila).take(2))
                              Expanded(child: _hueco(hueco)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (_terminado)
          widget.fin
        else ...[
          for (var fila = 0; fila < _piezas.length; fila += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, pieza) in _piezas.skip(fila).take(2).indexed) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(child: _laPieza(pieza)),
                    ],
                  ],
                ),
              ),
            ),
          Semantics(
            liveRegion: true,
            child: _aviso == null
                ? Text(
                    tr('Piezas puestas: {} de {}', [_puestas.length, _parejas.length]),
                    style: Theme.of(context).textTheme.labelLarge,
                  )
                : Tarjeta(color: Colores.aviso, child: Text(_aviso!)),
          ),
          const SizedBox(height: 16),
          BotonDePista(_pistas, alPedir: _pedirPista),
        ],
      ],
    );
  }

  /// Un resultado tapando su parte del dibujo. Al acertar, desaparece.
  Widget _hueco(int hueco) {
    if (_puestas.contains(hueco)) return const SizedBox.expand();
    final senalado = hueco == _senalado;
    return Semantics(
      button: true,
      child: Material(
        color: Pinturas.amarillo,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: senalado ? Pinturas.azul : Pinturas.marino,
            width: senalado ? 5 : 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _poner(hueco),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 170),
                      child: OperacionAngosta(
                        '${_parejas[hueco]['respuesta']}',
                        enPapel: true,
                        estilo: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Pinturas.marino,
                        ),
                      ),
                    ),
                    if (senalado)
                      Text(
                        tr('Aquí'),
                        style: const TextStyle(fontWeight: FontWeight.w700, color: Pinturas.marino),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _laPieza(int pieza) {
    final puesta = _puestas.contains(pieza);
    return Tarjeta(
      color: puesta ? Colores.acierto : Colores.tarjeta,
      elegida: pieza == _pieza,
      alTocar: puesta ? null : () => _elegir(pieza),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 36),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OperacionAngosta(
              '${_parejas[pieza]['pregunta']}',
              estilo: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
            ),
            // Un ícono acompaña siempre al color, para quien no lo distingue.
            if (puesta) Icon(Icons.check_circle, size: 22, semanticLabel: tr('Puesta')),
          ],
        ),
      ),
    );
  }
}
